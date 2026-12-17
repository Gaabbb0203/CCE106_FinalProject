enum TicketStatus {
  open('Open'),
  inProgress('In Progress'),
  resolved('Resolved'),
  closed('Closed');

  final String label;
  const TicketStatus(this.label);

  static TicketStatus fromString(String val) {
    switch (val.toLowerCase()) {
      case 'open':
        return TicketStatus.open;
      case 'in progress':
        return TicketStatus.inProgress;
      case 'resolved':
        return TicketStatus.resolved;
      case 'closed':
        return TicketStatus.closed;
      default:
        return TicketStatus.open;
    }
  }
}

class CustomerTicket {
  final int id;
  final String customerName;
  final String contactNumber;
  final String concernType; // 'Inquiry', 'Complaint', 'Feedback'
  final String description;
  final TicketStatus status;
  final String assignedEmployee;
  final DateTime date;
  final String resolutionNotes;

  CustomerTicket({
    required this.id,
    required this.customerName,
    required this.contactNumber,
    required this.concernType,
    required this.description,
    this.status = TicketStatus.open,
    this.assignedEmployee = 'Customer Service',
    required this.date,
    this.resolutionNotes = '',
  });

  CustomerTicket copyWith({
    int? id,
    String? customerName,
    String? contactNumber,
    String? concernType,
    String? description,
    TicketStatus? status,
    String? assignedEmployee,
    DateTime? date,
    String? resolutionNotes,
  }) {
    return CustomerTicket(
      id: id ?? this.id,
      customerName: customerName ?? this.customerName,
      contactNumber: contactNumber ?? this.contactNumber,
      concernType: concernType ?? this.concernType,
      description: description ?? this.description,
      status: status ?? this.status,
      assignedEmployee: assignedEmployee ?? this.assignedEmployee,
      date: date ?? this.date,
      resolutionNotes: resolutionNotes ?? this.resolutionNotes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customer_name': customerName,
      'contact_number': contactNumber,
      'concern_type': concernType,
      'description': description,
      'status': status.label,
      'assigned_employee': assignedEmployee,
      'date': date.toIso8601String(),
      'resolution_notes': resolutionNotes,
    };
  }

  factory CustomerTicket.fromJson(Map<String, dynamic> json) {
    return CustomerTicket(
      id: json['id'] as int,
      customerName: json['customer_name'] as String,
      contactNumber: json['contact_number'] as String,
      concernType: json['concern_type'] as String,
      description: json['description'] as String,
      status: TicketStatus.fromString(json['status'] as String),
      assignedEmployee: json['assigned_employee'] as String? ?? 'Staff',
      date: DateTime.parse(json['date'] as String),
      resolutionNotes: json['resolution_notes'] as String? ?? '',
    );
  }
}
