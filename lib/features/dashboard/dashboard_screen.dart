import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order_notification.dart';
import '../../services/system_providers.dart';
import '../../shared/widgets/metric_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final Function(int) onNavigate;

  const DashboardScreen({super.key, required this.onNavigate});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  DateTime _startDate = DateTime(2025, 11, 9);
  DateTime _endDate = DateTime(2025, 12, 9);

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(systemRepositoryProvider);
    final user = ref.watch(currentUserProvider);
    final notifications = ref.watch(orderNotificationsProvider);
    final unreadCount = ref.watch(unreadOrderNotificationsCountProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Greetings
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Dashboard',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Welcome back, ${user?.name ?? 'Admin'}! Here\'s what\'s happening with your farm today.',
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Primary KPI Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 800;
              return isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: MetricCard(
                            title: "Today's Sales",
                            value: Formatters.currency(repo.todaySales),
                            icon: Icons.payments_outlined,
                            iconColor: AppColors.success,
                            iconBgColor: AppColors.successLight,
                            onTap: () => widget.onNavigate(3), // Billings
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: MetricCard(
                            title: 'Total Sales',
                            value: Formatters.currency(repo.totalSales),
                            subtitle: '↑ +10%',
                            icon: Icons.storefront_outlined,
                            iconColor: AppColors.primary,
                            iconBgColor: AppColors.primaryLight,
                            onTap: () => widget.onNavigate(3), // Billings
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: MetricCard(
                            title: 'Low Stock (Trays)',
                            value: '${repo.lowStockCount}',
                            subtitle: repo.lowStockCount > 0 ? 'Requires attention' : 'Sufficient stock',
                            icon: Icons.inventory_2_outlined,
                            iconColor: AppColors.danger,
                            iconBgColor: AppColors.dangerLight,
                            onTap: () => widget.onNavigate(1), // Inventory
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        MetricCard(
                          title: "Today's Sales",
                          value: Formatters.currency(repo.todaySales),
                          icon: Icons.payments_outlined,
                          iconColor: AppColors.success,
                          iconBgColor: AppColors.successLight,
                          onTap: () => widget.onNavigate(3),
                        ),
                        const SizedBox(height: 12),
                        MetricCard(
                          title: 'Total Sales',
                          value: Formatters.currency(repo.totalSales),
                          subtitle: '↑ +10%',
                          icon: Icons.storefront_outlined,
                          iconColor: AppColors.primary,
                          iconBgColor: AppColors.primaryLight,
                          onTap: () => widget.onNavigate(3),
                        ),
                        const SizedBox(height: 12),
                        MetricCard(
                          title: 'Low Stock (Trays)',
                          value: '${repo.lowStockCount}',
                          subtitle: repo.lowStockCount > 0 ? 'Requires attention' : 'Sufficient stock',
                          icon: Icons.inventory_2_outlined,
                          iconColor: AppColors.danger,
                          iconBgColor: AppColors.dangerLight,
                          onTap: () => widget.onNavigate(1),
                        ),
                      ],
                    );
            },
          ),
          const SizedBox(height: 24),

          // Live Customer Order Notifications Section
          _buildOrderNotificationsCard(notifications, unreadCount),
          const SizedBox(height: 24),

          // Charts Section
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 1000;
              return isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: _buildDailySalesChartCard()),
                        const SizedBox(width: 20),
                        Expanded(flex: 5, child: _buildTopSellingProductsCard()),
                      ],
                    )
                  : Column(
                      children: [
                        _buildDailySalesChartCard(),
                        const SizedBox(height: 20),
                        _buildTopSellingProductsCard(),
                      ],
                    );
            },
          ),
          const SizedBox(height: 24),

          // Bottom Quick Stats
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 600;
              return isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: _buildQuickInfoCard(
                            icon: Icons.schedule_rounded,
                            iconColor: AppColors.warning,
                            title: 'PENDING ORDERS',
                            subtitle: '${repo.pendingOrdersCount} awaiting processing',
                            onTap: () => widget.onNavigate(3),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildQuickInfoCard(
                            icon: Icons.people_alt_outlined,
                            iconColor: AppColors.info,
                            title: 'ACTIVE EMPLOYEES',
                            subtitle: '${repo.activeEmployeesCount} currently working',
                            onTap: () => widget.onNavigate(4),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _buildQuickInfoCard(
                          icon: Icons.schedule_rounded,
                          iconColor: AppColors.warning,
                          title: 'PENDING ORDERS',
                          subtitle: '${repo.pendingOrdersCount} awaiting processing',
                          onTap: () => widget.onNavigate(3),
                        ),
                        const SizedBox(height: 12),
                        _buildQuickInfoCard(
                          icon: Icons.people_alt_outlined,
                          iconColor: AppColors.info,
                          title: 'ACTIVE EMPLOYEES',
                          subtitle: '${repo.activeEmployeesCount} currently working',
                          onTap: () => widget.onNavigate(4),
                        ),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDailySalesChartCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'DAILY SALES & PERFORMANCE',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                    letterSpacing: 0.5,
                  ),
                ),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${Formatters.shortDate(_startDate)} - ${Formatters.shortDate(_endDate)}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Date filter applied successfully.')),
                        );
                      },
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 240,
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (value) => FlLine(
                      color: AppColors.cardBorder,
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 42,
                        getTitlesWidget: (val, meta) {
                          if (val % 2000 == 0) {
                            return Text(
                              '₱${val.toInt()}',
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 26,
                        getTitlesWidget: (val, meta) {
                          const labels = ['11/15', '11/20', '11/25', '11/30', '12/05', '12/09'];
                          final idx = val.toInt();
                          if (idx >= 0 && idx < labels.length) {
                            return Text(
                              labels[idx],
                              style: const TextStyle(fontSize: 10, color: AppColors.textMuted),
                            );
                          }
                          return const SizedBox();
                        },
                      ),
                    ),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: 5,
                  minY: 0,
                  maxY: 6000,
                  lineBarsData: [
                    LineChartBarData(
                      spots: const [
                        FlSpot(0, 800),
                        FlSpot(1, 4500),
                        FlSpot(2, 1200),
                        FlSpot(3, 5600),
                        FlSpot(4, 2100),
                        FlSpot(5, 3800),
                      ],
                      isCurved: true,
                      color: AppColors.primary,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: const FlDotData(show: true),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppColors.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSellingProductsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'TOP SELLING PRODUCTS',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 20),
            _buildProductSalesBar('JUMBO', 0.85, '420 trays', AppColors.primary),
            const SizedBox(height: 16),
            _buildProductSalesBar('XL', 0.72, '350 trays', AppColors.accentGold),
            const SizedBox(height: 16),
            _buildProductSalesBar('LARGE', 0.65, '310 trays', AppColors.accentAmber),
            const SizedBox(height: 16),
            _buildProductSalesBar('MEDIUM', 0.50, '240 trays', const Color(0xFFFDBA74)),
            const SizedBox(height: 16),
            _buildProductSalesBar('SMALL', 0.35, '160 trays', const Color(0xFFFED7AA)),
          ],
        ),
      ),
    );
  }

  Widget _buildProductSalesBar(String label, double percentage, String trays, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            Text(
              trays,
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: percentage,
            minHeight: 10,
            backgroundColor: AppColors.background,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickInfoCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOrderNotificationsCard(
    List<OrderNotification> notifications,
    int unreadCount,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.notifications_active_outlined,
                        color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    const Text(
                      'CUSTOMER ORDER NOTIFICATIONS',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (unreadCount > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '$unreadCount new',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (unreadCount > 0)
                      TextButton.icon(
                        onPressed: () {
                          ref
                              .read(systemRepositoryProvider)
                              .markAllOrderNotificationsRead();
                        },
                        icon: const Icon(Icons.done_all, size: 16),
                        label: const Text('Mark all read',
                            style: TextStyle(fontSize: 12)),
                      ),
                    OutlinedButton.icon(
                      onPressed: () => widget.onNavigate(3),
                      icon: const Icon(Icons.receipt_long_outlined, size: 15),
                      label: const Text('View Billings',
                          style: TextStyle(fontSize: 12)),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            if (notifications.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No new customer order notifications yet. Orders placed by customers will appear here automatically.',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: notifications.length > 5 ? 5 : notifications.length,
                separatorBuilder: (_, __) => const Divider(height: 16),
                itemBuilder: (context, index) {
                  final n = notifications[index];
                  return InkWell(
                    onTap: () {
                      if (!n.isRead) {
                        ref
                            .read(systemRepositoryProvider)
                            .markOrderNotificationRead(n.id);
                      }
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: n.isRead
                            ? Colors.transparent
                            : AppColors.primaryLight.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor: n.isRead
                                ? AppColors.background
                                : AppColors.primary,
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              size: 16,
                              color: n.isRead
                                  ? AppColors.textSecondary
                                  : Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${n.customerName} • Order ${n.orderNumber}',
                                        style: TextStyle(
                                          fontWeight: n.isRead
                                              ? FontWeight.w600
                                              : FontWeight.bold,
                                          fontSize: 13,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      Formatters.currency(n.totalAmount),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  n.itemsSummary,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${Formatters.dateTime(n.orderDate)} • ${n.totalTrays} trays',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
