class TransactionModel {
  final int? id;
  final String description;
  final double amount;
  final String date;
  final int type;
  final int categoryId;
  final String? categoryName; // Tambahkan ini


  TransactionModel({
    this.id,
    required this.description,
    required this.amount,
    required this.date,
    required this.type,
    required this.categoryId,
    this.categoryName,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'date': date,
      'type': type,
      'category_id': categoryId,
    };
  }

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'],
      description: map['description'],
      amount: map['amount'],
      date: map['date'],
      type: map['type'],
      categoryId: map['category_id'],
      categoryName: map['category_name'],
    );
  }
}
