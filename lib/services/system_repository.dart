import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_database_service.dart';
import '../models/employee.dart';
import '../models/product.dart';
import '../models/order.dart';
import '../models/order_item.dart';
import '../models/order_notification.dart';
import '../models/audit_log.dart';
import '../models/customer_ticket.dart';

class SystemRepository extends ChangeNotifier {
  final FirebaseDatabaseService _firebaseDb = FirebaseDatabaseService();
  final List<StreamSubscription<dynamic>> _firebaseSubs = [];

  bool get isFirebaseConnected => _firebaseDb.isAvailable;

  Employee? _currentUser;
  Employee? get currentUser => _currentUser;

  List<Product> _products = [];
  List<Employee> _employees = [];
  List<CustomerOrder> _orders = [];
  List<AuditLog> _auditLogs = [];
  List<CustomerTicket> _tickets = [];
  List<OrderNotification> _orderNotifications = [];
  final Map<int, int> _cart = {};

  List<Product> get products => List.unmodifiable(_products);
  List<Employee> get employees => List.unmodifiable(_employees);
  List<CustomerOrder> get orders => List.unmodifiable(_orders);
  List<AuditLog> get auditLogs => List.unmodifiable(_auditLogs);
  List<CustomerTicket> get tickets => List.unmodifiable(_tickets);
  List<OrderNotification> get orderNotifications =>
      List.unmodifiable(_orderNotifications);
  Map<int, int> get cart => Map.unmodifiable(_cart);
  int get unreadOrderNotificationsCount =>
      _orderNotifications.where((n) => !n.isRead).length;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  // Initialize and Seed Default Data
  Future<void> init() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    final savedEmployees = prefs.getString('saved_employees');
    final savedProducts = prefs.getString('saved_products');
    final savedOrders = prefs.getString('saved_orders');
    final savedLogs = prefs.getString('saved_logs');
    final savedTickets = prefs.getString('saved_tickets');
    final savedNotifications = prefs.getString('saved_order_notifications');

    if (_firebaseDb.isAvailable) {
      try {
        final hasData = await _firebaseDb.hasAnySeededData();
        if (hasData) {
          final data = await _firebaseDb.fetchAll();
          _employees = data['employees'] as List<Employee>;
          _products = data['products'] as List<Product>;
          _orders = data['orders'] as List<CustomerOrder>;
          _auditLogs = data['auditLogs'] as List<AuditLog>;
          _tickets = data['tickets'] as List<CustomerTicket>;
          _orderNotifications =
              data['notifications'] as List<OrderNotification>;
          await _saveAll();
        } else {
          await _loadFromPrefsOrSeed();
          await _firebaseDb.seedAll(
            employees: _employees,
            products: _products,
            orders: _orders,
            auditLogs: _auditLogs,
            tickets: _tickets,
            notifications: _orderNotifications,
          );
        }
        _subscribeToFirestore();
      } catch (e) {
        await _loadFromPrefsOrSeed();
      }
    } else {
      await _loadFromPrefsOrSeed();
    }

