import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../models/audit_log.dart';
import '../models/customer_ticket.dart';
import '../models/employee.dart';
import '../models/order.dart';
import '../models/order_notification.dart';
import '../models/product.dart';

class FirebaseDatabaseService {
  bool get isAvailable => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _db => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _employeesCol =>
      _db.collection('employees');
  CollectionReference<Map<String, dynamic>> get _productsCol =>
      _db.collection('products');
  CollectionReference<Map<String, dynamic>> get _ordersCol =>
      _db.collection('orders');
  CollectionReference<Map<String, dynamic>> get _auditLogsCol =>
      _db.collection('audit_logs');
  CollectionReference<Map<String, dynamic>> get _ticketsCol =>
      _db.collection('customer_tickets');
  CollectionReference<Map<String, dynamic>> get _notificationsCol =>
      _db.collection('order_notifications');

  Future<bool> hasAnySeededData() async {
    if (!isAvailable) return false;
    final snap = await _employeesCol.limit(1).get();
    return snap.docs.isNotEmpty;
  }

  Future<void> seedAll({
    required List<Employee> employees,
    required List<Product> products,
    required List<CustomerOrder> orders,
    required List<AuditLog> auditLogs,
    required List<CustomerTicket> tickets,
    required List<OrderNotification> notifications,
  }) async {
    if (!isAvailable) return;
    final batch = _db.batch();

    for (final e in employees) {
      batch.set(_employeesCol.doc('${e.id}'), e.toJson());
    }
    for (final p in products) {
      batch.set(_productsCol.doc('${p.id}'), p.toJson());
    }
    for (final o in orders) {
      batch.set(_ordersCol.doc('${o.id}'), o.toJson());
    }
    for (final l in auditLogs) {
      batch.set(_auditLogsCol.doc('${l.id}'), l.toJson());
    }
    for (final t in tickets) {
      batch.set(_ticketsCol.doc('${t.id}'), t.toJson());
    }
    for (final n in notifications) {
      batch.set(_notificationsCol.doc('${n.id}'), n.toJson());
    }

    await batch.commit();
  }

  Future<Map<String, dynamic>> fetchAll() async {
    final results = await Future.wait([
      _employeesCol.get(),
      _productsCol.get(),
      _ordersCol.get(),
      _auditLogsCol.get(),
      _ticketsCol.get(),
      _notificationsCol.get(),
    ]);

    return {
      'employees': results[0]
          .docs
          .map((d) => Employee.fromJson(d.data()))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id)),
      'products': results[1]
          .docs
          .map((d) => Product.fromJson(d.data()))
          .toList()
        ..sort((a, b) => a.id.compareTo(b.id)),
      'orders': results[2]
          .docs
          .map((d) => CustomerOrder.fromJson(d.data()))
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id)),
      'auditLogs': results[3]
          .docs
          .map((d) => AuditLog.fromJson(d.data()))
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id)),
      'tickets': results[4]
          .docs
          .map((d) => CustomerTicket.fromJson(d.data()))
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id)),
      'notifications': results[5]
          .docs
          .map((d) => OrderNotification.fromJson(d.data()))
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id)),
    };
  }

  List<StreamSubscription<dynamic>> listenAll({
    required void Function(List<Employee>) onEmployees,
    required void Function(List<Product>) onProducts,
    required void Function(List<CustomerOrder>) onOrders,
    required void Function(List<AuditLog>) onAuditLogs,
    required void Function(List<CustomerTicket>) onTickets,
    required void Function(List<OrderNotification>) onNotifications,
  }) {
    if (!isAvailable) return [];

    return [
      _employeesCol.snapshots().listen((snap) {
        final list = snap.docs.map((d) => Employee.fromJson(d.data())).toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        onEmployees(list);
      }),
      _productsCol.snapshots().listen((snap) {
        final list = snap.docs.map((d) => Product.fromJson(d.data())).toList()
          ..sort((a, b) => a.id.compareTo(b.id));
        onProducts(list);
      }),
      _ordersCol.snapshots().listen((snap) {
        final list =
            snap.docs.map((d) => CustomerOrder.fromJson(d.data())).toList()
              ..sort((a, b) => b.id.compareTo(a.id));
        onOrders(list);
      }),
      _auditLogsCol.snapshots().listen((snap) {
        final list = snap.docs.map((d) => AuditLog.fromJson(d.data())).toList()
          ..sort((a, b) => b.id.compareTo(a.id));
        onAuditLogs(list);
      }),
      _ticketsCol.snapshots().listen((snap) {
        final list =
            snap.docs.map((d) => CustomerTicket.fromJson(d.data())).toList()
              ..sort((a, b) => b.id.compareTo(a.id));
        onTickets(list);
      }),
      _notificationsCol.snapshots().listen((snap) {
        final list =
            snap.docs.map((d) => OrderNotification.fromJson(d.data())).toList()
              ..sort((a, b) => b.id.compareTo(a.id));
        onNotifications(list);
      }),
    ];
  }

  Future<void> saveEmployee(Employee employee) async {
    if (!isAvailable) return;
    await _employeesCol.doc('${employee.id}').set(employee.toJson());
  }

  Future<void> deleteEmployee(int id) async {
    if (!isAvailable) return;
    await _employeesCol.doc('$id').delete();
  }

  Future<void> saveProduct(Product product) async {
    if (!isAvailable) return;
    await _productsCol.doc('${product.id}').set(product.toJson());
  }

  Future<void> deleteProduct(int id) async {
    if (!isAvailable) return;
    await _productsCol.doc('$id').delete();
  }

  Future<void> saveOrder(CustomerOrder order) async {
    if (!isAvailable) return;
    await _ordersCol.doc('${order.id}').set(order.toJson());
  }

  Future<void> saveAuditLog(AuditLog log) async {
    if (!isAvailable) return;
    await _auditLogsCol.doc('${log.id}').set(log.toJson());
  }

  Future<void> saveTicket(CustomerTicket ticket) async {
    if (!isAvailable) return;
    await _ticketsCol.doc('${ticket.id}').set(ticket.toJson());
  }

  Future<void> saveOrderNotification(OrderNotification notification) async {
    if (!isAvailable) return;
    await _notificationsCol
        .doc('${notification.id}')
        .set(notification.toJson());
  }

  Future<void> markAllNotificationsRead(
      List<OrderNotification> notifications) async {
    if (!isAvailable) return;
    final batch = _db.batch();
    for (final n in notifications) {
      batch.set(_notificationsCol.doc('${n.id}'), n.toJson());
    }
    await batch.commit();
  }
}
