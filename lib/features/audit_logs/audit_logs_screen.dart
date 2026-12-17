import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/audit_log.dart';
import '../../services/system_providers.dart';

class AuditLogsScreen extends ConsumerStatefulWidget {
  const AuditLogsScreen({super.key});

  @override
  ConsumerState<AuditLogsScreen> createState() => _AuditLogsScreenState();
}

class _AuditLogsScreenState extends ConsumerState<AuditLogsScreen> {
  String _searchQuery = '';
  String _actionFilter = 'All Actions';
  String _userFilter = 'All Users';

  Color _getActionColor(String action) {
    switch (action.toLowerCase()) {
      case 'user login':
        return AppColors.info;
      case 'product sold':
        return AppColors.success;
      case 'employee created':
      case 'employee updated':
        return AppColors.primary;
      case 'stock updated':
      case 'price updated':
        return AppColors.warning;
      case 'product deleted':
      case 'employee deleted':
        return AppColors.danger;
      default:
        return AppColors.secondary;
    }
  }

  void _showLogDetails(AuditLog log) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Audit Log Entry #${log.id}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Timestamp: ${Formatters.dateTime(log.timestamp)}'),
            const SizedBox(height: 6),
            Text('Actor: ${log.userName} (${log.userRole})'),
            const SizedBox(height: 6),
            Text('Action: ${log.action}'),
            const SizedBox(height: 6),
            Text('Affected Model: ${log.model}'),
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 6),
            const Text('Full Description:', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(log.description),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final logs = ref.watch(auditLogsProvider);

    final filteredLogs = logs.where((l) {
      final matchesSearch = l.userName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          l.action.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          l.description.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesAction = _actionFilter == 'All Actions' || l.action.toLowerCase() == _actionFilter.toLowerCase();
      final matchesUser = _userFilter == 'All Users' || l.userName.toLowerCase() == _userFilter.toLowerCase();
      return matchesSearch && matchesAction && matchesUser;
    }).toList();

    final now = DateTime.now();
    final loginsToday = logs.where((l) =>
        l.action.toLowerCase().contains('login') &&
        l.timestamp.year == now.year &&
        l.timestamp.month == now.month &&
        l.timestamp.day == now.day).length;
    final salesActions = logs.where((l) => l.action.toLowerCase().contains('sold') || l.action.toLowerCase().contains('order')).length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Audit Log',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Track all system activities and changes',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          // 3 Metric Cards (Figure 11)
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 750;
              return isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildMetricCard('TOTAL ACTIVITIES', '${logs.length}', Icons.assignment_outlined, AppColors.primary)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMetricCard('LOGINS TODAY', '$loginsToday', Icons.login_rounded, AppColors.info)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMetricCard('SALES ACTIONS', '$salesActions', Icons.shopping_cart_outlined, AppColors.success)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildMetricCard('TOTAL ACTIVITIES', '${logs.length}', Icons.assignment_outlined, AppColors.primary),
                        const SizedBox(height: 10),
                        _buildMetricCard('LOGINS TODAY', '$loginsToday', Icons.login_rounded, AppColors.info),
                        const SizedBox(height: 10),
                        _buildMetricCard('SALES ACTIONS', '$salesActions', Icons.shopping_cart_outlined, AppColors.success),
                      ],
                    );
            },
          ),
          const SizedBox(height: 24),

          // Table Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('All Activities', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Audit log report generated.')),
                          );
                        },
                        icon: const Icon(Icons.picture_as_pdf, size: 16),
                        label: const Text('Export PDF'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Filter Row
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
                            hintText: 'Search user, action, description...',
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
                        width: 160,
                        height: 38,
                        child: DropdownButtonFormField<String>(
                          value: _actionFilter,
                          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                          items: ['All Actions', 'User Login', 'Product Sold', 'Employee Created', 'Stock Updated'].map((s) {
                            return DropdownMenuItem(value: s, child: Text(s, style: const TextStyle(fontSize: 12)));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setState(() {
                                _actionFilter = val;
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
                            _actionFilter = 'All Actions';
                          });
                        },
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('Reset'),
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
                        DataColumn(label: Text('DATE & TIME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('USER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ACTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('DESCRIPTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('MODEL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: filteredLogs.map((log) {
                        final actionColor = _getActionColor(log.action);
                        return DataRow(
                          cells: [
                            DataCell(Text(Formatters.dateTime(log.timestamp), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: AppColors.primary,
                                    child: Text(log.userName.isNotEmpty ? log.userName[0].toUpperCase() : 'U',
                                        style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(log.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: actionColor.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  log.action,
                                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: actionColor),
                                ),
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 320),
                                child: Text(log.description, overflow: TextOverflow.ellipsis, maxLines: 2),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.background,
                                  borderRadius: BorderRadius.circular(4),
                                  border: Border.all(color: AppColors.cardBorder),
                                ),
                                child: Text(log.model, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                              ),
                            ),
                            DataCell(
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.info,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () => _showLogDetails(log),
                                icon: const Icon(Icons.visibility_outlined, size: 12),
                                label: const Text('View'),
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
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCard(String title, String val, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                const SizedBox(height: 4),
                Text(val, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              ],
            ),
            Icon(icon, color: color, size: 28),
          ],
        ),
      ),
    );
  }
}
