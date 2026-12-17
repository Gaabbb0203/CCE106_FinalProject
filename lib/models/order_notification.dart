class OrderNotification {
  final int id;
  final int orderId;
  final String orderNumber;
  final String customerName;
  final String itemsSummary;
  final int totalTrays;
  final double totalAmount;
  final DateTime orderDate;
  final bool isRead;

  OrderNotification({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    required this.itemsSummary,
    required this.totalTrays,
    required this.totalAmount,
    required this.orderDate,
    this.isRead = false,
  });

  OrderNotification copyWith({
    int? id,
    int? orderId,
    String? orderNumber,
    String? customerName,
    String? itemsSummary,
    int? totalTrays,
    double? totalAmount,
    DateTime? orderDate,
    bool? isRead,
  }) {
    return OrderNotification(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      orderNumber: orderNumber ?? this.orderNumber,
      customerName: customerName ?? this.customerName,
      itemsSummary: itemsSummary ?? this.itemsSummary,
      totalTrays: totalTrays ?? this.totalTrays,
      totalAmount: totalAmount ?? this.totalAmount,
      orderDate: orderDate ?? this.orderDate,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'order_number': orderNumber,
      'customer_name': customerName,
      'items_summary': itemsSummary,
      'total_trays': totalTrays,
      'total_amount': totalAmount,
      'order_date': orderDate.toIso8601String(),
      'is_read': isRead,
    };
  }

  factory OrderNotification.fromJson(Map<String, dynamic> json) {
    return OrderNotification(
      id: json['id'] as int,
      orderId: json['order_id'] as int,
      orderNumber: json['order_number'] as String,
      customerName: json['customer_name'] as String,
      itemsSummary: json['items_summary'] as String,
      totalTrays: json['total_trays'] as int? ?? 0,
      totalAmount: (json['total_amount'] as num).toDouble(),
      orderDate: DateTime.parse(json['order_date'] as String),
      isRead: json['is_read'] as bool? ?? false,
    );
  }
}