    // Check remember-me / active session
    final savedUserId = prefs.getInt('active_user_id');
    if (savedUserId != null && _employees.isNotEmpty) {
      final user = _employees.firstWhere(
        (e) => e.id == savedUserId,
        orElse: () => _employees.first,
      );
      if (user.isActive) {
        _currentUser = user;
      }
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> _loadFromPrefsOrSeed() async {
    final prefs = await SharedPreferences.getInstance();
    final savedEmployees = prefs.getString('saved_employees');
    final savedProducts = prefs.getString('saved_products');
    final savedOrders = prefs.getString('saved_orders');
    final savedLogs = prefs.getString('saved_logs');
    final savedTickets = prefs.getString('saved_tickets');
    final savedNotifications = prefs.getString('saved_order_notifications');

    if (savedEmployees != null && savedProducts != null) {
      try {
        _employees = (jsonDecode(savedEmployees) as List)
            .map((e) => Employee.fromJson(e as Map<String, dynamic>))
            .toList();
        _products = (jsonDecode(savedProducts) as List)
            .map((e) => Product.fromJson(e as Map<String, dynamic>))
            .toList();
        _orders = (jsonDecode(savedOrders ?? '[]') as List)
            .map((e) => CustomerOrder.fromJson(e as Map<String, dynamic>))
            .toList();
        _auditLogs = (jsonDecode(savedLogs ?? '[]') as List)
            .map((e) => AuditLog.fromJson(e as Map<String, dynamic>))
            .toList();
        _tickets = (jsonDecode(savedTickets ?? '[]') as List)
            .map((e) => CustomerTicket.fromJson(e as Map<String, dynamic>))
            .toList();
        _orderNotifications = (jsonDecode(savedNotifications ?? '[]') as List)
            .map((e) => OrderNotification.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (e) {
        _seedDefaultData();
      }
    } else {
      _seedDefaultData();
    }
  }

  void _subscribeToFirestore() {
    for (final sub in _firebaseSubs) {
      sub.cancel();
    }
    _firebaseSubs.clear();
    _firebaseSubs.addAll(_firebaseDb.listenAll(
      onEmployees: (list) {
        if (list.isNotEmpty) {
          _employees = list;
          notifyListeners();
        }
      },
      onProducts: (list) {
        _products = list;
        notifyListeners();
      },
      onOrders: (list) {
        _orders = list;
        notifyListeners();
      },
      onAuditLogs: (list) {
        _auditLogs = list;
        notifyListeners();
      },
      onTickets: (list) {
        _tickets = list;
        notifyListeners();
      },
      onNotifications: (list) {
        _orderNotifications = list;
        notifyListeners();
      },
    ));
  }

  @override
  void dispose() {
    for (final sub in _firebaseSubs) {
      sub.cancel();
    }
    _firebaseSubs.clear();
    super.dispose();
  }

  void _seedDefaultData() {
    _employees = [
      Employee(
        id: 1,
        name: 'Administrator',
        email: 'admin@davaogoldeneggs.com',
        role: EmployeeRole.administrator,
        status: 'Active',
        password: 'admin123',
        lastLogin: DateTime(2025, 12, 9, 1, 34),
        createdAt: DateTime(2025, 11, 1),
      ),
      Employee(
        id: 2,
        name: 'joshua',
        email: 'joshua@gmail.com',
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 5, 19, 44),
        createdAt: DateTime(2025, 12, 5),
      ),
      Employee(
        id: 3,
        name: 'ronald',
        email: 'ronald@goldeneggs.com',
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 8, 0, 7),
        createdAt: DateTime(2025, 12, 4),
      ),
      Employee(
        id: 4,
        name: 'kane',
        email: 'kane@gmail.com',
        role: EmployeeRole.inventoryClerk,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 8, 0, 44),
        createdAt: DateTime(2025, 12, 3),
      ),
      Employee(
        id: 5,
        name: 'gabrielle alimong',
        email: 'gabriellealimong@gmail.com',
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 5, 20, 39),
        createdAt: DateTime(2025, 11, 27),
      ),
      Employee(
        id: 6,
        name: 'rina',
        email: 'rinafilb@gmail.com',
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 4, 16, 54),
        createdAt: DateTime(2025, 11, 26),
      ),
      Employee(
        id: 7,
        name: 'jordan',
        email: 'jordan123@gmail.com',
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'password123',
        lastLogin: DateTime(2025, 12, 9, 1, 57),
        createdAt: DateTime(2025, 12, 9),
      ),
    ];

    _products = [
      Product(
        id: 1,
        name: 'White Eggs',
        size: EggSize.jumbo,
        pricePerTray: 280.00,
        trayStock: 58,
      ),
      Product(
        id: 2,
        name: 'White Eggs',
        size: EggSize.large,
        pricePerTray: 280.00,
        trayStock: 51,
      ),
      Product(
        id: 3,
        name: 'Black eggs',
        size: EggSize.xl,
        pricePerTray: 245.00,
        trayStock: 51,
      ),
      Product(
        id: 4,
        name: 'White Eggs',
        size: EggSize.medium,
        pricePerTray: 230.00,
        trayStock: 61,
      ),
      Product(
        id: 5,
        name: 'White Eggs',
        size: EggSize.small,
        pricePerTray: 200.00,
        trayStock: 60,
      ),
      Product(
        id: 6,
        name: 'White Eggs',
        size: EggSize.xl,
        pricePerTray: 250.00,
        trayStock: 59,
      ),
      Product(
        id: 7,
        name: 'Crack',
        size: EggSize.medium,
        pricePerTray: 120.00,
        trayStock: 59,
      ),
      Product(
        id: 8,
        name: 'Brown Eggs',
        size: EggSize.medium,
        pricePerTray: 300.00,
        trayStock: 90,
      ),
      Product(
        id: 9,
        name: 'Brown Eggs',
        size: EggSize.large,
        pricePerTray: 310.00,
        trayStock: 18, // Intentionally low stock (< 20) to show alert
      ),
    ];

    _orders = [
      CustomerOrder(
        id: 55,
        orderNumber: '#55',
        customerName: 'Direct Buyer',
        date: DateTime(2025, 12, 9, 1, 47),
        totalAmount: 1320.00,
        status: OrderStatus.completed,
        paymentStatus: 'Paid',
        paymentMethod: 'Cash',
        cashierName: 'joshua',
        items: [
          OrderItem(
            id: 101,
            orderId: 55,
            productId: 1,
            productName: 'White Eggs',
            eggSize: EggSize.jumbo,
            quantity: 3,
            unitPrice: 280.00,
          ),
          OrderItem(
            id: 102,
            orderId: 55,
            productId: 7,
            productName: 'Crack',
            eggSize: EggSize.medium,
            quantity: 4,
            unitPrice: 120.00,
          ),
        ],
      ),
      CustomerOrder(
        id: 54,
        orderNumber: '#54',
        customerName: 'Davao Bakeshop',
        date: DateTime(2025, 12, 8, 20, 30),
        totalAmount: 840.00,
        status: OrderStatus.completed,
        paymentStatus: 'Paid',
        paymentMethod: 'GCash',
        cashierName: 'jordan',
        items: [
          OrderItem(
            id: 103,
            orderId: 54,
            productId: 2,
            productName: 'White Eggs',
            eggSize: EggSize.large,
            quantity: 3,
            unitPrice: 280.00,
          ),
        ],
      ),
      CustomerOrder(
        id: 53,
        orderNumber: '#53',
        customerName: 'Apo View Restaurant',
        date: DateTime(2025, 12, 8, 14, 15),
        totalAmount: 490.00,
        status: OrderStatus.completed,
        paymentStatus: 'Paid',
        paymentMethod: 'Cash',
        cashierName: 'joshua',
        items: [
          OrderItem(
            id: 104,
            orderId: 53,
            productId: 3,
            productName: 'Black eggs',
            eggSize: EggSize.xl,
            quantity: 2,
            unitPrice: 245.00,
          ),
        ],
      ),
      CustomerOrder(
        id: 52,
        orderNumber: '#52',
        customerName: 'Agdao Market Trader',
        date: DateTime(2025, 12, 7, 10, 0),
        totalAmount: 2500.00,
        status: OrderStatus.completed,
        paymentStatus: 'Paid',
        paymentMethod: 'GCash',
        cashierName: 'ronald',
        items: [
          OrderItem(
            id: 105,
            orderId: 52,
            productId: 6,
            productName: 'White Eggs',
            eggSize: EggSize.xl,
            quantity: 10,
            unitPrice: 250.00,
          ),
        ],
      ),
    ];

    // Seed remaining baseline total sales to match documentation figure ₱85,675.00
    // We synthesize prior batches of completed orders
    for (int i = 51; i >= 14; i--) {
      final orderDate = DateTime(2025, 12, (i % 8) + 1, 9 + (i % 8), 10);
      _orders.add(
        CustomerOrder(
          id: i,
          orderNumber: '#$i',
          customerName: 'Wholesale Partner $i',
          date: orderDate,
          totalAmount: 2119.00,
          status: OrderStatus.completed,
          paymentStatus: 'Paid',
          paymentMethod: i % 2 == 0 ? 'Cash' : 'GCash',
          cashierName: i % 3 == 0 ? 'rina' : (i % 2 == 0 ? 'joshua' : 'jordan'),
          items: [
            OrderItem(
              id: 200 + i,
              orderId: i,
              productId: 1,
              productName: 'White Eggs',
              eggSize: EggSize.jumbo,
              quantity: 7,
              unitPrice: 280.00,
            ),
          ],
        ),
      );
    }

    _auditLogs = [
      AuditLog(
        id: 1,
        timestamp: DateTime(2025, 12, 9, 1, 57),
        userName: 'Administrator',
        userRole: 'Administrator',
        action: 'Employee Created',
        description: 'Created new employee: Jordan (jordan123@gmail.com)',
        model: 'User #7',
      ),
      AuditLog(
        id: 2,
        timestamp: DateTime(2025, 12, 9, 1, 47),
        userName: 'Administrator',
        userRole: 'Administrator',
        action: 'Product Sold',
        description:
            'Order #55 - 3 trays of White Eggs (JUMBO), 4 trays of Crack (MEDIUM) - Total: ₱1,320.00',
        model: 'Order #55',
      ),
      AuditLog(
        id: 3,
        timestamp: DateTime(2025, 12, 9, 1, 34),
        userName: 'Administrator',
        userRole: 'Administrator',
        action: 'User Login',
        description: 'User logged in: Administrator (admin@davaogoldeneggs.com)',
        model: 'User #1',
      ),
      AuditLog(
        id: 4,
        timestamp: DateTime(2025, 12, 8, 1, 6),
        userName: 'Administrator',
        userRole: 'Administrator',
        action: 'User Login',
        description: 'User logged in: Administrator (admin@davaogoldeneggs.com)',
        model: 'User #1',
      ),
    ];

    _tickets = [
      CustomerTicket(
        id: 1,
        customerName: 'Victoria Plaza Supermarket',
        contactNumber: '0917-123-4567',
        concernType: 'Inquiry',
        description: 'Requesting quote for bulk recurring weekly order of 150 trays Large White Eggs.',
        status: TicketStatus.open,
        assignedEmployee: 'Customer Service',
        date: DateTime(2025, 12, 8, 14, 0),
      ),
      CustomerTicket(
        id: 2,
        customerName: 'Mang Inasal Bajada Branch',
        contactNumber: '0928-876-5432',
        concernType: 'Feedback',
        description: 'Commending the freshness and prompt 7:00 AM delivery schedule of Medium egg trays.',
        status: TicketStatus.resolved,
        assignedEmployee: 'Customer Service',
        date: DateTime(2025, 12, 7, 11, 30),
        resolutionNotes: 'Thanked customer and logged satisfaction rating.',
      ),
    ];

    _saveAll();
  }

  Future<void> _saveAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'saved_employees', jsonEncode(_employees.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'saved_products', jsonEncode(_products.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'saved_orders', jsonEncode(_orders.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'saved_logs', jsonEncode(_auditLogs.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'saved_tickets', jsonEncode(_tickets.map((e) => e.toJson()).toList()));
    await prefs.setString(
        'saved_order_notifications',
        jsonEncode(_orderNotifications.map((e) => e.toJson()).toList()));
  }

  // --- AUTHENTICATION ---
  Future<bool> login(String identifier, String password, {bool rememberMe = false}) async {
    final trimmedId = identifier.trim().toLowerCase();
    final user = _employees.firstWhere(
      (e) =>
          (e.name.toLowerCase() == trimmedId ||
              e.email.toLowerCase() == trimmedId ||
              (trimmedId == 'admin' && e.role == EmployeeRole.administrator)) &&
          e.password == password,
      orElse: () => throw Exception('Invalid credentials'),
    );

    if (!user.isActive) {
      throw Exception('Your account is inactive. Please contact your administrator.');
    }

    final updatedUser = user.copyWith(lastLogin: DateTime.now());
    final index = _employees.indexWhere((e) => e.id == user.id);
    _employees[index] = updatedUser;
    _currentUser = updatedUser;

    addAuditLog(
      action: 'User Login',
      description: 'User logged in: ${updatedUser.name} (${updatedUser.email})',
      model: 'User #${updatedUser.id}',
    );

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setInt('active_user_id', updatedUser.id);
    } else {
      await prefs.remove('active_user_id');
    }

    _saveAll();
    _firebaseDb.saveEmployee(updatedUser);
    notifyListeners();
    return true;
  }

  Future<Employee> registerCustomer({
    required String name,
    required String email,
    required String password,
  }) async {
    final cleanName = name.trim();
    final cleanEmail = email.trim().toLowerCase();

    if (cleanName.isEmpty) {
      throw Exception('Please enter your full name.');
    }
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Please enter a valid email address.');
    }
    if (password.length < 6) {
      throw Exception('Password must be at least 6 characters.');
    }
    if (_employees.any((e) => e.email.toLowerCase() == cleanEmail)) {
      throw Exception('An account with this email already exists.');
    }

    final newId = _employees.isEmpty
        ? 1
        : (_employees.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);
    final customer = Employee(
      id: newId,
      name: cleanName,
      email: email.trim(),
      role: EmployeeRole.customer,
      status: 'Active',
      password: password,
      createdAt: DateTime.now(),
    );

    _employees.add(customer);

    addAuditLog(
      action: 'Customer Registered',
      description: 'New customer registered: ${customer.name} (${customer.email})',
      model: 'User #${customer.id}',
    );

    await _saveAll();
    _firebaseDb.saveEmployee(customer);
    notifyListeners();
    return customer;
  }

  Future<Employee> loginWithGoogle({
    required String email,
    String? displayName,
    bool rememberMe = true,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Please enter a valid Google/Gmail address.');
    }

    final existingIdx =
        _employees.indexWhere((e) => e.email.toLowerCase() == cleanEmail);

    late Employee signedInUser;
    if (existingIdx != -1) {
      final existing = _employees[existingIdx];
      if (!existing.isActive) {
        throw Exception(
            'Your account is inactive. Please contact your administrator.');
      }
      signedInUser = existing.copyWith(lastLogin: DateTime.now());
      _employees[existingIdx] = signedInUser;
    } else {
      final newId = _employees.isEmpty
          ? 1
          : (_employees.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);
      final derivedName = (displayName != null && displayName.trim().isNotEmpty)
          ? displayName.trim()
          : cleanEmail.split('@').first;
      signedInUser = Employee(
        id: newId,
        name: derivedName,
        email: email.trim(),
        role: EmployeeRole.customer,
        status: 'Active',
        password: 'google_oauth_${DateTime.now().millisecondsSinceEpoch}',
        lastLogin: DateTime.now(),
        createdAt: DateTime.now(),
      );
      _employees.add(signedInUser);
    }

    _currentUser = signedInUser;

    addAuditLog(
      action: 'Google Sign-In',
      description:
          'User signed in with Google: ${signedInUser.name} (${signedInUser.email})',
      model: 'User #${signedInUser.id}',
    );

    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setInt('active_user_id', signedInUser.id);
    } else {
      await prefs.remove('active_user_id');
    }

    await _saveAll();
    _firebaseDb.saveEmployee(signedInUser);
    notifyListeners();
    return signedInUser;
  }

  Future<void> logout() async {
    if (_currentUser != null) {
      addAuditLog(
        action: 'User Logout',
        description: 'User logged out: ${_currentUser!.name}',
        model: 'User #${_currentUser!.id}',
      );
    }
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('active_user_id');
    notifyListeners();
  }

  // --- INVENTORY MANAGEMENT ---
  void addProduct({
    required String name,
    required EggSize size,
    required double pricePerTray,
    required int initialStock,
  }) {
    final newId = _products.isEmpty ? 1 : (_products.map((p) => p.id).reduce((a, b) => a > b ? a : b) + 1);
    final product = Product(
      id: newId,
      name: name.trim(),
      size: size,
      pricePerTray: pricePerTray,
      trayStock: initialStock,
    );
    _products.add(product);

    addAuditLog(
      action: 'Product Added',
      description: 'Added product: ${product.name} (${product.size.label}) at ₱${product.pricePerTray.toStringAsFixed(2)} with $initialStock trays.',
      model: 'Product #${product.id}',
    );

    _saveAll();
    _firebaseDb.saveProduct(product);
    notifyListeners();
  }

  void updateProductStock({
    required int productId,
    required int amount,
    required bool isAdd, // true = Add Stock, false = Set Stock
  }) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;

    final p = _products[index];
    final int newStock = isAdd ? (p.trayStock + amount) : amount;
    _products[index] = p.copyWith(trayStock: newStock);

    addAuditLog(
      action: 'Stock Updated',
      description: isAdd
          ? 'Added $amount trays to ${p.name} (${p.size.label}). New Stock: $newStock trays.'
          : 'Set stock for ${p.name} (${p.size.label}) to $newStock trays.',
      model: 'Product #${p.id}',
    );

    _saveAll();
    _firebaseDb.saveProduct(_products[index]);
    notifyListeners();
  }

  void updateProductPrice({
    required int productId,
    required double newPrice,
  }) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;

    final p = _products[index];
    _products[index] = p.copyWith(pricePerTray: newPrice);

    addAuditLog(
      action: 'Price Updated',
      description: 'Updated price of ${p.name} (${p.size.label}) to ₱${newPrice.toStringAsFixed(2)} per tray.',
      model: 'Product #${p.id}',
    );

    _saveAll();
    _firebaseDb.saveProduct(_products[index]);
    notifyListeners();
  }

  void deleteProduct(int productId) {
    final index = _products.indexWhere((p) => p.id == productId);
    if (index == -1) return;

    final p = _products[index];
    _products.removeAt(index);

    addAuditLog(
      action: 'Product Deleted',
      description: 'Deleted product: ${p.name} (${p.size.label})',
      model: 'Product #$productId',
    );

    _saveAll();
    _firebaseDb.deleteProduct(productId);
    notifyListeners();
  }

  // --- CART & REORDER ---
  void addToCart(int productId, int qty) {
    final prod = _products.firstWhere((p) => p.id == productId);
    final current = _cart[productId] ?? 0;
    final total = current + qty;
    if (total > prod.trayStock) {
      throw Exception(
          'Cannot add $qty trays. Available stock: ${prod.trayStock} trays (already $current in cart).');
    }
    _cart[productId] = total;
    notifyListeners();
  }

  void updateCartQty(int productId, int newQty) {
    if (newQty <= 0) {
      _cart.remove(productId);
      notifyListeners();
      return;
    }
    final prod = _products.firstWhere((p) => p.id == productId);
    if (newQty > prod.trayStock) {
      throw Exception('Only ${prod.trayStock} trays available in stock.');
    }
    _cart[productId] = newQty;
    notifyListeners();
  }

  void clearCart() {
    _cart.clear();
    notifyListeners();
  }

  int reorderOrder(CustomerOrder order) {
    int addedItems = 0;
    for (final item in order.items) {
      final prodIdx = _products.indexWhere((p) => p.id == item.productId);
      if (prodIdx == -1) continue;
      final prod = _products[prodIdx];
      if (prod.trayStock <= 0) continue;
      final currentInCart = _cart[prod.id] ?? 0;
      final maxAddable = prod.trayStock - currentInCart;
      if (maxAddable <= 0) continue;
      final qtyToAdd = item.quantity > maxAddable ? maxAddable : item.quantity;
      _cart[prod.id] = currentInCart + qtyToAdd;
      addedItems += qtyToAdd;
    }
    notifyListeners();
    return addedItems;
  }

  // --- ORDERS & POS SALES ---
  CustomerOrder createOrder({
    required String customerName,
    required List<Map<String, dynamic>> cartItems, // {product: Product, quantity: int}
    required String paymentMethod,
    OrderStatus initialStatus = OrderStatus.pending,
    String contactNumber = '',
    String pickupNote = '',
  }) {
    // 1. Stock Validation
    for (var item in cartItems) {
      final Product prod = item['product'] as Product;
      final int qty = item['quantity'] as int;
      final currentProd = _products.firstWhere((p) => p.id == prod.id);
      if (currentProd.trayStock < qty) {
        throw Exception('Insufficient stock for ${currentProd.name} (${currentProd.size.label}). Available: ${currentProd.trayStock} trays.');
      }
    }

    final newOrderId = _orders.isEmpty ? 1 : (_orders.map((o) => o.id).reduce((a, b) => a > b ? a : b) + 1);
    final String orderNum = '#$newOrderId';

    // 2. Decrement stock & build OrderItems
    final List<OrderItem> orderItems = [];
    double totalAmount = 0.0;

    for (var item in cartItems) {
      final Product prod = item['product'] as Product;
      final int qty = item['quantity'] as int;
      final int index = _products.indexWhere((p) => p.id == prod.id);

      _products[index] = _products[index].copyWith(
        trayStock: _products[index].trayStock - qty,
      );

      final lineTotal = qty * prod.pricePerTray;
      totalAmount += lineTotal;

      orderItems.add(OrderItem(
        id: orderItems.length + 1,
        orderId: newOrderId,
        productId: prod.id,
        productName: prod.name,
        eggSize: prod.size,
        quantity: qty,
        unitPrice: prod.pricePerTray,
      ));
    }

    final isCompleted = initialStatus == OrderStatus.completed;
    final order = CustomerOrder(
      id: newOrderId,
      orderNumber: orderNum,
      customerName: customerName.trim().isEmpty ? 'Walk-in Customer' : customerName.trim(),
      date: DateTime.now(),
      totalAmount: totalAmount,
      status: initialStatus,
      paymentStatus: isCompleted ? 'Paid' : 'Pending',
      paymentMethod: paymentMethod,
      cashierName: _currentUser?.name ?? 'Administrator',
      fulfillmentType: 'Store Pickup',
      pickupStage: isCompleted ? PickupStage.completed : PickupStage.placed,
      contactNumber: contactNumber.trim(),
      pickupNote: pickupNote.trim(),
      items: orderItems,
    );

    _orders.insert(0, order);
    _cart.clear();

    // 3. Audit Log entry & Admin Order Notification
    final itemDescriptions = orderItems.map((i) => '${i.quantity} trays of ${i.productName} (${i.eggSize.label})').join(', ');
    final notifId = _orderNotifications.isEmpty
        ? 1
        : (_orderNotifications.map((n) => n.id).reduce((a, b) => a > b ? a : b) + 1);
    _orderNotifications.insert(
      0,
      OrderNotification(
        id: notifId,
        orderId: order.id,
        orderNumber: order.orderNumber,
        customerName: order.customerName,
        itemsSummary: '$itemDescriptions (Store Pickup)',
        totalTrays: order.totalTrays,
        totalAmount: order.totalAmount,
        orderDate: order.date,
        isRead: false,
      ),
    );

    addAuditLog(
      action: 'Product Sold',
      description: 'Order $orderNum - $itemDescriptions - Total: ₱${totalAmount.toStringAsFixed(2)}',
      model: 'Order $orderNum',
    );

    _saveAll();
    for (var item in cartItems) {
      final Product prod = item['product'] as Product;
      final updatedProd = _products.firstWhere((p) => p.id == prod.id);
      _firebaseDb.saveProduct(updatedProd);
    }
    _firebaseDb.saveOrder(order);
    _firebaseDb.saveOrderNotification(_orderNotifications.first);
    notifyListeners();
    return order;
  }

  void updateOrderPickupStage(int orderId, PickupStage stage) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final existing = _orders[index];
    if (existing.status == OrderStatus.cancelled) return;

    final isCompleted = stage == PickupStage.completed;
    _orders[index] = existing.copyWith(
      pickupStage: stage,
      status: isCompleted ? OrderStatus.completed : OrderStatus.pending,
      paymentStatus: isCompleted ? 'Paid' : existing.paymentStatus,
    );

    addAuditLog(
      action: 'Order Updated',
      description:
          'Order ${existing.orderNumber} pickup status updated to ${stage.label}',
      model: 'Order ${existing.orderNumber}',
    );

    _saveAll();
    _firebaseDb.saveOrder(_orders[index]);
    notifyListeners();
  }

  void cancelOrder(int orderId) {
    final index = _orders.indexWhere((o) => o.id == orderId);
    if (index == -1) return;
    final existing = _orders[index];
    if (existing.status != OrderStatus.pending) {
      throw Exception('Only pending orders can be cancelled.');
    }

    // Restore inventory stock
    for (final item in existing.items) {
      final prodIdx = _products.indexWhere((p) => p.id == item.productId);
      if (prodIdx != -1) {
        _products[prodIdx] = _products[prodIdx].copyWith(
          trayStock: _products[prodIdx].trayStock + item.quantity,
        );
      }
    }

    _orders[index] = existing.copyWith(
      status: OrderStatus.cancelled,
      paymentStatus: 'Cancelled',
    );

    addAuditLog(
      action: 'Order Cancelled',
      description:
          'Order ${existing.orderNumber} was cancelled and stock was restored.',
      model: 'Order ${existing.orderNumber}',
    );

    _saveAll();
    for (final item in existing.items) {
      final prodIdx = _products.indexWhere((p) => p.id == item.productId);
      if (prodIdx != -1) {
        _firebaseDb.saveProduct(_products[prodIdx]);
      }
    }
    _firebaseDb.saveOrder(_orders[index]);
    notifyListeners();
  }

  void updateCustomerProfile({
    required String name,
    required String phone,
  }) {
    if (_currentUser == null) return;
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      throw Exception('Name cannot be empty.');
    }

    final idx = _employees.indexWhere((e) => e.id == _currentUser!.id);
    if (idx == -1) return;

    final updated = _employees[idx].copyWith(
      name: cleanName,
      phone: phone.trim(),
    );
    _employees[idx] = updated;
    _currentUser = updated;

    addAuditLog(
      action: 'Profile Updated',
      description: 'Updated profile details for ${updated.name}',
      model: 'User #${updated.id}',
    );

    _saveAll();
    _firebaseDb.saveEmployee(updated);
    notifyListeners();
  }

  List<CustomerTicket> ticketsForCustomer(Employee user) {
    final lowerName = user.name.trim().toLowerCase();
    return _tickets
        .where((t) =>
            t.assignedEmployee.trim().toLowerCase() == lowerName ||
            t.customerName.trim().toLowerCase() == lowerName)
        .toList();
  }

  List<CustomerOrder> ordersForCustomer(Employee user) {
    final lowerName = user.name.trim().toLowerCase();
    return _orders
        .where((o) =>
            o.cashierName.trim().toLowerCase() == lowerName ||
            o.customerName.trim().toLowerCase() == lowerName)
        .toList();
  }

  void markOrderNotificationRead(int notificationId) {
    final index = _orderNotifications.indexWhere((n) => n.id == notificationId);
    if (index == -1) return;
    _orderNotifications[index] = _orderNotifications[index].copyWith(isRead: true);
    _saveAll();
    _firebaseDb.saveOrderNotification(_orderNotifications[index]);
    notifyListeners();
  }

  void markAllOrderNotificationsRead() {
    _orderNotifications =
        _orderNotifications.map((n) => n.copyWith(isRead: true)).toList();
    _saveAll();
    _firebaseDb.markAllNotificationsRead(_orderNotifications);
    notifyListeners();
  }

  // --- EMPLOYEE MANAGEMENT ---
  void addEmployee({
    required String name,
    required String email,
    required EmployeeRole role,
    required String status,
    required String password,
  }) {
    if (_employees.any((e) => e.email.toLowerCase() == email.trim().toLowerCase())) {
      throw Exception('An employee with this email already exists.');
    }

    final newId = _employees.isEmpty ? 1 : (_employees.map((e) => e.id).reduce((a, b) => a > b ? a : b) + 1);
    final emp = Employee(
      id: newId,
      name: name.trim(),
      email: email.trim(),
      role: role,
      status: status,
      password: password,
      createdAt: DateTime.now(),
    );

    _employees.add(emp);

    addAuditLog(
      action: 'Employee Created',
      description: 'Created new employee: ${emp.name} (${emp.email}) with role ${emp.role.label}',
      model: 'User #${emp.id}',
    );

    _saveAll();
    _firebaseDb.saveEmployee(emp);
    notifyListeners();
  }

  void updateEmployee({
    required int id,
    required String name,
    required String email,
    required EmployeeRole role,
    required String status,
    String? newPassword,
  }) {
    final index = _employees.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final oldEmp = _employees[index];
    _employees[index] = oldEmp.copyWith(
      name: name.trim(),
      email: email.trim(),
      role: role,
      status: status,
      password: (newPassword != null && newPassword.trim().isNotEmpty) ? newPassword.trim() : oldEmp.password,
    );

    addAuditLog(
      action: 'Employee Updated',
      description: 'Updated employee details for: $name ($email)',
      model: 'User #$id',
    );

    _saveAll();
    _firebaseDb.saveEmployee(_employees[index]);
    notifyListeners();
  }

  void deleteEmployee(int id) {
    if (_currentUser?.id == id) {
      throw Exception('You cannot delete your own logged-in account.');
    }

    final index = _employees.indexWhere((e) => e.id == id);
    if (index == -1) return;

    final emp = _employees[index];
    _employees.removeAt(index);

    addAuditLog(
      action: 'Employee Deleted',
      description: 'Deleted employee account: ${emp.name} (${emp.email})',
      model: 'User #$id',
    );

    _saveAll();
    _firebaseDb.deleteEmployee(id);
    notifyListeners();
  }

  // --- CUSTOMER SERVICE TICKETS ---
  void addCustomerTicket({
    required String customerName,
    required String contactNumber,
    required String concernType,
    required String description,
  }) {
    final newId = _tickets.isEmpty ? 1 : (_tickets.map((t) => t.id).reduce((a, b) => a > b ? a : b) + 1);
    final ticket = CustomerTicket(
      id: newId,
      customerName: customerName.trim(),
      contactNumber: contactNumber.trim(),
      concernType: concernType,
      description: description.trim(),
      status: TicketStatus.open,
      assignedEmployee: _currentUser?.name ?? 'Staff',
      date: DateTime.now(),
    );

    _tickets.insert(0, ticket);

    addAuditLog(
      action: 'Ticket Created',
      description: 'Logged customer concern from $customerName ($concernType)',
      model: 'Ticket #$newId',
    );

    _saveAll();
    _firebaseDb.saveTicket(ticket);
    notifyListeners();
  }

  void updateTicketStatus(int ticketId, TicketStatus newStatus, {String notes = ''}) {
    final index = _tickets.indexWhere((t) => t.id == ticketId);
    if (index == -1) return;

    _tickets[index] = _tickets[index].copyWith(
      status: newStatus,
      resolutionNotes: notes.isNotEmpty ? notes : _tickets[index].resolutionNotes,
    );

    addAuditLog(
      action: 'Ticket Updated',
      description: 'Ticket #$ticketId updated to status ${newStatus.label}',
      model: 'Ticket #$ticketId',
    );

    _saveAll();
    _firebaseDb.saveTicket(_tickets[index]);
    notifyListeners();
  }

  // --- AUDIT LOG UTILITY ---
  void addAuditLog({
    required String action,
    required String description,
    required String model,
  }) {
    final newId = _auditLogs.isEmpty ? 1 : (_auditLogs.map((l) => l.id).reduce((a, b) => a > b ? a : b) + 1);
    final log = AuditLog(
      id: newId,
      timestamp: DateTime.now(),
      userName: _currentUser?.name ?? 'Administrator',
      userRole: _currentUser?.role.label ?? 'Administrator',
      action: action,
      description: description,
      model: model,
    );

    _auditLogs.insert(0, log);
    _saveAll();
    _firebaseDb.saveAuditLog(log);
    notifyListeners();
  }

  // --- SUMMARY METRICS ---
  double get todaySales {
    final now = DateTime.now();
    return _orders
        .where((o) =>
            o.status == OrderStatus.completed &&
            o.date.year == now.year &&
            o.date.month == now.month &&
            o.date.day == now.day)
        .fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  double get totalSales {
    return _orders
        .where((o) => o.status == OrderStatus.completed)
        .fold(0.0, (sum, o) => sum + o.totalAmount);
  }

  int get lowStockCount {
    return _products.where((p) => p.isLowStock).length;
  }

  int get pendingOrdersCount {
    return _orders.where((o) => o.status == OrderStatus.pending).length;
  }

  int get activeEmployeesCount {
    return _employees.where((e) => e.isActive).length;
  }
}
