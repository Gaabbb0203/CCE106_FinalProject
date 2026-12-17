import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'system_repository.dart';
import '../models/employee.dart';
import '../models/product.dart';
import '../models/order.dart';
import '../models/audit_log.dart';
import '../models/customer_ticket.dart';
import '../models/order_notification.dart';

final systemRepositoryProvider = ChangeNotifierProvider<SystemRepository>((ref) {
  return SystemRepository();
});

final currentUserProvider = Provider<Employee?>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.currentUser;
});

final productsProvider = Provider<List<Product>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.products;
});

final employeesProvider = Provider<List<Employee>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.employees;
});

final ordersProvider = Provider<List<CustomerOrder>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.orders;
});

final auditLogsProvider = Provider<List<AuditLog>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.auditLogs;
});

final ticketsProvider = Provider<List<CustomerTicket>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.tickets;
});

final orderNotificationsProvider = Provider<List<OrderNotification>>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.orderNotifications;
});

final unreadOrderNotificationsCountProvider = Provider<int>((ref) {
  final repo = ref.watch(systemRepositoryProvider);
  return repo.unreadOrderNotificationsCount;
});
