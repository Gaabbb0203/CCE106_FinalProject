import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/employee.dart';
import '../../services/system_providers.dart';
import '../dashboard/dashboard_screen.dart';
import '../inventory/inventory_screen.dart';
import '../pos_orders/orders_sales_screen.dart';
import '../pos_orders/customer_orders_screen.dart';
import '../pos_orders/customer_support_screen.dart';
import '../pos_orders/customer_profile_screen.dart';
import '../billing/billing_screen.dart';
import '../employees/employees_screen.dart';
import '../audit_logs/audit_logs_screen.dart';
import '../reports/reports_screen.dart';
import '../customer_service/customer_service_screen.dart';

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user?.role == EmployeeRole.customer) {
      _selectedIndex = 2;
    }
  }

  void _onSelect(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text('Are you sure you want to end your current session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(systemRepositoryProvider).logout();
            },
            child: const Text('Logout'),
          ),
        ],
      ),
    );
  }

  void _showNotificationsDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Consumer(
        builder: (context, ref, _) {
          final notifications = ref.watch(orderNotificationsProvider);
          final unreadCount = ref.watch(unreadOrderNotificationsCountProvider);

          return AlertDialog(
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.notifications_active_outlined,
                        color: AppColors.primary),
                    const SizedBox(width: 8),
                    const Text('Order Notifications',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    if (unreadCount > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unreadCount',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                if (unreadCount > 0)
                  TextButton(
                    onPressed: () {
                      ref
                          .read(systemRepositoryProvider)
                          .markAllOrderNotificationsRead();
                    },
                    child: const Text('Mark all read', style: TextStyle(fontSize: 12)),
                  ),
              ],
            ),
            content: SizedBox(
              width: 460,
              height: 360,
              child: notifications.isEmpty
                  ? const Center(
                      child: Text(
                        'No customer order notifications yet.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.separated(
                      itemCount: notifications.length,
                      separatorBuilder: (_, __) => const Divider(height: 14),
                      itemBuilder: (context, index) {
                        final n = notifications[index];
                        return ListTile(
                          tileColor: n.isRead
                              ? null
                              : AppColors.primaryLight.withValues(alpha: 0.45),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          leading: CircleAvatar(
                            backgroundColor: n.isRead
                                ? AppColors.background
                                : AppColors.primary,
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              size: 18,
                              color: n.isRead
                                  ? AppColors.textSecondary
                                  : Colors.white,
                            ),
                          ),
                          title: Text(
                            '${n.customerName} • Order ${n.orderNumber}',
                            style: TextStyle(
                              fontWeight:
                                  n.isRead ? FontWeight.w600 : FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(n.itemsSummary,
                                  style: const TextStyle(fontSize: 12)),
                              const SizedBox(height: 2),
                              Text(
                                '${Formatters.dateTime(n.orderDate)} • ${Formatters.currency(n.totalAmount)}',
                                style: const TextStyle(
                                    fontSize: 11, color: AppColors.textMuted),
                              ),
                            ],
                          ),
                          onTap: () {
                            ref
                                .read(systemRepositoryProvider)
                                .markOrderNotificationRead(n.id);
                          },
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  _onSelect(3); // Navigate to Billings
                },
                child: const Text('Go to Billings'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final unreadCount = ref.watch(unreadOrderNotificationsCountProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final isAdmin = user?.role == EmployeeRole.administrator;
    final isCustomer = user?.role == EmployeeRole.customer;
    final effectiveIndex =
        (isCustomer && ![2, 8, 9, 10].contains(_selectedIndex))
            ? 2
            : (!isCustomer && _selectedIndex == 2)
                ? 0
                : _selectedIndex;

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          _getTitleForIndex(effectiveIndex, user),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          if (isAdmin)
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  tooltip: 'Order Notifications',
                  onPressed: _showNotificationsDialog,
                  icon: const Icon(Icons.notifications_outlined),
                ),
                if (unreadCount > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                      child: Text(
                        unreadCount > 9 ? '9+' : '$unreadCount',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          _buildUserProfileBadge(user),
          const SizedBox(width: 16),
        ],
      ),
      drawer: isDesktop ? null : Drawer(child: _buildSidebarContent(user, effectiveIndex)),
      body: Row(
        children: [
          if (isDesktop)
            Container(
              width: 250,
              decoration: const BoxDecoration(
                color: Colors.white,
                border: Border(right: BorderSide(color: AppColors.cardBorder)),
              ),
              child: _buildSidebarContent(user, effectiveIndex),
            ),
          Expanded(
            child: _buildScreenForIndex(effectiveIndex, user),
          ),
        ],
      ),
    );
  }

  String _getTitleForIndex(int idx, Employee? user) {
    switch (idx) {
      case 0:
        return 'Dashboard';
      case 1:
        return 'Product Inventory';
      case 2:
        return user?.role == EmployeeRole.customer
            ? 'Browse Products & Order'
            : 'Orders & Sales';
      case 3:
        return 'Billings';
      case 4:
        return 'Employee Management';
      case 5:
        return 'Audit Log';
      case 6:
        return 'Reports';
      case 7:
        return 'Customer Service';
      case 8:
        return 'My Orders';
      case 9:
        return 'Help & Support';
      case 10:
        return 'My Profile';
      default:
        return 'Davao Golden Eggs';
    }
  }

  Widget _buildScreenForIndex(int idx, Employee? user) {
    switch (idx) {
      case 0:
        return DashboardScreen(onNavigate: _onSelect);
      case 1:
        return const InventoryScreen();
      case 2:
        return const OrdersSalesScreen();
      case 3:
        return const BillingScreen();
      case 4:
        return const EmployeesScreen();
      case 5:
        return const AuditLogsScreen();
      case 6:
        return const ReportsScreen();
      case 7:
        return const CustomerServiceScreen();
      case 8:
        return CustomerOrdersScreen(onNavigateToShop: () => _onSelect(2));
      case 9:
        return const CustomerSupportScreen();
      case 10:
        return const CustomerProfileScreen();
      default:
        return DashboardScreen(onNavigate: _onSelect);
    }
  }

  Widget _buildUserProfileBadge(Employee? user) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: AppColors.primary,
            child: Text(
              user?.name.isNotEmpty == true ? user!.name[0].toUpperCase() : 'A',
              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            Formatters.titleCase(user?.name ?? 'Administrator'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
          ),
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              user?.role.label ?? 'Admin',
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebarContent(Employee? user, int effectiveIndex) {
    final isAdmin = user?.role == EmployeeRole.administrator;
    final isCustomer = user?.role == EmployeeRole.customer;
    final isInventory = user?.role == EmployeeRole.inventoryClerk;
    final isAccounting = user?.role == EmployeeRole.accounting;
    final isCS = user?.role == EmployeeRole.customerService;

    return SafeArea(
      child: Column(
        children: [
          // Header Logo & Branding
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  padding: const EdgeInsets.all(3),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: Image.asset(
                      'assets/images/logo.png',
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) =>
                          const Icon(Icons.egg_alt_rounded, color: AppColors.primary, size: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Davao Golden',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    Text(
                      'Eggs System',
                      style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(),

          // Navigation Links
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                if (!isCustomer)
                  _buildNavItem(0, 'Dashboard', Icons.dashboard_outlined, Icons.dashboard, effectiveIndex),
                if (isAdmin || isInventory)
                  _buildNavItem(1, 'Inventory', Icons.inventory_2_outlined, Icons.inventory_2, effectiveIndex),
                if (isCustomer) ...[
                  _buildNavItem(
                    2,
                    'Browse & Order',
                    Icons.shopping_cart_outlined,
                    Icons.shopping_cart,
                    effectiveIndex,
                  ),
                  _buildNavItem(
                    8,
                    'My Orders',
                    Icons.receipt_long_outlined,
                    Icons.receipt_long,
                    effectiveIndex,
                  ),
                  _buildNavItem(
                    9,
                    'Help & Support',
                    Icons.support_agent_outlined,
                    Icons.support_agent,
                    effectiveIndex,
                  ),
                  _buildNavItem(
                    10,
                    'My Profile',
                    Icons.person_outline,
                    Icons.person,
                    effectiveIndex,
                  ),
                ],
                if (isAdmin || isAccounting)
                  _buildNavItem(3, 'Billings', Icons.receipt_long_outlined, Icons.receipt_long, effectiveIndex),

                if (isAdmin) ...[
                  const Padding(
                    padding: EdgeInsets.only(left: 14, top: 18, bottom: 6),
                    child: Text(
                      'ADMIN',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  _buildNavItem(4, 'Employees', Icons.badge_outlined, Icons.badge, effectiveIndex),
                  _buildNavItem(5, 'Audit Logs', Icons.list_alt_outlined, Icons.list_alt, effectiveIndex),
                ],

                if (isAdmin || isAccounting)
                  _buildNavItem(6, 'Reports', Icons.bar_chart_outlined, Icons.bar_chart, effectiveIndex),

                if (isAdmin)
                  _buildNavItem(7, 'Customer Service', Icons.support_agent_outlined, Icons.support_agent, effectiveIndex),
              ],
            ),
          ),

          // Logout Item at bottom
          const Divider(),
          Padding(
            padding: const EdgeInsets.all(12),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.danger, size: 20),
              title: const Text(
                'Logout',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.danger,
                ),
              ),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              onTap: _confirmLogout,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, String label, IconData unselectedIcon, IconData selectedIcon, int effectiveIndex) {
    final isSelected = effectiveIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        leading: Icon(
          isSelected ? selectedIcon : unselectedIcon,
          color: isSelected ? AppColors.primary : AppColors.textSecondary,
          size: 20,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
        selected: isSelected,
        selectedTileColor: AppColors.primaryLight.withValues(alpha: 0.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        onTap: () {
          _onSelect(index);
          // If drawer is open on mobile, close it
          if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
            _scaffoldKey.currentState?.closeDrawer();
          }
        },
      ),
    );
  }
}
