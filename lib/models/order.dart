import 'order_item.dart';

enum OrderStatus {
  completed('Completed'),
  pending('Pending'),
  cancelled('Cancelled');

  final String label;
  const OrderStatus(this.label);

  static OrderStatus fromString(String val) {
    switch (val.toLowerCase()) {
      case 'completed':
        return OrderStatus.completed;
      case 'pending':
        return OrderStatus.pending;
      case 'cancelled':
        return OrderStatus.cancelled;
      default:
        return OrderStatus.pending;
    }
  }
}

enum PickupStage {
  placed('Placed'),
  confirmed('Confirmed'),
  readyForPickup('Ready for Pickup'),
  completed('Picked Up');

  final String label;
  const PickupStage(this.label);

  static PickupStage fromString(String? val) {
    switch ((val ?? '').toLowerCase()) {
      case 'placed':
        return PickupStage.placed;
      case 'confirmed':
        return PickupStage.confirmed;
      case 'ready for pickup':
        return PickupStage.readyForPickup;
      case 'picked up':
      case 'completed':
        return PickupStage.completed;
      default:
        return PickupStage.completed;
    }
  }
}

class CustomerOrder {
  final int id;
  final String orderNumber; // e.g. "#55"
  final String customerName;
  final DateTime date;
  final double totalAmount;
  final OrderStatus status;
  final String paymentStatus; // 'Paid', 'Pending', 'Cancelled'
  final String paymentMethod; // 'Cash', 'GCash', 'Bank Transfer'
  final String cashierName;
  final String fulfillmentType; // 'Store Pickup'
  final PickupStage pickupStage;
  final String contactNumber;
  final String pickupNote;
  final List<OrderItem> items;

  CustomerOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.date,
    required this.totalAmount,
    required this.status,
    required this.paymentStatus,
    this.paymentMethod = 'Cash',
    required this.cashierName,
    this.fulfillmentType = 'Store Pickup',
    PickupStage? pickupStage,
    this.contactNumber = '',
    this.pickupNote = '',
    required this.items,
  }) : pickupStage = pickupStage ??
            (status == OrderStatus.completed
                ? PickupStage.completed
                : PickupStage.placed);

  int get totalTrays => items.fold(0, (sum, item) => sum + item.quantity);

  CustomerOrder copyWith({
    int? id,
    String? orderNumber,
    String? customerName,
    DateTime? date,
    double? totalAmount,
    OrderStatus? status,
    String? paymentStatus,
    String? paymentMethod,
    String? cashierName,
    String? fulfillmentType,
    PickupStage? pickupStage,
    String? contactNumber,
    String? pickupNote,
    List<OrderItem>? items,
  }) {
    return CustomerOrder(
      id: id ?? this.id,
      orderNumber: orderNumber ?? this.orderNumber,
      customerName: customerName ?? this.customerName,
      date: date ?? this.date,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      cashierName: cashierName ?? this.cashierName,
      fulfillmentType: fulfillmentType ?? this.fulfillmentType,
      pickupStage: pickupStage ?? this.pickupStage,
      contactNumber: contactNumber ?? this.contactNumber,
      pickupNote: pickupNote ?? this.pickupNote,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_number': orderNumber,
      'customer_name': customerName,
      'date': date.toIso8601String(),
      'total_amount': totalAmount,
      'status': status.label,
      'payment_status': paymentStatus,
      'payment_method': paymentMethod,
      'cashier_name': cashierName,
      'fulfillment_type': fulfillmentType,
      'pickup_stage': pickupStage.label,
      'contact_number': contactNumber,
      'pickup_note': pickupNote,
      'items': items.map((e) => e.toJson()).toList(),
    };
  }

  factory CustomerOrder.fromJson(Map<String, dynamic> json) {
    final status = OrderStatus.fromString(json['status'] as String);
    return CustomerOrder(
      id: json['id'] as int,
      orderNumber: json['order_number'] as String,
      customerName: json['customer_name'] as String,
      date: DateTime.parse(json['date'] as String),
      totalAmount: (json['total_amount'] as num).toDouble(),
      status: status,
      paymentStatus: json['payment_status'] as String? ?? 'Paid',
      paymentMethod: json['payment_method'] as String? ?? 'Cash',
      cashierName: json['cashier_name'] as String? ?? 'Administrator',
      fulfillmentType: json['fulfillment_type'] as String? ?? 'Store Pickup',
      pickupStage: json['pickup_stage'] != null
          ? PickupStage.fromString(json['pickup_stage'] as String)
          : (status == OrderStatus.completed
              ? PickupStage.completed
              : PickupStage.placed),
      contactNumber: json['contact_number'] as String? ?? '',
      pickupNote: json['pickup_note'] as String? ?? '',
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
