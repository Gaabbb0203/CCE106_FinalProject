import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/order.dart';
import '../../services/system_providers.dart';
import '../reports/pdf_receipt_generator.dart';
import 'receipt_screen.dart';

class CustomerOrdersScreen extends ConsumerStatefulWidget {
  final VoidCallback? onNavigateToShop;

  const CustomerOrdersScreen({super.key, this.onNavigateToShop});

  @override
  ConsumerState<CustomerOrdersScreen> createState() =>
      _CustomerOrdersScreenState();
}

class _CustomerOrdersScreenState extends ConsumerState<CustomerOrdersScreen> {
  String _searchQuery = '';
  String _statusFilter = 'All';
  CustomerOrder? _selectedReceiptOrder;

  void _confirmCancelOrder(CustomerOrder order) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel Order ${order.orderNumber}?'),
        content: const Text(
          'Are you sure you want to cancel this pending store pickup order? Reserved egg trays will be returned to inventory.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Keep Order'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              try {
                ref.read(systemRepositoryProvider).cancelOrder(order.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Order ${order.orderNumber} cancelled.'),
                    backgroundColor: AppColors.danger,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(e.toString().replaceAll('Exception: ', '')),
                    backgroundColor: AppColors.danger,
                  ),
                );
              }
            },
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }

  void _handleReorder(CustomerOrder order) {
    final added = ref.read(systemRepositoryProvider).reorderOrder(order);
    if (added <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Items from this order are currently out of stock.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Added $added tray(s) from ${order.orderNumber} to cart.'),
        backgroundColor: AppColors.success,
      ),
    );
    widget.onNavigateToShop?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedReceiptOrder != null) {
      return ReceiptScreen(
        order: _selectedReceiptOrder!,
        onBackToOrders: () {
          setState(() {
            _selectedReceiptOrder = null;
          });
        },
      );
    }

    final repo = ref.watch(systemRepositoryProvider);
    final user = ref.watch(currentUserProvider);
    final myOrders =
        user == null ? <CustomerOrder>[] : repo.ordersForCustomer(user);

    final filtered = myOrders.where((o) {
      final matchesSearch = o.orderNumber
              .toLowerCase()
              .contains(_searchQuery.toLowerCase()) ||
          o.items.any((i) =>
              i.productName.toLowerCase().contains(_searchQuery.toLowerCase()));
      final matchesStatus = _statusFilter == 'All' ||
          o.status.label.toLowerCase() == _statusFilter.toLowerCase();
      return matchesSearch && matchesStatus;
    }).toList();

    final completedCount =
        myOrders.where((o) => o.status == OrderStatus.completed).length;
    final pendingCount =
        myOrders.where((o) => o.status == OrderStatus.pending).length;
    final totalSpent = myOrders
        .where((o) => o.status != OrderStatus.cancelled)
        .fold(0.0, (sum, o) => sum + o.totalAmount);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'My Orders',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track your store pickup orders, status, and receipts',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),

          // 2x2 Grid on Mobile, 4-in-a-row on Desktop
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 720;
              final totalCard = _buildStatCard(
                  'TOTAL ORDERS',
                  '${myOrders.length}',
                  Icons.shopping_bag_outlined,
                  AppColors.primary);
              final completedCard = _buildStatCard(
                  'COMPLETED',
                  '$completedCount',
                  Icons.check_circle_outline,
                  AppColors.success);
              final pendingCard = _buildStatCard(
                  'PENDING', '$pendingCount', Icons.schedule, AppColors.warning);
              final spentCard = _buildStatCard(
                  'TOTAL SPENT',
                  Formatters.currency(totalSpent),
                  Icons.payments_outlined,
                  AppColors.info);

              if (isWide) {
                return Row(
                  children: [
                    Expanded(child: totalCard),
                    const SizedBox(width: 12),
                    Expanded(child: completedCard),
                    const SizedBox(width: 12),
                    Expanded(child: pendingCard),
                    const SizedBox(width: 12),
                    Expanded(child: spentCard),
                  ],
                );
              }

              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: totalCard),
                      const SizedBox(width: 10),
                      Expanded(child: completedCard),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: pendingCard),
                      const SizedBox(width: 10),
                      Expanded(child: spentCard),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 20),

          // Search + Filter Chips
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Order History',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search by order # or product name...',
                      prefixIcon: Icon(Icons.search, size: 18),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ['All', 'Pending', 'Completed', 'Cancelled']
                          .map((status) {
                        final selected = _statusFilter == status;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(status),
                            selected: selected,
                            selectedColor: AppColors.primaryLight,
                            labelStyle: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: selected
                                  ? AppColors.primaryDark
                                  : AppColors.textSecondary,
                            ),
                            onSelected: (_) =>
                                setState(() => _statusFilter = status),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 36),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(Icons.receipt_long_outlined,
                                size: 42, color: AppColors.textMuted),
                            SizedBox(height: 10),
                            Text(
                              'No orders found.\nGo to Browse & Order to place a store pickup order!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Column(
                      children: filtered.map((order) {
                        return _buildOrderCard(order);
                      }).toList(),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(CustomerOrder order) {
    final isCompleted = order.status == OrderStatus.completed;
    final isPending = order.status == OrderStatus.pending;
    final statusColor = isCompleted
        ? AppColors.success
        : (isPending ? AppColors.warning : AppColors.danger);
    final statusBg = isCompleted
        ? AppColors.successLight
        : (isPending ? AppColors.warningLight : AppColors.dangerLight);

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Order ${order.orderNumber}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: statusBg,
                          borderRadius: BorderRadius.circular(10)),
                      child: Text(
                        order.status.label,
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: statusColor),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.infoLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.storefront_outlined,
                              size: 11, color: AppColors.info),
                          SizedBox(width: 4),
                          Text(
                            'Store Pickup',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.info),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                Formatters.currency(order.totalAmount),
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${Formatters.dateTime(order.date)}  •  ${order.paymentMethod} (${order.paymentStatus})',
            style:
                const TextStyle(fontSize: 12, color: AppColors.textSecondary),
          ),
          if (order.pickupNote.isNotEmpty || order.contactNumber.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              [
                if (order.contactNumber.isNotEmpty)
                  'Contact: ${order.contactNumber}',
                if (order.pickupNote.isNotEmpty)
                  'Pickup Note: ${order.pickupNote}',
              ].join('  •  '),
              style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
            ),
          ],

          if (order.status != OrderStatus.cancelled) ...[
            const SizedBox(height: 14),
            _buildPickupStepper(order.pickupStage),
          ],

          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: order.items.map((item) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Text(
                  '${item.quantity}x ${Formatters.titleCase(item.productName)} (${item.eggSize.label}) — ${Formatters.currency(item.subtotal)}',
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w500),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _selectedReceiptOrder = order),
                icon: const Icon(Icons.receipt_outlined, size: 14),
                label:
                    const Text('View Receipt', style: TextStyle(fontSize: 12)),
              ),
              ElevatedButton.icon(
                style:
                    ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                onPressed: () => PdfReceiptGenerator.printReceipt(order),
                icon: const Icon(Icons.picture_as_pdf, size: 14),
                label:
                    const Text('Download PDF', style: TextStyle(fontSize: 12)),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success),
                onPressed: () => _handleReorder(order),
                icon: const Icon(Icons.replay, size: 14),
                label:
                    const Text('Order Again', style: TextStyle(fontSize: 12)),
              ),
              if (isPending)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: const BorderSide(color: AppColors.danger),
                  ),
                  onPressed: () => _confirmCancelOrder(order),
                  icon: const Icon(Icons.cancel_outlined, size: 14),
                  label: const Text('Cancel Order',
                      style: TextStyle(fontSize: 12)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPickupStepper(PickupStage currentStage) {
    final stages = PickupStage.values;
    final currentIndex = stages.indexOf(currentStage);

    return Row(
      children: List.generate(stages.length * 2 - 1, (i) {
        if (i.isOdd) {
          final stepIdx = i ~/ 2;
          final completed = stepIdx < currentIndex;
          return Expanded(
            child: Container(
              height: 2,
              color: completed ? AppColors.success : AppColors.cardBorder,
            ),
          );
        }
        final stepIdx = i ~/ 2;
        final stage = stages[stepIdx];
        final isDone = stepIdx <= currentIndex;
        return Column(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: isDone ? AppColors.success : AppColors.background,
                shape: BoxShape.circle,
                border: Border.all(
                    color: isDone ? AppColors.success : AppColors.cardBorder),
              ),
              child: Icon(
                isDone ? Icons.check : Icons.circle,
                size: isDone ? 12 : 6,
                color: isDone ? Colors.white : AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              stage.label,
              style: TextStyle(
                fontSize: 9,
                fontWeight: isDone ? FontWeight.bold : FontWeight.normal,
                color: isDone ? AppColors.textPrimary : AppColors.textMuted,
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}
