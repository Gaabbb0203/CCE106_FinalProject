import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/employee.dart';
import '../../models/product.dart';
import '../../models/order.dart';
import '../../services/system_providers.dart';
import 'receipt_screen.dart';

class OrdersSalesScreen extends ConsumerStatefulWidget {
  const OrdersSalesScreen({super.key});

  @override
  ConsumerState<OrdersSalesScreen> createState() => _OrdersSalesScreenState();
}

class _OrdersSalesScreenState extends ConsumerState<OrdersSalesScreen> {
  String _searchQuery = '';
  String _selectedSizeFilter = 'All Sizes';
  final Map<int, int> _productQtyInputs = {};

  CustomerOrder? _completedOrder;

  int _getQtyInput(int productId) {
    return _productQtyInputs[productId] ?? 1;
  }

  void _setQtyInput(int productId, int val) {
    setState(() {
      _productQtyInputs[productId] = val < 1 ? 1 : val;
    });
  }

  void _addToCart(Product product) {
    final qtyToAdd = _getQtyInput(product.id);
    try {
      ref.read(systemRepositoryProvider).addToCart(product.id, qtyToAdd);
      setState(() {
        _productQtyInputs[product.id] = 1; // reset input
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Added $qtyToAdd tray(s) of ${Formatters.titleCase(product.name)} to cart.'),
          duration: const Duration(seconds: 1),
          backgroundColor: AppColors.success,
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
  }

  void _updateCartQty(int productId, int newQty, int availableStock) {
    try {
      ref.read(systemRepositoryProvider).updateCartQty(productId, newQty);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  void _clearCart() {
    ref.read(systemRepositoryProvider).clearCart();
  }

  void _showCheckoutDialog(List<Product> products) {
    final repo = ref.read(systemRepositoryProvider);
    final user = ref.read(currentUserProvider);
    final isCustomer = user?.role == EmployeeRole.customer;
    final customerNameController = TextEditingController(
      text: isCustomer && (user?.name.isNotEmpty ?? false)
          ? Formatters.titleCase(user!.name)
          : 'Walk-in Customer',
    );
    final contactController = TextEditingController(text: user?.phone ?? '');
    final pickupNoteController = TextEditingController();
    String paymentMethod = 'Cash';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final cartItems = repo.cart.entries.map((entry) {
            final product = products.firstWhere((p) => p.id == entry.key);
            return {'product': product, 'quantity': entry.value};
          }).toList();

          double total = 0.0;
          int totalTrays = 0;
          for (var item in cartItems) {
            final p = item['product'] as Product;
            final q = item['quantity'] as int;
            total += p.pricePerTray * q;
            totalTrays += q;
          }

          return AlertDialog(
            title: const Text('Confirm Order', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Customer Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: customerNameController,
                      decoration: const InputDecoration(hintText: 'Customer / Store name'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Contact Number', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: contactController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(hintText: '0917-123-4567'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Order Note / Preferred Time (Optional)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: pickupNoteController,
                      decoration: const InputDecoration(hintText: 'e.g., Today around 3:00 PM'),
                    ),
                    const SizedBox(height: 12),
                    const Text('Payment Method', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: paymentMethod,
                      items: const [
                        DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                        DropdownMenuItem(value: 'GCash', child: Text('GCash')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setDialogState(() {
                            paymentMethod = val;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Trays:'),
                        Text('$totalTrays trays', style: const TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total Amount Due:', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                        Text(
                          Formatters.currency(total),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  try {
                    final createdOrder = repo.createOrder(
                          customerName: customerNameController.text,
                          cartItems: cartItems,
                          paymentMethod: paymentMethod,
                          initialStatus: OrderStatus.pending,
                          contactNumber: contactController.text,
                          pickupNote: pickupNoteController.text,
                        );
                    Navigator.pop(ctx);
                    setState(() {
                      _completedOrder = createdOrder;
                    });
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(e.toString().replaceAll('Exception: ', '')),
                        backgroundColor: AppColors.danger,
                      ),
                    );
                  }
                },
                child: Text(isCustomer ? 'Place Order' : 'Complete Order & Print'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_completedOrder != null) {
      return ReceiptScreen(
        order: _completedOrder!,
        onBackToOrders: () {
          setState(() {
            _completedOrder = null;
          });
        },
      );
    }

    final products = ref.watch(productsProvider);
    final user = ref.watch(currentUserProvider);
    final isCustomer = user?.role == EmployeeRole.customer;

    if (!isCustomer) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 48, color: AppColors.textMuted),
              SizedBox(height: 12),
              Text(
                'Customer Ordering Only',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'Only customers are allowed to browse and place orders.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    final filteredProducts = products.where((p) {
      final matchesSearch = p.name.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesSize = _selectedSizeFilter == 'All Sizes' || p.size.label == _selectedSizeFilter;
      return matchesSearch && matchesSize;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCustomer ? 'Order Fresh Eggs' : 'Orders & Sales',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isCustomer
                ? 'Browse available egg products and place your order'
                : 'Create new customer orders by selecting egg products',
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 950;
              return isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Catalog
                        Expanded(flex: 7, child: _buildCatalogSection(filteredProducts, isCustomer)),
                        const SizedBox(width: 24),
                        // Right Cart Panel
                        SizedBox(width: 360, child: _buildCartPanel(products)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildCatalogSection(filteredProducts, isCustomer),
                        const SizedBox(height: 24),
                        _buildCartPanel(products),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogSection(List<Product> products, bool isCustomer) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search and Filter Bar
            Wrap(
              spacing: 16,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storefront_outlined, color: AppColors.primary, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      isCustomer
                          ? 'Available Egg Products (${products.length})'
                          : 'Sell Products (${products.length} available)',
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
                SizedBox(
                  width: 220,
                  height: 38,
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: Icon(Icons.search, size: 18),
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
                    value: _selectedSizeFilter,
                    decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                    items: ['All Sizes', 'SMALL', 'MEDIUM', 'LARGE', 'XL', 'JUMBO'].map((size) {
                      return DropdownMenuItem(value: size, child: Text(size, style: const TextStyle(fontSize: 12)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() {
                          _selectedSizeFilter = val;
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(AppColors.background),
                columnSpacing: 18,
                columns: const [
                  DataColumn(label: Text('PRODUCT NAME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                  DataColumn(label: Text('SIZE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                  DataColumn(label: Text('PRICE (PER TRAY)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                  DataColumn(label: Text('AVAILABLE STOCK', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                  DataColumn(label: Text('ACTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                ],
                rows: products.map((product) {
                  final qtyInput = _getQtyInput(product.id);
                  return DataRow(
                    cells: [
                      // Product Name
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Icon(Icons.egg_rounded, color: AppColors.primary, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Text(Formatters.titleCase(product.name), style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      // Size Badge
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFD8B4FE)),
                          ),
                          child: Text(
                            product.size.label,
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF7E22CE)),
                          ),
                        ),
                      ),
                      // Price
                      DataCell(
                        Text(
                          Formatters.currency(product.pricePerTray),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      // Stock Pill
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: product.stockColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${product.trayStock} trays',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: product.stockColor,
                            ),
                          ),
                        ),
                      ),
                      // Quantity & Add to Cart
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 48,
                              height: 32,
                              child: TextField(
                                controller: TextEditingController(text: '$qtyInput')
                                  ..selection = TextSelection.collapsed(offset: '$qtyInput'.length),
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 12),
                                decoration: const InputDecoration(contentPadding: EdgeInsets.zero),
                                onChanged: (val) {
                                  final numVal = int.tryParse(val) ?? 1;
                                  _setQtyInput(product.id, numVal);
                                },
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: product.trayStock > 0 ? AppColors.success : AppColors.textMuted,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                textStyle: const TextStyle(fontSize: 12),
                              ),
                              onPressed: product.trayStock > 0 ? () => _addToCart(product) : null,
                              icon: const Icon(Icons.add_shopping_cart, size: 14),
                              label: const Text('Add to Cart'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartPanel(List<Product> products) {
    final cartMap = ref.watch(systemRepositoryProvider).cart;
    double subtotal = 0.0;
    int totalItems = 0;

    final cartProductDetails = cartMap.entries.map((entry) {
      final product = products.firstWhere((p) => p.id == entry.key);
      final qty = entry.value;
      final lineSubtotal = product.pricePerTray * qty;
      subtotal += lineSubtotal;
      totalItems += qty;
      return {
        'product': product,
        'quantity': qty,
        'lineSubtotal': lineSubtotal,
      };
    }).toList();

    return Column(
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.shopping_cart_outlined, color: AppColors.primary, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Shopping Cart',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$totalItems items',
                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),

                if (cartMap.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 36),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.remove_shopping_cart_outlined, size: 40, color: AppColors.textMuted),
                          SizedBox(height: 10),
                          Text(
                            'Your cart is empty.\nAdd products to get started.',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cartProductDetails.length,
                    separatorBuilder: (_, __) => const Divider(height: 16),
                    itemBuilder: (context, idx) {
                      final item = cartProductDetails[idx];
                      final Product prod = item['product'] as Product;
                      final int qty = item['quantity'] as int;
                      final double lineTot = item['lineSubtotal'] as double;

                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(Formatters.titleCase(prod.name), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text(
                                  'Size: ${prod.size.label}  •  ${Formatters.currency(prod.pricePerTray)}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline, size: 18),
                                onPressed: () => _updateCartQty(prod.id, qty - 1, prod.trayStock),
                              ),
                              Text('$qty', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                              IconButton(
                                icon: const Icon(Icons.add_circle_outline, size: 18),
                                onPressed: () => _updateCartQty(prod.id, qty + 1, prod.trayStock),
                              ),
                            ],
                          ),
                          Text(Formatters.currency(lineTot), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      );
                    },
                  ),
                ],

                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 10),

                // Calculations
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal:', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    Text(Formatters.currency(subtotal), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Items:', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                    Text('$totalItems trays', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 20),

                // Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: cartMap.isEmpty ? null : _clearCart,
                        child: const Text('Clear Cart'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: cartMap.isEmpty ? null : () => _showCheckoutDialog(products),
                        child: const Text('Checkout'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick Tips Card
        Card(
          color: const Color(0xFFF8FAFC),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Quick Tips:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                const SizedBox(height: 8),
                _buildLegendItem(AppColors.stockHigh, 'Green = High stock (≥ 50 trays)'),
                const SizedBox(height: 4),
                _buildLegendItem(AppColors.stockMedium, 'Yellow = Medium stock (20 - 49 trays)'),
                const SizedBox(height: 4),
                _buildLegendItem(AppColors.stockLow, 'Red = Low stock (< 20 trays)'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(text, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
      ],
    );
  }
}
