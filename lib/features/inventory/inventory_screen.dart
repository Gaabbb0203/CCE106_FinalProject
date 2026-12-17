import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/product.dart';
import '../../services/system_providers.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  EggSize _selectedSize = EggSize.medium;

  // Controllers for inline update stock per product row
  final Map<int, TextEditingController> _updateStockControllers = {};

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    for (var c in _updateStockControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _getStockController(int productId) {
    if (!_updateStockControllers.containsKey(productId)) {
      _updateStockControllers[productId] = TextEditingController(text: '0');
    }
    return _updateStockControllers[productId]!;
  }

  void _handleAddProduct() {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final stock = int.tryParse(_stockController.text.trim()) ?? 0;

    ref.read(systemRepositoryProvider).addProduct(
          name: name,
          size: _selectedSize,
          pricePerTray: price,
          initialStock: stock,
        );

    _nameController.clear();
    _priceController.clear();
    _stockController.text = '0';
    setState(() {
      _selectedSize = EggSize.medium;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Product added successfully!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _handleStockAction(int productId, bool isAdd) {
    final controller = _getStockController(productId);
    final value = int.tryParse(controller.text.trim());
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid stock quantity.'),
          backgroundColor: AppColors.danger,
        ),
      );
      return;
    }

    ref.read(systemRepositoryProvider).updateProductStock(
          productId: productId,
          amount: value,
          isAdd: isAdd,
        );

    controller.text = '0';

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(isAdd
            ? 'Stock increased successfully.'
            : 'Stock count updated successfully.'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  void _confirmDeleteProduct(Product product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text(
            'Are you sure you want to remove "${product.name} (${product.size.label})"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.pop(ctx);
              ref.read(systemRepositoryProvider).deleteProduct(product.id);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Product removed from inventory.'),
                  backgroundColor: AppColors.danger,
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _showEditPriceDialog(Product product) {
    final priceController =
        TextEditingController(text: product.pricePerTray.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Price - ${product.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Size: ${product.size.label}',
                style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            TextField(
              controller: priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: 'Price per Tray (₱)',
                prefixText: '₱ ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final newPrice =
                  double.tryParse(priceController.text.trim());
              if (newPrice != null && newPrice > 0) {
                ref.read(systemRepositoryProvider).updateProductPrice(
                      productId: product.id,
                      newPrice: newPrice,
                    );
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Price updated successfully.'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            child: const Text('Save Price'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(productsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Inventory Management',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${products.length} Products registered',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 950;
              return isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Form
                        SizedBox(width: 340, child: _buildAddProductCard()),
                        const SizedBox(width: 24),
                        // Right Inventory Table
                        Expanded(child: _buildInventoryTableCard(products)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildAddProductCard(),
                        const SizedBox(height: 24),
                        _buildInventoryTableCard(products),
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAddProductCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.add_circle_outline,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text(
                    'Add New Product',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Product Name
              const Text('Product Name *',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  hintText: 'e.g., Large Fresh Eggs',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter product name';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Egg Size
              const Text('Select Egg Size *',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              DropdownButtonFormField<EggSize>(
                value: _selectedSize,
                decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10)),
                items: EggSize.values.map((size) {
                  return DropdownMenuItem(
                    value: size,
                    child: Text(size.label, style: const TextStyle(fontWeight: FontWeight.w500)),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() {
                      _selectedSize = val;
                    });
                  }
                },
              ),
              const SizedBox(height: 16),

              // Price per Tray
              const Text('Price per Tray (₱) *',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  hintText: '0.00',
                  prefixText: '₱ ',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter price per tray';
                  }
                  final parsed = double.tryParse(val.trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid positive price';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Initial Tray Quantity
              const Text('Initial Tray Quantity *',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: '0',
                  suffixText: 'trays',
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter initial quantity';
                  }
                  final parsed = int.tryParse(val.trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative integer';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _handleAddProduct,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('+ Add Product'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInventoryTableCard(List<Product> products) {
    return Card(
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
                    Icon(Icons.format_list_bulleted_rounded,
                        color: AppColors.primary, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Product Inventory',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                Text(
                  '(${products.length} products)',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),

            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor:
                    WidgetStateProperty.all(AppColors.background),
                columnSpacing: 20,
                columns: const [
                  DataColumn(
                      label: Text('PRODUCT NAME',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                  DataColumn(
                      label: Text('SIZE',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                  DataColumn(
                      label: Text('PRICE (PER TRAY)',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                  DataColumn(
                      label: Text('TRAY STOCK',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                  DataColumn(
                      label: Text('UPDATE STOCK',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                  DataColumn(
                      label: Text('ACTIONS',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textSecondary))),
                ],
                rows: products.map((product) {
                  final stockController = _getStockController(product.id);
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
                              child: const Icon(Icons.egg_rounded,
                                  color: AppColors.primary, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Text(product.name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary)),
                          ],
                        ),
                      ),
                      // Size Badge
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFD8B4FE)),
                          ),
                          child: Text(
                            product.size.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF7E22CE),
                            ),
                          ),
                        ),
                      ),
                      // Price
                      DataCell(
                        InkWell(
                          onTap: () => _showEditPriceDialog(product),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(Formatters.currency(product.pricePerTray),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textPrimary)),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit_outlined,
                                  size: 14, color: AppColors.textMuted),
                            ],
                          ),
                        ),
                      ),
                      // Tray Stock Badge
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: product.stockColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.inventory_2,
                                  size: 12, color: product.stockColor),
                              const SizedBox(width: 4),
                              Text(
                                '${product.trayStock} trays',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: product.stockColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Inline Update Stock Controls
                      DataCell(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 55,
                              height: 34,
                              child: TextField(
                                controller: stockController,
                                keyboardType: TextInputType.number,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 13),
                                decoration: const InputDecoration(
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 6),
                                textStyle: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () =>
                                  _handleStockAction(product.id, true),
                              child: const Text('+ Add Stock'),
                            ),
                            const SizedBox(width: 6),
                            OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 6),
                                textStyle: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () =>
                                  _handleStockAction(product.id, false),
                              child: const Text('Set Stock'),
                            ),
                          ],
                        ),
                      ),
                      // Actions (Delete)
                      DataCell(
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.danger,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                          ),
                          onPressed: () => _confirmDeleteProduct(product),
                          icon: const Icon(Icons.delete_outline, size: 14),
                          label: const Text('Delete',
                              style: TextStyle(fontSize: 11)),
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
}
