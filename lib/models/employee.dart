enum EmployeeRole {
  administrator('Administrator'),
  customer('Customer'),
  inventoryClerk('Inventory Clerk'),
  accounting('Accounting Staff'),
  customerService('Customer Service');

  final String label;
  const EmployeeRole(this.label);

  static EmployeeRole fromString(String role) {
    switch (role.toLowerCase()) {
      case 'administrator':
      case 'admin':
        return EmployeeRole.administrator;
      case 'customer':
      case 'cashier':
      case 'sales staff':
        return EmployeeRole.customer;
      case 'inventory clerk':
      case 'inventory staff':
        return EmployeeRole.inventoryClerk;
      case 'accounting':
      case 'accounting staff':
        return EmployeeRole.accounting;
      case 'customer service':
      case 'customer service staff':
        return EmployeeRole.customerService;
      default:
        return EmployeeRole.customer;
    }
  }
}

class Employee {
  final int id;
  final String name;
  final String email;
  final EmployeeRole role;
  final String status; // 'Active' or 'Inactive'
  final String password;
  final String phone;
  final DateTime? lastLogin;
  final DateTime createdAt;

  Employee({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.status = 'Active',
    required this.password,
    this.phone = '',
    this.lastLogin,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  bool get isActive => status.toLowerCase() == 'active';

  Employee copyWith({
    int? id,
    String? name,
    String? email,
    EmployeeRole? role,
    String? status,
    String? password,
    String? phone,
    DateTime? lastLogin,
    DateTime? createdAt,
  }) {
    return Employee(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      status: status ?? this.status,
      password: password ?? this.password,
      phone: phone ?? this.phone,
      lastLogin: lastLogin ?? this.lastLogin,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role.label,
      'status': status,
      'password': password,
      'phone': phone,
      'last_login': lastLogin?.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      role: EmployeeRole.fromString(json['role'] as String),
      status: json['status'] as String? ?? 'Active',
      password: json['password'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      lastLogin: json['last_login'] != null
          ? DateTime.tryParse(json['last_login'] as String)
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
    );
  }
}
