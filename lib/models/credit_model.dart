class CreditModel {
  final int? id;
  final String title;
  final double amount;
  final int tenure;
  int paidMonths;
  final String dueDate;
  int isPaid;
  final String createdAt;

  CreditModel({
    this.id,
    required this.title,
    required this.amount,
    required this.tenure,
    required this.paidMonths,
    required this.dueDate,
    required this.isPaid,
    required this.createdAt,
  });

  factory CreditModel.fromMap(Map<String, dynamic> map) {
    return CreditModel(
      id: map['id'],
      title: map['title'],
      amount: map['amount'],
      tenure: map['tenure'],
      paidMonths: map['paid_months'],
      dueDate: map['due_date'],
      isPaid: map['is_paid'],
      createdAt: map['created_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'amount': amount,
      'tenure': tenure,
      'paid_months': paidMonths,
      'due_date': dueDate,
      'is_paid': isPaid,
      'created_at': createdAt,
    };
  }
}
