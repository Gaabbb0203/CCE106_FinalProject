import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../services/system_providers.dart';
import 'pdf_billing_generator.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  DateTime _startDate = DateTime(2025, 11, 1);
  DateTime _endDate = DateTime(2025, 12, 31);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.primary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _startDate = picked.start;
        _endDate = picked.end;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Tab Bar
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.primary,
            labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
            tabs: const [
              Tab(icon: Icon(Icons.attach_money, size: 18), text: 'Sales'),
              Tab(icon: Icon(Icons.inventory_2_outlined, size: 18), text: 'Inventory'),
              Tab(icon: Icon(Icons.receipt_long, size: 18), text: 'Billing'),
              Tab(icon: Icon(Icons.shopping_bag_outlined, size: 18), text: 'Orders'),
            ],
          ),
        ),
        // Tab Body
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _SalesReportTab(
                startDate: _startDate,
                endDate: _endDate,
                onPickDateRange: _pickDateRange,
              ),
              const _InventoryReportTab(),
              _BillingReportTab(
                startDate: _startDate,
                endDate: _endDate,
                onPickDateRange: _pickDateRange,
              ),
              _OrdersReportTab(
                startDate: _startDate,
                endDate: _endDate,
                onPickDateRange: _pickDateRange,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ─── SALES REPORT TAB ───────────────────────────────────────────────────────

class _SalesReportTab extends ConsumerWidget {
  final DateTime startDate;
  final DateTime endDate;
  final VoidCallback onPickDateRange;

  const _SalesReportTab({
    required this.startDate,
    required this.endDate,
    required this.onPickDateRange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.watch(systemRepositoryProvider);
    final orders = ref.watch(ordersProvider);

    final completedOrders = orders.where((o) => o.status == OrderStatus.completed).toList();
    final filteredOrders = completedOrders.where((o) =>
        !o.date.isBefore(startDate) &&
        !o.date.isAfter(endDate.add(const Duration(days: 1)))).toList();

    final totalRevenue = filteredOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final avgOrderValue = filteredOrders.isEmpty ? 0.0 : totalRevenue / filteredOrders.length;

    // Group by day for the chart
    final Map<String, double> dailySales = {};
    for (var o in filteredOrders) {
      final key = Formatters.shortDate(o.date);
      dailySales[key] = (dailySales[key] ?? 0) + o.totalAmount;
    }
    final sortedDays = dailySales.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    // Top selling products by revenue
    final Map<String, double> productRevenue = {};
    final Map<String, int> productQty = {};
    for (var o in filteredOrders) {
      for (var item in o.items) {
        final key = '${item.productName} (${item.eggSize.label})';
        productRevenue[key] = (productRevenue[key] ?? 0) + item.subtotal;
        productQty[key] = (productQty[key] ?? 0) + item.quantity;
      }
    }
    final topProducts = productRevenue.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxRevenue = topProducts.isEmpty ? 1.0 : topProducts.first.value;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header & Date Filter
          _buildReportHeader(
            context,
            title: 'Sales Report',
            subtitle: 'Revenue analysis and sales performance',
            startDate: startDate,
            endDate: endDate,
            onPickDateRange: onPickDateRange,
          ),
          const SizedBox(height: 20),

          // Summary Cards
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final cards = [
              _SummaryCard(title: 'TOTAL REVENUE', value: Formatters.currency(totalRevenue), icon: Icons.attach_money, color: AppColors.success),
              _SummaryCard(title: 'COMPLETED ORDERS', value: '${filteredOrders.length}', icon: Icons.check_circle_outline, color: AppColors.info),
              _SummaryCard(title: 'AVG ORDER VALUE', value: Formatters.currency(avgOrderValue), icon: Icons.trending_up, color: AppColors.primary),
              _SummaryCard(title: 'TODAY\'S SALES', value: Formatters.currency(repo.todaySales), icon: Icons.today, color: AppColors.warning),
            ];
            return isWide
                ? Row(children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 12), child: c))).toList())
                : Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList());
          }),
          const SizedBox(height: 24),

          // Sales Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('DAILY SALES TREND', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 240,
                    child: sortedDays.isEmpty
                        ? const Center(child: Text('No sales data for this period', style: TextStyle(color: AppColors.textMuted)))
                        : LineChart(
                            LineChartData(
                              gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 1)),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 50, getTitlesWidget: (val, meta) => Text('₱${val.toInt()}', style: const TextStyle(fontSize: 9, color: AppColors.textMuted)))),
                                bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28, interval: sortedDays.length > 10 ? (sortedDays.length / 6).ceilToDouble() : 1, getTitlesWidget: (val, meta) {
                                  final idx = val.toInt();
                                  if (idx >= 0 && idx < sortedDays.length) {
                                    return Padding(padding: const EdgeInsets.only(top: 4), child: Text(sortedDays[idx].key, style: const TextStyle(fontSize: 8, color: AppColors.textMuted)));
                                  }
                                  return const SizedBox();
                                })),
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                              ),
                              borderData: FlBorderData(show: false),
                              lineBarsData: [
                                LineChartBarData(
                                  spots: sortedDays.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value.value)).toList(),
                                  isCurved: true,
                                  color: AppColors.primary,
                                  barWidth: 3,
                                  isStrokeCapRound: true,
                                  dotData: FlDotData(show: sortedDays.length <= 15),
                                  belowBarData: BarAreaData(show: true, color: AppColors.primary.withValues(alpha: 0.12)),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Top Products
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOP SELLING PRODUCTS BY REVENUE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                  const SizedBox(height: 16),
                  if (topProducts.isEmpty)
                    const Center(child: Text('No product data for this period', style: TextStyle(color: AppColors.textMuted))),
                  ...topProducts.take(8).map((entry) {
                    final qty = productQty[entry.key] ?? 0;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(entry.key, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                              Text('${Formatters.currency(entry.value)}  •  $qty trays', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: entry.value / maxRevenue,
                              minHeight: 8,
                              backgroundColor: AppColors.background,
                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── INVENTORY REPORT TAB ───────────────────────────────────────────────────

class _InventoryReportTab extends ConsumerWidget {
  const _InventoryReportTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final products = ref.watch(productsProvider);
    final totalTrays = products.fold(0, (sum, p) => sum + p.trayStock);
    final totalValue = products.fold(0.0, (sum, p) => sum + (p.pricePerTray * p.trayStock));
    final lowStockItems = products.where((p) => p.isLowStock).toList();
    final highStockItems = products.where((p) => p.isHighStock).toList();

    // Group by egg size
    final Map<String, int> sizeDistribution = {};
    for (var p in products) {
      sizeDistribution[p.size.label] = (sizeDistribution[p.size.label] ?? 0) + p.trayStock;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Inventory Report', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          const Text('Current stock levels and inventory value analysis', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
          const SizedBox(height: 20),

          // Summary cards
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final cards = [
              _SummaryCard(title: 'TOTAL PRODUCTS', value: '${products.length}', icon: Icons.egg_alt, color: AppColors.primary),
              _SummaryCard(title: 'TOTAL TRAYS IN STOCK', value: '$totalTrays', icon: Icons.inventory_2, color: AppColors.info),
              _SummaryCard(title: 'INVENTORY VALUE', value: Formatters.currency(totalValue), icon: Icons.account_balance_wallet, color: AppColors.success),
              _SummaryCard(title: 'LOW STOCK ALERTS', value: '${lowStockItems.length}', icon: Icons.warning_amber, color: AppColors.danger),
            ];
            return isWide
                ? Row(children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 12), child: c))).toList())
                : Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList());
          }),
          const SizedBox(height: 24),

          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final stockChart = Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('STOCK BY EGG SIZE', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 220,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          gridData: FlGridData(show: true, drawVerticalLine: false, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.cardBorder, strokeWidth: 1)),
                          titlesData: FlTitlesData(
                            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36, getTitlesWidget: (val, meta) => Text('${val.toInt()}', style: const TextStyle(fontSize: 10, color: AppColors.textMuted)))),
                            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (val, meta) {
                              final keys = sizeDistribution.keys.toList();
                              final idx = val.toInt();
                              if (idx >= 0 && idx < keys.length) {
                                return Text(keys[idx], style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary));
                              }
                              return const SizedBox();
                            })),
                            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          ),
                          borderData: FlBorderData(show: false),
                          barGroups: sizeDistribution.entries.toList().asMap().entries.map((e) {
                            return BarChartGroupData(x: e.key, barRods: [
                              BarChartRodData(toY: e.value.value.toDouble(), color: AppColors.primary, width: 24, borderRadius: const BorderRadius.vertical(top: Radius.circular(6))),
                            ]);
                          }).toList(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );

            final lowStockCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber, color: AppColors.danger, size: 18),
                        const SizedBox(width: 8),
                        const Text('LOW STOCK ITEMS', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(color: AppColors.dangerLight, borderRadius: BorderRadius.circular(10)),
                          child: Text('${lowStockItems.length} items', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.danger)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (lowStockItems.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('All products have sufficient stock', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600))),
                      )
                    else
                      ...lowStockItems.map((p) => Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              children: [
                                const Icon(Icons.egg_rounded, color: AppColors.danger, size: 16),
                                const SizedBox(width: 10),
                                Expanded(child: Text('${p.name} (${p.size.label})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13))),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(color: AppColors.dangerLight, borderRadius: BorderRadius.circular(10)),
                                  child: Text('${p.trayStock} trays', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.danger)),
                                ),
                              ],
                            ),
                          )),
                  ],
                ),
              ),
            );

            return isWide
                ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 6, child: stockChart),
                    const SizedBox(width: 20),
                    Expanded(flex: 4, child: lowStockCard),
                  ])
                : Column(children: [stockChart, const SizedBox(height: 20), lowStockCard]);
          }),
          const SizedBox(height: 24),

          // Full Product Table
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('All Products Summary', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(AppColors.background),
                      columnSpacing: 24,
                      columns: const [
                        DataColumn(label: Text('PRODUCT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('SIZE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('PRICE/TRAY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STOCK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('VALUE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: products.map((p) {
                        return DataRow(cells: [
                          DataCell(Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: const Color(0xFFF3E8FF), borderRadius: BorderRadius.circular(4)),
                            child: Text(p.size.label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7E22CE))),
                          )),
                          DataCell(Text(Formatters.currency(p.pricePerTray))),
                          DataCell(Text('${p.trayStock} trays', style: TextStyle(fontWeight: FontWeight.bold, color: p.stockColor))),
                          DataCell(Text(Formatters.currency(p.pricePerTray * p.trayStock), style: const TextStyle(fontWeight: FontWeight.w600))),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: p.stockColor.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                            child: Text(p.stockStatusLabel, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: p.stockColor)),
                          )),
                        ]);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── BILLING REPORT TAB ─────────────────────────────────────────────────────

