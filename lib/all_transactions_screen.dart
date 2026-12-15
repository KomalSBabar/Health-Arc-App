
import 'package:flutter/material.dart';
import 'database/app_database.dart';
import 'models/expense_transaction.dart';

class AllTransactionsScreen extends StatefulWidget {
  const AllTransactionsScreen({super.key});

  @override
  State<AllTransactionsScreen> createState() =>
      _AllTransactionsScreenState();
}

class _AllTransactionsScreenState extends State<AllTransactionsScreen> {
  List<ExpenseTransaction> transactions = [];
  bool isLoading = true;

  String selectedFilter = 'All';
  int currentPage = 1;
  DateTime? selectedMonth;
  int rowsPerPage = 10;

  @override
  void initState() {
    super.initState();
    loadTransactions();
  }

  Future<void> loadTransactions() async {
    try {
      final records =
          await AppDatabase.instance.getAllTransactions();

      final loadedTransactions = records
          .map((record) => ExpenseTransaction.fromJson(record))
          .toList();

      for (final transaction in loadedTransactions) {
        debugPrint(
          'TRANSACTION CHECK: '
          '${transaction.title} | '
          'ID: ${transaction.id} | '
          'Source: ${transaction.sourceType} | '
          'Date: ${transaction.date}',
        );
      }

      loadedTransactions.sort(
        (a, b) => b.date.compareTo(a.date),
      );

      if (!mounted) return;

      setState(() {
        transactions = loadedTransactions;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading transactions: $e');

      if (!mounted) return;

      setState(() {
        isLoading = false;
      });
    }
  }



  Future<void> selectMonth() async {
  final now = DateTime.now();

  final pickedDate = await showDatePicker(
    context: context,
    initialDate: selectedMonth ?? now,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
    initialDatePickerMode: DatePickerMode.year,
    helpText: 'SELECT MONTH AND YEAR',
  );

  if (pickedDate != null) {
    setState(() {
      selectedMonth = DateTime(
        pickedDate.year,
        pickedDate.month,
      );
      currentPage = 1;
    });
  }
}

  @override
  Widget build(BuildContext context) {
    final displayedTransactions = paginatedTransactions;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Transactions'),
        centerTitle: true,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ...['All', 'Manual', 'Online'].map((filter) {
                      return ChoiceChip(
                        label: Text(filter),
                        selected: selectedFilter == filter,
                        onSelected: (_) {
                          setState(() {
                            selectedFilter = filter;
                            currentPage = 1;
                          });
                        },
                      );
                    }),

                    OutlinedButton.icon(
                      onPressed: selectMonth,
                      icon: const Icon(Icons.calendar_month, size: 18),
                      label: Text(
                        selectedMonth == null
                            ? 'Month'
                            : '${_monthName(selectedMonth!.month)} ${selectedMonth!.year}',
                      ),
                    ),

                    if (selectedMonth != null)
                      IconButton(
                        tooltip: 'Clear month filter',
                        onPressed: () {
                          setState(() {
                            selectedMonth = null;
                            currentPage = 1;
                          });
                        },
                        icon: const Icon(Icons.close),
                      ),
                  ],
                ),
              ),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${displayedTransactions.length} transactions',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                Expanded(
                  child: displayedTransactions.isEmpty
                      ? const Center(
                          child: Text('No transactions found.'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: displayedTransactions.length,
                          itemBuilder: (context, index) {
                            final transaction =
                                displayedTransactions[index];

                            return Card(
                              margin: const EdgeInsets.only(
                                bottom: 10,
                              ),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor:
                                      transaction.isIncome
                                          ? Colors.green.shade100
                                          : Colors.red.shade100,
                                  child: Icon(
                                    transaction.isIncome
                                        ? Icons.arrow_downward
                                        : Icons.arrow_upward,
                                    color: transaction.isIncome
                                        ? Colors.green
                                        : Colors.red,
                                  ),
                                ),
                                title: Text(
                                  transaction.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                // subtitle: Text(
                                //   '${transaction.category} • '
                                //   '${transaction.sourceType}\n'
                                //   '${transaction.date.day}/'
                                //   '${transaction.date.month}/'
                                //   '${transaction.date.year}',
                                // ),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${transaction.category} • ${transaction.sourceType}',
                                    ),
                                    if (transaction.sourceType == 'Online' &&
                                        transaction.transactionId != null &&
                                        transaction.transactionId!.isNotEmpty)
                                      Text(
                                        'Transaction ID: ${transaction.transactionId}',
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    Text(
                                      '${transaction.date.day}/'
                                      '${transaction.date.month}/'
                                      '${transaction.date.year}',
                                    ),
                                  ],
                                ),
                                isThreeLine: true,
                                trailing: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '₹${transaction.amount.toStringAsFixed(2)}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: transaction.isIncome ? Colors.green : Colors.red,
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: 'Edit',
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.edit, size: 19, color: Colors.blue),
                                          onPressed: () => editTransaction(transaction),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete',
                                          visualDensity: VisualDensity.compact,
                                          icon: const Icon(Icons.delete, size: 19, color: Colors.red),
                                          onPressed: () => deleteTransaction(transaction),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                if (filteredTransactions.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Text(
                          'Showing '
                          '${(currentPage - 1) * rowsPerPage + 1}-'
                          '${(currentPage * rowsPerPage).clamp(0, filteredTransactions.length)} '
                          'of ${filteredTransactions.length} transactions',
                        ),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: currentPage > 1
                                  ? () {
                                      setState(() {
                                        currentPage--;
                                      });
                                    }
                                  : null,
                              child: const Text('Previous'),
                            ),
                            const SizedBox(width: 16),
                            Text('$currentPage / $totalPages'),
                            const SizedBox(width: 16),
                            OutlinedButton(
                              onPressed: currentPage < totalPages
                                  ? () {
                                      setState(() {
                                        currentPage++;
                                      });
                                    }
                                  : null,
                              child: const Text('Next'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

              ],
            ),
    );
  }

  Future<void> editTransaction(ExpenseTransaction transaction) async {
      final titleController =
          TextEditingController(text: transaction.title);
      final categoryController =
          TextEditingController(text: transaction.category);
      final amountController =
          TextEditingController(text: transaction.amount.toString());
      final descriptionController =
          TextEditingController(text: transaction.description);
      final transactionIdController =
          TextEditingController(text: transaction.transactionId ?? '');

      final formKey = GlobalKey<FormState>();

    try {
      final shouldSave = await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Edit Transaction'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Title',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Enter title'
                              : null,
                    ),
                    TextFormField(
                      controller: categoryController,
                      decoration: const InputDecoration(
                        labelText: 'Category',
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                              ? 'Enter category'
                              : null,
                    ),
                    TextFormField(
                      controller: amountController,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Amount',
                      ),
                      validator: (value) {
                        final amount = double.tryParse(value ?? '');
                        if (amount == null || amount <= 0) {
                          return 'Enter a valid amount';
                        }
                        return null;
                      },
                    ),
                    TextFormField(
                      controller: descriptionController,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                    ),
                    if (transaction.sourceType == 'Online')
                      TextFormField(
                        controller: transactionIdController,
                        decoration: const InputDecoration(
                          labelText: 'Transaction ID',
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  if (formKey.currentState!.validate()) {
                    Navigator.pop(dialogContext, true);
                  }
                },
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      );

      if (shouldSave != true) return;

      final updatedData = transaction.toJson();

      updatedData['title'] = titleController.text.trim();
      updatedData['category'] = categoryController.text.trim();
      updatedData['amount'] =
          double.parse(amountController.text.trim());
      updatedData['description'] =
          descriptionController.text.trim();

      if (transaction.sourceType == 'Online') {
        updatedData['transactionId'] =
            transactionIdController.text.trim();
      }

      // Keep the original transaction ID and date.
      await AppDatabase.instance.updateTransaction(
        transaction.id,
        updatedData,
      );

      await loadTransactions();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction updated successfully.'),
        ),
      );
    } catch (e) {
      debugPrint('Error updating transaction: $e');
    } finally {
      titleController.dispose();
      categoryController.dispose();
      amountController.dispose();
      descriptionController.dispose();
      transactionIdController.dispose();
    }
  }

  Future<void> deleteTransaction(
    ExpenseTransaction transaction) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Transaction?'),
          content: Text(
            'Are you sure you want to delete '
            '"${transaction.title}"?',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await AppDatabase.instance.deleteTransaction(
        transaction.id,
      );

      await loadTransactions();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Transaction deleted successfully.'),
        ),
      );
    } catch (e) {
      debugPrint('Error deleting transaction: $e');
    }
  }

  String _monthName(int month) {
  const months = [
    'January', 'February', 'March', 'April',
    'May', 'June', 'July', 'August',
    'September', 'October', 'November', 'December',
  ];

  return months[month - 1];
}


List<ExpenseTransaction> get filteredTransactions {
  return transactions.where((transaction) {
    // Manual / Online filter
    if (selectedFilter != 'All' &&
        transaction.sourceType != selectedFilter) {
      return false;
    }

    // Month and year filter
    if (selectedMonth != null) {
      if (transaction.date.year != selectedMonth!.year ||
          transaction.date.month != selectedMonth!.month) {
        return false;
      }
    }

    return true;
  }).toList()
    ..sort((a, b) => b.date.compareTo(a.date));
}

int get totalPages {
  return (filteredTransactions.length / rowsPerPage).ceil();
}

List<ExpenseTransaction> get paginatedTransactions {
  final startIndex = (currentPage - 1) * rowsPerPage;

  if (startIndex >= filteredTransactions.length) {
    return [];
  }

  final endIndex = (startIndex + rowsPerPage)
      .clamp(0, filteredTransactions.length);

  return filteredTransactions.sublist(startIndex, endIndex);
}


}
