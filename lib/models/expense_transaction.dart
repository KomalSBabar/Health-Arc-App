
class ExpenseTransaction {
  final String id;
  final String title;
  final String category;
  final String description;
  final double amount;

  // Transaction direction: Paid or Received.
  final String type;

  // Transaction source: Manual or Online.
  final String sourceType;

  final DateTime date;

  // Online transaction details.
  final String? transactionId;
  final String? bankName;
  final String? accountNumber;

  ExpenseTransaction({
    required this.id,
    required this.title,
    required this.category,
    this.description = '',
    required this.amount,
    required this.type,
    this.sourceType = 'Manual',
    required this.date,
    this.transactionId,
    this.bankName,
    this.accountNumber,
  });

  // Check whether money is going out or coming in.
  bool get isIncome => type == 'Received';

  bool get isExpense => type == 'Paid';

  // Check how the transaction was added.
  bool get isManual => sourceType == 'Manual';

  bool get isOnline => sourceType == 'Online';

  // Convert transaction into JSON for local storage.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'category': category,
      'description': description,
      'amount': amount,
      'type': type,
      'sourceType': sourceType,
      'date': date.toIso8601String(),
      'transactionId': transactionId,
      'bankName': bankName,
      'accountNumber': accountNumber,
    };
  }

  // Restore transaction from saved JSON.
  // Also supports the older transaction structure.
  factory ExpenseTransaction.fromJson(
    Map<String, dynamic> json,
  ) {
    final String savedType =
        (json['type'] ?? 'Paid').toString();

    final String savedTransactionType =
        (json['transactionType'] ?? '').toString();

    // Older Expenses screen structure:
    // type = Manual / Online
    // transactionType = Paid / Received
    final bool oldSourceFormat =
        savedType == 'Manual' || savedType == 'Online';

    final String transactionDirection = oldSourceFormat
        ? (savedTransactionType.isNotEmpty
            ? savedTransactionType
            : 'Paid')
        : savedType;

    final String transactionSource =
        (json['sourceType'] ??
                (oldSourceFormat ? savedType : 'Manual'))
            .toString();

    return ExpenseTransaction(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'Other').toString(),
      description: (json['description'] ?? '').toString(),
      amount: (json['amount'] as num).toDouble(),
      type: transactionDirection,
      sourceType: transactionSource,
      date: DateTime.parse(json['date'].toString()),
      transactionId: json['transactionId']?.toString(),
      bankName: json['bankName']?.toString(),
      accountNumber: json['accountNumber']?.toString(),
    );
  }

  // Create an updated copy of a transaction.
  ExpenseTransaction copyWith({
    String? title,
    String? category,
    String? description,
    String? type,
    String? sourceType,
  }) {
    return ExpenseTransaction(
      id: id,
      title: title ?? this.title,
      category: category ?? this.category,
      description: description ?? this.description,
      amount: amount,
      type: type ?? this.type,
      sourceType: sourceType ?? this.sourceType,
      date: date,
      transactionId: transactionId,
      bankName: bankName,
      accountNumber: accountNumber,
    );
  }
}
