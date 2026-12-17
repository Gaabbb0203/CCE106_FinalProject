import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:davao_golden_eggs/main.dart';
import 'package:davao_golden_eggs/services/system_repository.dart';
import 'package:davao_golden_eggs/services/system_providers.dart';
import 'package:davao_golden_eggs/models/employee.dart';
import 'package:davao_golden_eggs/models/product.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders login screen initially', (WidgetTester tester) async {
    final repo = SystemRepository();
    await repo.init();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          systemRepositoryProvider.overrideWith((ref) => repo),
        ],
        child: const DavaoGoldenEggsApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Davao Golden Eggs'), findsWidgets);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with Google'), findsOneWidget);
    expect(find.text('Register'), findsOneWidget);
  });

  test('SystemRepository authentication works with Admin / admin123', () async {
    final repo = SystemRepository();
    await repo.init();

    expect(repo.currentUser, isNull);

    // Valid login
    final success = await repo.login('Admin', 'admin123');
    expect(success, isTrue);
    expect(repo.currentUser, isNotNull);
    expect(repo.currentUser!.role, equals(EmployeeRole.administrator));

    // Verify seeded inventory count (9 products)
    expect(repo.products.length, equals(9));

    // Stock deduction and order checkout
    final initialStock = repo.products.first.trayStock;
    final order = repo.createOrder(
      customerName: 'Test Client',
      cartItems: [
        {'product': repo.products.first, 'quantity': 2}
      ],
      paymentMethod: 'Cash',
    );

    expect(order.totalTrays, equals(2));
    expect(repo.products.first.trayStock, equals(initialStock - 2));

    // Insufficient stock check
    expect(
      () => repo.createOrder(
        customerName: 'Overbuy Client',
        cartItems: [
          {'product': repo.products.first, 'quantity': 9999}
        ],
        paymentMethod: 'Cash',
      ),
      throwsException,
    );

    await repo.logout();
    expect(repo.currentUser, isNull);
  });
}
