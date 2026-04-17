class Discount {
  int? id;
  int? historyId;
  String description;
  double amount;

  Discount({
    this.id,
    this.historyId, 
    required this.description,
    required this.amount,
  });

  Map<String, dynamic> toMap() {
    return {
      'applied_id': id,
      'history_id': historyId, 
      'description': description,//ชื่อสินค้าที่ลด
      'amount': amount,//ราคาที่ลดของสินค้านั้นๆ
    };
  }

  factory Discount.fromMap(Map<String, dynamic> map) {
    return Discount(
      id: map['applied_id'],
      historyId: map['history_id'], 
      description: map['description'],
      amount: map['amount'],
    );
  }
}