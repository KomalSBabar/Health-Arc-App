import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'add_expense_screen.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'database/expense_migration.dart';
import 'database/app_database.dart';
import 'models/expense_transaction.dart';
import 'all_transactions_screen.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  DateTime selectedMonth = DateTime.now();

  double monthlyBudget = 10000;

  String selectedFilter = 'All';

  final List<Map<String, dynamic>> categories = [
    {
      'name': 'Shopping',
      'color': Colors.purple,
      'icon': Icons.shopping_bag,
    },
    {
      'name': 'Housing',
      'color': Colors.amber,
      'icon': Icons.home,
    },
    {
      'name': 'Transport',
      'color': Colors.red,
      'icon': Icons.directions_bus,
    },
    {
      'name': 'Food & Snacks',
      'color': Colors.green,
      'icon': Icons.restaurant,
    },
    {
      'name': 'Get Togethers',
      'color': Colors.cyan,
      'icon': Icons.people,
    },
  ];

  final List<Map<String, dynamic>> transactions = [
    {
      'title': 'Poha',
      'category': 'Food & Snacks',
      'amount': 20.0,
      'type': 'Manual',
      'date': DateTime.now(),
    },
    {
      'title': 'Auto',
      'category': 'Transport',
      'amount': 50.0,
      'type': 'Online',
      'date': DateTime.now(),
    },
    {
      'title': 'Coffee',
      'category': 'Food & Snacks',
      'amount': 80.0,
      'type': 'Manual',
      'date': DateTime.now(),
    },
  ];


  double get totalSpending {
    return transactions.where((transaction) {
      final dateValue = transaction['date'];

      final DateTime? transactionDate = dateValue is DateTime
          ? dateValue
          : DateTime.tryParse(dateValue?.toString() ?? '');

      return transaction['transactionType'] == 'Paid' &&
          transactionDate != null &&
          transactionDate.year == selectedMonth.year &&
          transactionDate.month == selectedMonth.month;
    }).fold<double>(0.0, (total, transaction) {
      final amountValue = transaction['amount'];

      final amount = amountValue is num
          ? amountValue.toDouble()
          : double.tryParse(amountValue?.toString() ?? '') ?? 0.0;

      return total + amount;
    });
  }


  double get budgetLeft => monthlyBudget - totalSpending;

  String get monthName {
    return '${_monthNames[selectedMonth.month - 1]} ${selectedMonth.year}';
  }

  final List<String> _monthNames = const [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  Future<void> changeMonth(int amount) async {
    setState(() {
      selectedMonth = DateTime(
        selectedMonth.year,
        selectedMonth.month + amount,
      );
    });

    await loadMonthlyBudget();
  }

  String formatAmount(double amount) {
    return '₹${amount.toStringAsFixed(amount % 1 == 0 ? 0 : 2)}';
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Add a new expense category.
  void showAddCategoryDialog() {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add New Category'),
          content: TextField(
            controller: controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Category Name',
              hintText: 'e.g. Pet Expenses',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final name = controller.text.trim();

                if (name.isEmpty) {
                  return;
                }

                final alreadyExists = categories.any(
                  (category) =>
                      category['name'].toString().toLowerCase() ==
                      name.toLowerCase(),
                );

                if (alreadyExists) {
                  showMessage('This category already exists.');
                  return;
                }
                
                
                final availableColors = [
                  Colors.indigo,
                  Colors.deepOrange,
                  Colors.teal,
                  Colors.pink,
                  Colors.brown,
                  Colors.deepPurple,
                  Colors.lime,
                  Colors.blue,
                  Colors.orange,
                  Colors.purpleAccent,
                  Colors.greenAccent,
                  Colors.redAccent,
                  Colors.cyanAccent,
                  Colors.amber,
                  Colors.blueGrey,
                ];

                final usedColors = categories
                    .map((category) => (category['color'] as Color).value)
                    .toSet();

                final newColor = availableColors.firstWhere(
                  (color) => !usedColors.contains(color.value),
                  orElse: () => Colors.primaries[
                    categories.length % Colors.primaries.length
                  ],
                );


                setState(() {
                  categories.add({
                    'name': name,
                    'amount': 0.0,
                    'color': newColor,
                    'icon': Icons.category,
                  });
                });

                await saveCategories();


                Navigator.pop(dialogContext);
                showMessage('$name category added.');
              },
              child: const Text('Add Category'),
            ),
          ],
        );
      },
    );
  }

  String normalizeCategoryName(String? categoryName) {
    final name = (categoryName ?? '').trim();

    if (name.isEmpty) {
      return 'Other';
    }

    // Treat Foods as Food & Snacks.
    if (name.toLowerCase() == 'foods') {
      return 'Food & Snacks';
    }

    return name;
  }

  void ensureCategoryExists(String? categoryName) {
    final name = normalizeCategoryName(categoryName);

    final alreadyExists = categories.any(
      (category) =>
          category['name'].toString().toLowerCase() ==
          name.toLowerCase(),
    );

    if (alreadyExists) return;

    final availableColors = [
      Colors.indigo,
      Colors.deepOrange,
      Colors.teal,
      Colors.pink,
      Colors.brown,
      Colors.deepPurple,
      Colors.lime,
      Colors.blue,
      Colors.orange,
      Colors.purpleAccent,
      Colors.greenAccent,
      Colors.redAccent,
      Colors.cyanAccent,
      Colors.amber,
      Colors.blueGrey,
    ];

    final usedColors = categories
        .map((category) => (category['color'] as Color).value)
        .toSet();

    final newColor = availableColors.firstWhere(
      (color) => !usedColors.contains(color.value),
      orElse: () => Colors.primaries[
        categories.length % Colors.primaries.length
      ],
    );

    categories.add({
      'name': name,
      'amount': 0.0,
      'color': newColor,
      'icon': Icons.category,
    });
  }

  double categoryAmount(String categoryName) {
    return transactions.where((transaction) {
      final dateValue = transaction['date'];

      final DateTime? transactionDate = dateValue is DateTime
          ? dateValue
          : DateTime.tryParse(dateValue?.toString() ?? '');

      return transaction['category'] == categoryName &&
          transaction['transactionType'] == 'Paid' &&
          transactionDate != null &&
          transactionDate.year == selectedMonth.year &&
          transactionDate.month == selectedMonth.month;
    }).fold<double>(0.0, (total, transaction) {
      final amountValue = transaction['amount'];

      final amount = amountValue is num
          ? amountValue.toDouble()
          : double.tryParse(amountValue?.toString() ?? '') ?? 0.0;

      return total + amount;
    });
  }

  // Show all expense categories.
  void showAllCategoriesDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Expense Categories'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];

                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor:
                        (category['color'] as Color).withValues(alpha: 0.15),
                    child: Icon(
                      category['icon'] as IconData,
                      color: category['color'] as Color,
                    ),
                  ),
                  title: Text(category['name'] as String),
                  trailing: Text(
                    formatAmount(
                      categoryAmount(category['name'] as String),
                    ),
                   
                  ),
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                showAddCategoryDialog();
              },
              child: const Text('Add Category'),
            ),
          ],
        );
      },
    );
  }

  // Transaction filtering.
  void showTransactionFilter() {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter Transactions',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              const Text('Payment Type'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ['All', 'Manual', 'Online'].map((filter) {
                  return ChoiceChip(
                    label: Text(filter),
                    selected: selectedFilter == filter,
                    onSelected: (selected) {
                      setState(() {
                        selectedFilter = filter;
                      });

                      Navigator.pop(context);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 15),
            ],
          ),
        );
      },
    );
  }

  
  Future<void> openAddExpenseScreen() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (context) => AddExpenseScreen(
          categories: categories
              .map((category) => category['name'] as String)
              .toList(),
          existingTransactions: transactions,
        ),
      ),
    );

    if (result == null || !mounted) return;

    // ONLINE PDF IMPORT
    if (result['resultType'] == 'onlineImport') {
      final importedList =
          result['transactions'] as List<dynamic>? ?? [];

      final List<Map<String, dynamic>> newTransactions = [];

      for (final item in importedList) {
        final transaction = Map<String, dynamic>.from(item);

        final dateValue = transaction['date'];

        newTransactions.add({
          ...transaction,
           'category': normalizeCategoryName( transaction['category']?.toString(), ),
          'amount': (transaction['amount'] as num).toDouble(),
          'date': dateValue is DateTime
              ? dateValue
              : DateTime.parse(dateValue.toString()),
          'type': 'Online',
        });
      }

      setState(() {
        transactions.insertAll(0, newTransactions);

        for (final transaction in newTransactions) {
          final transactionType =
              transaction['transactionType'] ?? 'Paid';

          ensureCategoryExists(transaction['category']?.toString());

          // Only outgoing payments increase expense totals.
          if (transactionType == 'Received') continue;

          final categoryName =
              transaction['category'] ?? 'Other';

          final categoryIndex = categories.indexWhere(
            (item) => item['name'] == categoryName,
          );

          if (categoryIndex != -1) {
            final currentAmount =
                (categories[categoryIndex]['amount'] as num?)?.toDouble() ?? 0.0;

            final transactionAmount =
                (transaction['amount'] as num?)?.toDouble() ?? 0.0;

            categories[categoryIndex]['amount'] =
                currentAmount + transactionAmount;
          }
        }
      });

      await saveTransactions();
      await saveCategories();

      final newCount = result['newCount'] ?? newTransactions.length;
      final duplicateCount = result['duplicateCount'] ?? 0;

      showMessage(
        'Import completed! $newCount new transactions added, '
        '$duplicateCount duplicates skipped.',
      );

      return;
    }

    // MANUAL EXPENSE
    setState(() {
      transactions.insert(0, result);

      final categoryName = result['category'];
      final amount = (result['amount'] as num?)?.toDouble() ?? 0.0;

      final category = categories.firstWhere(
        (item) => item['name'] == categoryName,
      );

      // category['amount'] =
      //     (category['amount'] as double) + amount;

      final currentAmount =
      (category['amount'] as num?)?.toDouble() ?? 0.0;

      category['amount'] = currentAmount + amount;


    });

    await saveTransactions();

    showMessage('Expense added successfully!');
  }


  Widget buildMonthSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: () => changeMonth(-1),
            icon: const Icon(Icons.arrow_circle_left_outlined, size: 32),
          ),
          Text(
            monthName,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
            ),
          ),
          IconButton(
            onPressed: () => changeMonth(1),
            icon: const Icon(Icons.arrow_circle_right_outlined, size: 32),
          ),
        ],
      ),
    );
  }

  Future<void> showEditBudgetDialog() async {
    final now = DateTime.now();

    // Prevent editing past months.
    if (selectedMonth.year < now.year ||
        (selectedMonth.year == now.year &&
            selectedMonth.month < now.month)) {
      return;
    }

    String enteredBudget = monthlyBudget.toStringAsFixed(0);

    final newBudget = await showDialog<double>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Edit Monthly Budget'),
          content: TextFormField(
            initialValue: enteredBudget,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            onChanged: (value) {
              enteredBudget = value;
            },
            decoration: const InputDecoration(
              labelText: 'Monthly Budget',
              prefixText: '₹ ',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(enteredBudget.trim());

                if (amount == null || amount <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Please enter a valid budget amount.'),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, amount);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (newBudget == null || !mounted) return;

    final prefs = await SharedPreferences.getInstance();

    final budgetKey =
        'monthly_budget_${selectedMonth.year}_${selectedMonth.month}';

    await prefs.setDouble(budgetKey, newBudget);

    if (!mounted) return;

    setState(() {
      monthlyBudget = newBudget;
    });
  }
  
  Widget buildBudgetCard() {
    final spending = totalSpending;
    final isOverBudget = spending > monthlyBudget;
    final remaining = monthlyBudget - spending;
    final now = DateTime.now();
    final isPastMonth = 
          selectedMonth.year < now.year || 
            (selectedMonth.year == now.year && selectedMonth.month < now.month);


    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.black54),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Monthly Budget',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatAmount(monthlyBudget),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Text(
                      'Total Spending',
                      style: TextStyle(fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatAmount(spending),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      isOverBudget ? 'Overspent' : 'Budget Left',
                      style: TextStyle(
                        fontSize: 14,
                        color: isOverBudget ? Colors.red : Colors.green,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatAmount(remaining.abs()),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isOverBudget ? Colors.red : Colors.green,
                      ),
                    ),
                  ],
                ),
              ],
            ),


            Slider(
              value: spending.clamp(0.0, monthlyBudget),
              min: 0,
              max: monthlyBudget <= 0 ? 1 : monthlyBudget,
              onChanged: null,
              activeColor: Colors.grey.shade700,
              inactiveColor: Colors.grey.shade300,
            ),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: isPastMonth ? null : showEditBudgetDialog,
                  icon: const Icon(Icons.edit, size: 16),
                  label: const Text('Edit Budget'),
                ),
                TextButton(
                  onPressed: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const AllTransactionsScreen(),
                      ),
                    );

                    await loadTransactions();
                  },
                  child: const Text('View All Transactions'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  Future<void> saveCategories() async {
    final prefs = await SharedPreferences.getInstance();

    final savedCategories = categories.map((category) {
      return {
        'name': category['name'],
        'color': (category['color'] as Color).value,
      };
    }).toList();

    await prefs.setString(
      'expense_categories',
      jsonEncode(savedCategories),
    );
  }
  
  Future<void> loadCategories() async {
    final prefs = await SharedPreferences.getInstance();

    final savedData = prefs.getString('expense_categories');

    if (savedData == null) return;

    final List<dynamic> decoded = jsonDecode(savedData);

    if (!mounted) return;

    setState(() {
      for (final item in decoded) {
        final name = item['name'].toString();

        final existingIndex = categories.indexWhere(
          (category) =>
              category['name'].toString().toLowerCase() ==
              name.toLowerCase(),
        );

        final savedColor = Color(item['color'] as int);

        if (existingIndex != -1) {
          categories[existingIndex]['color'] = savedColor;
        } else {
          categories.add({
            'name': name,
            'amount': 0.0,
            'color': savedColor,
            'icon': Icons.category,
          });
        }
      }
    });
  }

  
  Widget buildCategoryChart() {
    // Calculate spending for every category in the selected month.
    final categorySpending = <Map<String, dynamic>>[];

    for (final transaction in transactions) {
      final dateValue = transaction['date'];

      final DateTime? transactionDate = dateValue is DateTime
          ? dateValue
          : DateTime.tryParse(dateValue?.toString() ?? '');

      if (transactionDate == null ||
          transactionDate.year != selectedMonth.year ||
          transactionDate.month != selectedMonth.month ||
          transaction['transactionType'] != 'Paid') {
        continue;
      }

      final categoryName =
          (transaction['category'] ?? 'Other').toString();

      final amountValue = transaction['amount'];
      final amount = amountValue is num
          ? amountValue.toDouble()
          : double.tryParse(amountValue?.toString() ?? '') ?? 0.0;

      final existingIndex = categorySpending.indexWhere(
        (item) => item['name'] == categoryName,
      );

      if (existingIndex == -1) {
        categorySpending.add({
          'name': categoryName,
          'amount': amount,
        });
      } else {
        categorySpending[existingIndex]['amount'] =
            (categorySpending[existingIndex]['amount'] as double) + amount;
      }
    }

    // Sort highest spending first and show only top 5.
    categorySpending.sort(
      (a, b) => (b['amount'] as double).compareTo(
        a['amount'] as double,
      ),
    );

    final topCategories = categorySpending
        .where((category) => (category['amount'] as double) > 0)
        .take(5)
        .toList();

    // Get the existing category colour and icon.
    Map<String, dynamic> getCategoryDetails(String name) {
      return categories.firstWhere(
        (category) => category['name'] == name,
        orElse: () => {
          'name': name,
          'color': Colors.blueGrey,
          'icon': Icons.category,
        },
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Row(
        children: [
          Expanded(
            flex: 5,
            child: SizedBox(
              height: 170,
              child: topCategories.isEmpty
                  ? const Center(child: Text('No spending yet'))
                  : PieChart(
                      PieChartData(
                        centerSpaceRadius: 28,
                        sectionsSpace: 2,
                        sections: topCategories.map((category) {
                          final details = getCategoryDetails(
                            category['name'] as String,
                          );
                          final amount = category['amount'] as double;

                          return PieChartSectionData(
                            value: amount,
                            color: details['color'] as Color,
                            radius: 60,
                            title: '₹${amount.toStringAsFixed(0)}',
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          );
                        }).toList(),
                      ),
                    ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(
                  child: Text(
                    'Top Categories',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),

                if (topCategories.isEmpty)
                  const Text(
                    'No expenses for this month.',
                    style: TextStyle(fontSize: 12),
                  ),

                ...topCategories.map((category) {
                  final details = getCategoryDetails(
                    category['name'] as String,
                  );
                  final amount = category['amount'] as double;

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Container(
                          width: 15,
                          height: 15,
                          color: details['color'] as Color,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            category['name'] as String,
                            style: const TextStyle(fontSize: 12),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          formatAmount(amount),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  );
                }),

                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: showAllCategoriesDialog,
                    child: const Text(
                      'View Details',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: showAddCategoryDialog,
                    child: const Text(
                      '+ Add Category',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }


  Widget buildTransactionsCard() {
    final filteredTransactions = transactions.where((transaction) {
      return selectedFilter == 'All' ||
          transaction['type'] == selectedFilter;
    }).toList();

    // final recentTransactions = filteredTransactions.take(3).toList();

    filteredTransactions.sort((a, b) {
    final dateA = a['date'] is DateTime
        ? a['date'] as DateTime
        : DateTime.parse(a['date'].toString());

    final dateB = b['date'] is DateTime
        ? b['date'] as DateTime
        : DateTime.parse(b['date'].toString());

    return dateB.compareTo(dateA);
  });

  final recentTransactions = filteredTransactions.take(3).toList();
  debugPrint('========== RECENT TRANSACTIONS SHOWN ==========');

  for (final transaction in recentTransactions) {
    debugPrint(
      'TITLE: ${transaction['title']} | '
      'TYPE: ${transaction['type']} | '
      'TRANSACTION TYPE: ${transaction['transactionType']} | '
      'DATE: ${transaction['date']}',
    );
  }

  debugPrint('===============================================');
  
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: Colors.black54),
      ),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'All Expense Transactions',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: openAddExpenseScreen,
                  icon: const Icon(Icons.add_circle_outline),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: showTransactionFilter,
                  icon: const Icon(Icons.filter_alt_outlined),
                ),
              ],
            ),
            if (recentTransactions.isEmpty)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text('No transactions found.'),
              ),
            ...recentTransactions.map((transaction) {
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.circle, size: 8),
                title: Text(
                  transaction['title'] as String,
                  style: const TextStyle(fontSize: 13),
                ),
                subtitle: Text(
                  '(${transaction['category']})',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatAmount((transaction['amount'] as num?)?.toDouble() ?? 0.0,),

                      // formatAmount(categoryAmount(category['name'] as String)),

                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      '(${transaction['type']})',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
              );
            }),
            const Divider(),
            TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const AllTransactionsScreen(),
                  ),
                );
              },
              child: const Text('View All Transactions'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            buildMonthSelector(),
            buildBudgetCard(),
            buildCategoryChart(),
            Expanded(
              child: SingleChildScrollView(
                child: buildTransactionsCard(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  
  Future<void> loadMonthlyBudget() async {
    final prefs = await SharedPreferences.getInstance();

    final budgetKey =
        'monthly_budget_${selectedMonth.year}_${selectedMonth.month}';

    final savedBudget = prefs.getDouble(budgetKey);

     debugPrint('LOADING BUDGET KEY: $budgetKey');
  debugPrint('LOADED BUDGET VALUE: $savedBudget');

    if (!mounted) return;

    setState(() {
      monthlyBudget = savedBudget ?? 10000;
    });
  }


  @override
  void initState() {
    super.initState();
    loadTransactions();
    loadMonthlyBudget();
    loadCategories();
  }

  

  Future<void> loadTransactions() async {
    // First, make sure any old SharedPreferences data is migrated.
    final importedCount =
        await ExpenseMigration.migrateLegacyTransactions();

    // Read transactions directly from SQLite.
    final databaseTransactions =
        await AppDatabase.instance.getAllTransactions();

    setState(() {
      // transactions = databaseTransactions.map((record) {
        transactions.clear();

        transactions.addAll(databaseTransactions.map((record) {
        final expense = ExpenseTransaction.fromJson(record);

        return {
          ...expense.toJson(),

          // Combine Foods with Food & Snacks.
          'category': normalizeCategoryName(expense.category),

          'type': expense.sourceType,
          'transactionType': expense.type,
          'date': expense.date,
        };
      }));

      // Automatically include categories found in saved transactions.
      for (final transaction in transactions) {
        ensureCategoryExists(transaction['category']?.toString());
      }

    });
  }


Future<void> saveTransactions() async {
  // Keep the existing SharedPreferences backup.
  final prefs = await SharedPreferences.getInstance();

  final savedTransactions = transactions.map((transaction) {
    final date = transaction['date'];

    return {
      ...transaction,
      'date': date is DateTime
          ? date.toIso8601String()
          : date.toString(),
    };
  }).toList();

  await prefs.setString(
    'expense_transactions',
    jsonEncode(savedTransactions),
  );

  // Also synchronize transactions with SQLite.
  final database = AppDatabase.instance;

  final existingRecords = await database.getAllTransactions();

  final existingIds = existingRecords
      .map((record) => record['id']?.toString())
      .whereType<String>()
      .toSet();

  final retainedIds = <String>{};

  for (int i = 0; i < transactions.length; i++) {
    final raw = Map<String, dynamic>.from(transactions[i]);

    // Preserve the IDs generated during the initial migration.
    if (raw['id'] == null || raw['id'].toString().isEmpty) {
      raw['id'] = 'legacy_expense_$i';
      transactions[i]['id'] = raw['id'];
    }

    if (raw['date'] is DateTime) {
      raw['date'] = (raw['date'] as DateTime).toIso8601String();
    }

    final expense = ExpenseTransaction.fromJson(raw);

    retainedIds.add(expense.id);

    if (existingIds.contains(expense.id)) {
      // await database.updateTransaction(expense.toJson());
        await database.updateTransaction(expense.id,expense.toJson(),);
    } else {
      await database.insertTransaction(expense.toJson());
    }
  }

  // Remove database records that were deleted from the Expenses list.
  for (final record in existingRecords) {
    final id = record['id']?.toString();

    if (id != null && !retainedIds.contains(id)) {
      await database.deleteTransaction(id);
    }
  }

  // debugPrint('Expenses saved to SharedPreferences and SQLite.');

  final verifyTransactions = await database.getAllTransactions();
  debugPrint('Expenses saved to SharedPreferences and SQLite.');
  debugPrint('SQLite records after saving: ${verifyTransactions.length}');

  for (final record in verifyTransactions) {
    debugPrint(
      'SQLite record: ${record['title']} | ID: ${record['id']}',
    );
  }



}


}