class AuditLog {
  final int id;
  final DateTime timestamp;
  final String userName;
  final String userRole;
  final String action; // 'User Login', 'Product Sold', 'Employee Created', 'Stock Updated'
  final String description;
  final String model; // e.g., 'User #9', 'Order #55', 'Product #1'

  AuditLog({
    required this.id,
    required this.timestamp,
    required this.userName,
    required this.userRole,
    required this.action,
    required this.description,
    required this.model,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'user_name': userName,
      'user_role': userRole,
      'action': action,
      'description': description,
      'model': model,
    };
  }

  factory AuditLog.fromJson(Map<String, dynamic> json) {
    return AuditLog(
      id: json['id'] as int,
      timestamp: DateTime.parse(json['timestamp'] as String),
      userName: json['user_name'] as String,
      userRole: json['user_role'] as String,
      action: json['action'] as String,
      description: json['description'] as String,
      model: json['model'] as String,
    );
  }
}
