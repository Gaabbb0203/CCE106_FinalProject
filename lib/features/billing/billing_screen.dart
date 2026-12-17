import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/system_providers.dart';
import '../reports/pdf_billing_generator.dart';
import '../reports/pdf_receipt_generator.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  String _searchQuery = '';
  String _statusFilter = 'All Statuses';

  void _showOrderSummaryDialog(CustomerOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Order Summary ${order.orderNumber}'),
        content: SizedBox(
          width: 440,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Customer: ${order.customerName}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(Formatters.dateTime(order.date), style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 4),
              Text('Ordered By: ${order.cashierName}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              ...order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${item.quantity}x ${item.productName} (${item.eggSize.label})'),
                        Text(Formatters.currency(item.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  )),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total Amount:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  Text(
                    Formatters.currency(order.totalAmount),
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              PdfReceiptGenerator.printReceipt(order);
            },
            icon: const Icon(Icons.download, size: 16),
            label: const Text('Download Receipt PDF'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(systemRepositoryProvider);
    final user = ref.watch(currentUserProvider);
    final orders = ref.watch(ordersProvider);

    final filteredOrders = orders.where((o) {
      final matchesSearch = o.orderNumber.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          o.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          o.items.any((i) => i.productName.toLowerCase().contains(_searchQuery.toLowerCase()));
      final matchesStatus = _statusFilter == 'All Statuses' || o.status.label.toLowerCase() == _statusFilter.toLowerCase();
      return matchesSearch && matchesStatus;
    }).toList();

    final completedCount = orders.where((o) => o.status == OrderStatus.completed).length;
    final pendingCount = orders.where((o) => o.status == OrderStatus.pending).length;
    final cancelledCount = orders.where((o) => o.status == OrderStatus.cancelled).length;
    final totalCompletedSales = repo.totalSales;
    final pendingAmount = orders
        .where((o) => o.status == OrderStatus.pending)
        .fold(0.0, (sum, o) => sum + o.totalAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Billings',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Complete Overview of All Orders and Billing Information',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // 4 Summary Metrics (Figure 6)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 800;
              return isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildMetricMiniCard('TOTAL ORDERS', '${orders.length}', Icons.format_list_bulleted, AppColors.info)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildMetricMiniCard('COMPLETED', '$completedCount', Icons.check_circle_outline, AppColors.success)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildMetricMiniCard('PENDING', '$pendingCount', Icons.schedule, AppColors.warning)),
                        const SizedBox(width: 12),
                        Expanded(child: _buildMetricMiniCard('CANCELLED', '$cancelledCount', Icons.cancel_outlined, AppColors.danger)),
                      ],
                    )
                  : Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: _buildMetricMiniCard('TOTAL ORDERS', '${orders.length}', Icons.format_list_bulleted, AppColors.info)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildMetricMiniCard('COMPLETED', '$completedCount', Icons.check_circle_outline, AppColors.success)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(child: _buildMetricMiniCard('PENDING', '$pendingCount', Icons.schedule, AppColors.warning)),
                            const SizedBox(width: 12),
                            Expanded(child: _buildMetricMiniCard('CANCELLED', '$cancelledCount', Icons.cancel_outlined, AppColors.danger)),
                          ],
                        ),
                      ],
                    );
            },
          ),
          const SizedBox(height: 16),

          // Large Revenue Cards (Figure 6: Green Total Sales Completed & Orange Pending Amount)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              return isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: _buildRevenueBanner('TOTAL SALES (COMPLETED)', Formatters.currency(totalCompletedSales), const Color(0xFF10B981), Icons.attach_money),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildRevenueBanner('PENDING AMOUNT', Formatters.currency(pendingAmount), const Color(0xFFF97316), Icons.hourglass_empty),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        _buildRevenueBanner('TOTAL SALES (COMPLETED)', Formatters.currency(totalCompletedSales), const Color(0xFF10B981), Icons.attach_money),
                        const SizedBox(height: 12),
                        _buildRevenueBanner('PENDING AMOUNT', Formatters.currency(pendingAmount), const Color(0xFFF97316), Icons.hourglass_empty),
                      ],
                    );
            },
          ),
          const SizedBox(height: 24),

          // All Orders Table Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'All Orders',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                        onPressed: () {
                          PdfBillingGenerator.printBillingReport(
                            orders: filteredOrders,
                            exportedBy: user?.name ?? 'Administrator',
                            totalSales: totalCompletedSales,
                            pendingAmount: pendingAmount,
                            totalOrders: orders.length,
                            completedCount: completedCount,
                            pendingCount: pendingCount,
                            cancelledCount: cancelledCount,
                          );
                        },
                        icon: const Icon(Icons.picture_as_pdf, size: 16),
                        label: const Text('Export PDF'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Filter Bar
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 220,
                        height: 38,
                        child: TextField(
                          decoration: const InputDecoration(
                            hintText: 'Search by Order #, Product...',
                            prefixIcon: Icon(Icons.search, size: 16),
                            contentPadding: EdgeInsets.zero,
                          ),
                          onChanged: (val) {
                            setState(() {
                              _searchQuery = val;
                            });
                          },
                        ),
                      ),
                      SizedBox(
                        width: 140,
                        height: 38,
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                          items: ['All Statuses', 'Completed', 'Pending', 'Cancelled'].map((s) {
                            return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12)));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _statusFilter = val;
                              });
                            }
                          },
                        ),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () {},
                        icon: const Icon(Icons.filter_alt, size: 14),
                        label: const Text('Apply Filters'),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _statusFilter = 'All Statuses';
                          });
                        },
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('Reset'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),

                  // Orders Data Table (Multi-Item Order Grouping supported, TC-161)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(AppColors.background),
                      columnSpacing: 16,
                      columns: const [
                        DataColumn(label: Text('ORDER #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('PRODUCT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('SIZE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('TRAY QUANTITY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('PRICE PER TRAY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('SUBTOTAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('PLACED ON', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: filteredOrders.expand((order) {
                        return order.items.map((item) {
                          return DataRow(
                            cells: [
                              DataCell(Text(order.orderNumber, style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: order.status == OrderStatus.completed
                                        ? AppColors.successLight
                                        : (order.status == OrderStatus.pending
                                            ? AppColors.warningLight
                                            : AppColors.dangerLight),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    order.status == OrderStatus.pending
                                        ? '${order.status.label} (${order.pickupStage.label})'
                                        : order.status.label,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: order.status == OrderStatus.completed
                                          ? AppColors.success
                                          : (order.status == OrderStatus.pending
                                              ? AppColors.warning
                                              : AppColors.danger),
                                    ),
                                  ),
                                ),
                              ),
                              DataCell(Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600))),
                              DataCell(
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3E8FF),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.eggSize.label,
                                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Color(0xFF7E22CE)),
                                  ),
                                ),
                              ),
                              DataCell(Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text(Formatters.currency(item.unitPrice))),
                              DataCell(Text(Formatters.currency(item.subtotal), style: const TextStyle(fontWeight: FontWeight.bold))),
                              DataCell(Text(Formatters.date(order.date), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12))),
                              DataCell(
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.info,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        textStyle: const TextStyle(fontSize: 11),
                                      ),
                                      onPressed: () => _showOrderSummaryDialog(order),
                                      icon: const Icon(Icons.visibility_outlined, size: 12),
                                      label: const Text('View Summary'),
                                    ),
                                    const SizedBox(width: 6),
                                    ElevatedButton.icon(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.danger,
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        textStyle: const TextStyle(fontSize: 11),
                                      ),
                                      onPressed: () => PdfReceiptGenerator.printReceipt(order),
                                      icon: const Icon(Icons.download, size: 12),
                                      label: const Text('Download PDF'),
                                    ),
                                    if (order.status == OrderStatus.pending) ...[
                                      const SizedBox(width: 6),
                                      ElevatedButton.icon(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.success,
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          textStyle: const TextStyle(fontSize: 11),
                                        ),
                                        onPressed: () {
                                          final nextStage = order.pickupStage == PickupStage.placed
                                              ? PickupStage.confirmed
                                              : (order.pickupStage == PickupStage.confirmed
                                                  ? PickupStage.readyForPickup
                                                  : PickupStage.completed);
                                          ref.read(systemRepositoryProvider).updateOrderPickupStage(order.id, nextStage);
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('Order ${order.orderNumber} updated to ${nextStage.label}'),
                                              backgroundColor: AppColors.success,
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.check, size: 12),
                                        label: Text(
                                          order.pickupStage == PickupStage.placed
                                              ? 'Confirm'
                                              : (order.pickupStage == PickupStage.confirmed
                                                  ? 'Ready'
                                                  : 'Complete'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          );
                        });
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

  Widget _buildMetricMiniCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              ],
            ),
            Icon(icon, color: color, size: 22),
          ],
        ),
      ),
    );
  }

  Widget _buildRevenueBanner(String label, String amount, Color bgColor, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                amount,
                style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Icon(icon, color: Colors.white.withValues(alpha: 0.4), size: 36),
        ],
      ),
    );
  }
}
