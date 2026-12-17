import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:davao_golden_eggs/services/system_repository.dart';
import 'package:davao_golden_eggs/models/employee.dart';
import 'package:davao_golden_eggs/models/order.dart';
import 'package:davao_golden_eggs/models/product.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Davao Golden Eggs System Logic & Test Cases', () {
    test('TC-001 & TC-002: Authentication validation and audit logging', () async {
      final repo = SystemRepository();
      await repo.init();

      // TC-002: Login failure - incorrect password
      expect(() => repo.login('Admin', 'wrongpassword'), throwsException);

      // TC-003: Login failure - unregistered email
      expect(() => repo.login('ghost@user.com', 'admin123'), throwsException);

      // TC-001: Valid login
      final success = await repo.login('Admin', 'admin123');
      expect(success, isTrue);
      expect(repo.currentUser?.name, equals('Administrator'));

      // Check audit log logged the login event
      expect(repo.auditLogs.any((l) => l.action == 'User Login'), isTrue);
    });

    test('TC-094 & TC-095: Inventory stock adjustments (Add & Set)', () async {
      final repo = SystemRepository();
      await repo.init();

      final product = repo.products.firstWhere((p) => p.name == 'White Eggs' && p.size == EggSize.jumbo);
      final initialStock = product.trayStock;

      // TC-094: Update stock (Add)
      repo.updateProductStock(productId: product.id, amount: 10, isAdd: true);
      final updatedProd = repo.products.firstWhere((p) => p.id == product.id);
      expect(updatedProd.trayStock, equals(initialStock + 10));

      // TC-095: Update stock (Set)
      repo.updateProductStock(productId: product.id, amount: 75, isAdd: false);
      final setProd = repo.products.firstWhere((p) => p.id == product.id);
      expect(setProd.trayStock, equals(75));
    });

    test('TC-046 & TC-048 & TC-102: POS Order creation, stock deduction, and math validation', () async {
      final repo = SystemRepository();
      await repo.init();
      await repo.login('Admin', 'admin123');

      final jumbo = repo.products.firstWhere((p) => p.name == 'White Eggs' && p.size == EggSize.jumbo);
      final crack = repo.products.firstWhere((p) => p.name == 'Crack');

      final initialJumboStock = jumbo.trayStock;
      final initialCrackStock = crack.trayStock;

      // Create order with 3 trays of Jumbo @ ₱280 (₱840) and 4 trays of Crack @ ₱120 (₱480) = ₱1,320.00
      final order = repo.createOrder(
        customerName: 'Juan Dela Cruz',
        cartItems: [
          {'product': jumbo, 'quantity': 3},
          {'product': crack, 'quantity': 4},
        ],
        paymentMethod: 'Cash',
      );

      // TC-102 & TC-103: Total Amount and Subtotals
      expect(order.items[0].subtotal, equals(840.00));
      expect(order.items[1].subtotal, equals(480.00));
      expect(order.totalAmount, equals(1320.00));
      expect(order.totalTrays, equals(7));

      // Stock deduction verification
      final afterJumbo = repo.products.firstWhere((p) => p.id == jumbo.id);
      final afterCrack = repo.products.firstWhere((p) => p.id == crack.id);
      expect(afterJumbo.trayStock, equals(initialJumboStock - 3));
      expect(afterCrack.trayStock, equals(initialCrackStock - 4));

      // Audit Log recorded
      expect(repo.auditLogs.first.action, equals('Product Sold'));
    });

    test('TC-072: Employee registration and role assignment', () async {
      final repo = SystemRepository();
      await repo.init();
      await repo.login('Admin', 'admin123');

      final initialCount = repo.employees.length;
      repo.addEmployee(
        name: 'Carlos Mendoza',
        email: 'carlos@davaogoldeneggs.com',
        role: EmployeeRole.accounting,
        status: 'Active',
        password: 'password123',
      );

      expect(repo.employees.length, equals(initialCount + 1));
      final newEmp = repo.employees.firstWhere((e) => e.email == 'carlos@davaogoldeneggs.com');
      expect(newEmp.role, equals(EmployeeRole.accounting));
      expect(newEmp.isActive, isTrue);

      // Duplicate email rejection
      expect(
        () => repo.addEmployee(
          name: 'Carlos Duplicate',
          email: 'carlos@davaogoldeneggs.com',
          role: EmployeeRole.customer,
          status: 'Active',
          password: 'password123',
        ),
        throwsException,
      );
    });

    test('TC-024: Low Stock counter accuracy', () async {
      final repo = SystemRepository();
      await repo.init();

      // Product #9 was seeded with 18 trays (< 20 trays = low stock)
      expect(repo.lowStockCount, greaterThanOrEqualTo(1));
    });

    test('Customer registration, login, Google Sign-In, and ordering flow', () async {
      final repo = SystemRepository();
      await repo.init();

      // Register a new customer
      final customer = await repo.registerCustomer(
        name: 'Maria Clara',
        email: 'maria.clara@gmail.com',
        password: 'password123',
      );
      expect(customer.role, equals(EmployeeRole.customer));

      // Duplicate email rejected
      expect(
        () => repo.registerCustomer(
          name: 'Maria Duplicate',
          email: 'maria.clara@gmail.com',
          password: 'password123',
        ),
        throwsException,
      );

      // Login with newly registered customer
      final loggedIn = await repo.login('maria.clara@gmail.com', 'password123');
      expect(loggedIn, isTrue);
      expect(repo.currentUser?.role, equals(EmployeeRole.customer));
      await repo.logout();

      // Google Sign-In auto-creates & logs in new Google user as Customer
      final googleUser = await repo.loginWithGoogle(
        email: 'newgoogleuser@gmail.com',
        displayName: 'Google Customer',
      );
      expect(googleUser.role, equals(EmployeeRole.customer));
      expect(repo.currentUser?.email, equals('newgoogleuser@gmail.com'));

      // Customer places order -> triggers Admin notification & updates inventory
      final product = repo.products.first;
      final prevStock = product.trayStock;
      final placedOrder = repo.createOrder(
        customerName: googleUser.name,
        cartItems: [
          {'product': product, 'quantity': 2},
        ],
        paymentMethod: 'GCash',
      );

      expect(repo.products.first.trayStock, equals(prevStock - 2));
      expect(repo.unreadOrderNotificationsCount, equals(1));
      expect(repo.orderNotifications.first.orderNumber, equals(placedOrder.orderNumber));
      expect(repo.orderNotifications.first.customerName, equals('Google Customer'));

      // Customer only sees their own orders
      final myOrders = repo.ordersForCustomer(googleUser);
      expect(myOrders.length, equals(1));
      expect(myOrders.first.id, equals(placedOrder.id));

      // Admin marks notification as read
      repo.markAllOrderNotificationsRead();
      expect(repo.unreadOrderNotificationsCount, equals(0));

      // Pickup lifecycle: Pending -> Confirmed -> Completed
      expect(placedOrder.status, equals(OrderStatus.pending));
      repo.updateOrderPickupStage(placedOrder.id, PickupStage.completed);
      final updatedOrder = repo.orders.firstWhere((o) => o.id == placedOrder.id);
      expect(updatedOrder.status, equals(OrderStatus.completed));

      // Reorder adds items back into shared cart
      final addedCount = repo.reorderOrder(updatedOrder);
      expect(addedCount, equals(2));
      expect(repo.cart[product.id], equals(2));

      // Cancel pending order restores inventory stock
      final pendingOrder = repo.createOrder(
        customerName: googleUser.name,
        cartItems: [
          {'product': product, 'quantity': 3},
        ],
        paymentMethod: 'Cash',
      );
      final stockAfterOrder = repo.products.first.trayStock;
      repo.cancelOrder(pendingOrder.id);
      expect(repo.products.first.trayStock, equals(stockAfterOrder + 3));
      expect(
        repo.orders.firstWhere((o) => o.id == pendingOrder.id).status,
        equals(OrderStatus.cancelled),
      );
    });
  });
}