class _BillingReportTab extends ConsumerWidget {
  final DateTime startDate;
  final DateTime endDate;
  final VoidCallback onPickDateRange;

  const _BillingReportTab({
    required this.startDate,
    required this.endDate,
    required this.onPickDateRange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);
    final user = ref.watch(currentUserProvider);

    final filteredOrders = orders.where((o) =>
        !o.date.isBefore(startDate) &&
        !o.date.isAfter(endDate.add(const Duration(days: 1)))).toList();

    final completedOrders = filteredOrders.where((o) => o.status == OrderStatus.completed).toList();
    final totalSales = completedOrders.fold(0.0, (sum, o) => sum + o.totalAmount);
    final completedCount = completedOrders.length;
    final pendingCount = filteredOrders.where((o) => o.status == OrderStatus.pending).length;
    final cancelledCount = filteredOrders.where((o) => o.status == OrderStatus.cancelled).length;

    // Payment method breakdown (Cash & GCash only)
    final Map<String, double> paymentBreakdown = {};
    for (var o in completedOrders) {
      final method = o.paymentMethod.toLowerCase() == 'bank transfer'
          ? 'GCash'
          : o.paymentMethod;
      paymentBreakdown[method] = (paymentBreakdown[method] ?? 0) + o.totalAmount;
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReportHeader(
            context,
            title: 'Billing & Payment Report',
            subtitle: 'Payment analysis and transaction breakdown',
            startDate: startDate,
            endDate: endDate,
            onPickDateRange: onPickDateRange,
            exportAction: () {
              PdfBillingGenerator.printBillingReport(
                orders: filteredOrders,
                exportedBy: user?.name ?? 'Administrator',
                totalSales: totalSales,
                pendingAmount: 0.0,
                totalOrders: filteredOrders.length,
                completedCount: completedCount,
                pendingCount: pendingCount,
                cancelledCount: cancelledCount,
              );
            },
          ),
          const SizedBox(height: 20),

          // Summary cards
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 700;
            final cards = [
              _SummaryCard(title: 'TOTAL COLLECTED', value: Formatters.currency(totalSales), icon: Icons.account_balance_wallet, color: AppColors.success),
              _SummaryCard(title: 'COMPLETED PAYMENTS', value: '$completedCount', icon: Icons.check_circle, color: AppColors.info),
              _SummaryCard(title: 'PENDING PAYMENTS', value: '$pendingCount', icon: Icons.schedule, color: AppColors.warning),
            ];
            return isWide
                ? Row(children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 12), child: c))).toList())
                : Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList());
          }),
          const SizedBox(height: 24),

          // Payment method breakdown
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('PAYMENT METHOD BREAKDOWN', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                  const SizedBox(height: 16),
                  if (paymentBreakdown.isEmpty)
                    const Center(child: Text('No payment data for this period', style: TextStyle(color: AppColors.textMuted)))
                  else
                    ...paymentBreakdown.entries.map((entry) {
                      final pct = totalSales > 0 ? entry.value / totalSales : 0.0;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(children: [
                                  Icon(_paymentIcon(entry.key), size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ]),
                                Text('${Formatters.currency(entry.value)}  (${(pct * 100).toStringAsFixed(1)}%)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct,
                                minHeight: 8,
                                backgroundColor: AppColors.background,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _paymentIcon(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return Icons.money;
      case 'gcash':
        return Icons.phone_android;
      default:
        return Icons.payment;
    }
  }
}

// ─── ORDERS REPORT TAB ──────────────────────────────────────────────────────

class _OrdersReportTab extends ConsumerWidget {
  final DateTime startDate;
  final DateTime endDate;
  final VoidCallback onPickDateRange;

  const _OrdersReportTab({
    required this.startDate,
    required this.endDate,
    required this.onPickDateRange,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(ordersProvider);

    final filteredOrders = orders.where((o) =>
        !o.date.isBefore(startDate) &&
        !o.date.isAfter(endDate.add(const Duration(days: 1)))).toList();

    final completedCount = filteredOrders.where((o) => o.status == OrderStatus.completed).length;
    final pendingCount = filteredOrders.where((o) => o.status == OrderStatus.pending).length;
    final cancelledCount = filteredOrders.where((o) => o.status == OrderStatus.cancelled).length;

    // Orders per customer (sorted descending)
    final Map<String, int> customerOrders = {};
    for (var o in filteredOrders) {
      final name = Formatters.titleCase(o.customerName);
      customerOrders[name] = (customerOrders[name] ?? 0) + 1;
    }
    final sortedCustomerOrders = customerOrders.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildReportHeader(
            context,
            title: 'Orders Report',
            subtitle: 'Order volume and distribution analysis',
            startDate: startDate,
            endDate: endDate,
            onPickDateRange: onPickDateRange,
          ),
          const SizedBox(height: 20),

          // Summary cards
          LayoutBuilder(builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 800;
            final cards = [
              _SummaryCard(title: 'TOTAL ORDERS', value: '${filteredOrders.length}', icon: Icons.receipt_long, color: AppColors.info),
              _SummaryCard(title: 'COMPLETED', value: '$completedCount', icon: Icons.check_circle_outline, color: AppColors.success),
              _SummaryCard(title: 'PENDING', value: '$pendingCount', icon: Icons.schedule, color: AppColors.warning),
              _SummaryCard(title: 'CANCELLED', value: '$cancelledCount', icon: Icons.cancel_outlined, color: AppColors.danger),
            ];
            return isWide
                ? Row(children: cards.map((c) => Expanded(child: Padding(padding: const EdgeInsets.only(right: 12), child: c))).toList())
                : Column(children: cards.map((c) => Padding(padding: const EdgeInsets.only(bottom: 10), child: c)).toList());
          }),
          const SizedBox(height: 24),

          // Orders by Customer
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('ORDERS BY CUSTOMER', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary, letterSpacing: 0.5)),
                  const SizedBox(height: 16),
                  if (sortedCustomerOrders.isEmpty)
                    const Center(child: Text('No orders in this period', style: TextStyle(color: AppColors.textMuted)))
                  else
                    ...sortedCustomerOrders.take(10).map((entry) {
                      final maxOrders = sortedCustomerOrders.first.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text('${entry.value} ${entry.value == 1 ? 'order' : 'orders'}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: entry.value / maxOrders,
                                minHeight: 8,
                                backgroundColor: AppColors.background,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.info),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Recent Orders Table
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Recent Orders (${filteredOrders.length})', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(AppColors.background),
                      columnSpacing: 20,
                      columns: const [
                        DataColumn(label: Text('ORDER #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('CUSTOMER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ITEMS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('TOTAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: filteredOrders.take(30).map((o) {
                        final statusColor = o.status == OrderStatus.completed
                            ? AppColors.success
                            : (o.status == OrderStatus.pending ? AppColors.warning : AppColors.danger);
                        final statusBg = o.status == OrderStatus.completed
                            ? AppColors.successLight
                            : (o.status == OrderStatus.pending ? AppColors.warningLight : AppColors.dangerLight);
                        return DataRow(cells: [
                          DataCell(Text(o.orderNumber, style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Text(Formatters.titleCase(o.customerName))),
                          DataCell(Text('${o.totalTrays} trays')),
                          DataCell(Text(Formatters.currency(o.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold))),
                          DataCell(Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(o.status.label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: statusColor)),
                          )),
                          DataCell(Text(Formatters.date(o.date), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                        ]);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SHARED WIDGETS ─────────────────────────────────────────────────────────

Widget _buildReportHeader(
  BuildContext context, {
  required String title,
  required String subtitle,
  required DateTime startDate,
  required DateTime endDate,
  required VoidCallback onPickDateRange,
  VoidCallback? exportAction,
}) {
  final titleBlock = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      const SizedBox(height: 4),
      Text(subtitle, style: const TextStyle(fontSize: 14, color: AppColors.textSecondary)),
    ],
  );

  final actionsBlock = Wrap(
    spacing: 10,
    runSpacing: 8,
    children: [
      OutlinedButton.icon(
        onPressed: onPickDateRange,
        icon: const Icon(Icons.date_range, size: 16),
        label: Text(
          '${Formatters.shortDate(startDate)} – ${Formatters.shortDate(endDate)}',
          style: const TextStyle(fontSize: 12),
        ),
      ),
      if (exportAction != null)
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: exportAction,
          icon: const Icon(Icons.picture_as_pdf, size: 16),
          label: const Text('Export PDF'),
        ),
    ],
  );

  return LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth >= 700) {
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: titleBlock),
            const SizedBox(width: 16),
            actionsBlock,
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: 12),
          actionsBlock,
        ],
      );
    },
  );
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary, letterSpacing: 0.3)),
                  const SizedBox(height: 6),
                  Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 22),
            ),
          ],
        ),
      ),
    );
  }
}
