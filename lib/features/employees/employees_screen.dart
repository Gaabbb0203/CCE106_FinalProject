import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/employee.dart';
import '../../services/system_providers.dart';

class EmployeesScreen extends ConsumerStatefulWidget {
  const EmployeesScreen({super.key});

  @override
  ConsumerState<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends ConsumerState<EmployeesScreen> {
  String _searchQuery = '';
  String _statusFilter = 'All Statuses';

  void _showAddEmployeeModal() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    EmployeeRole selectedRole = EmployeeRole.customer;
    String selectedStatus = 'Active';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Text('Add New Employee', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Name *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(hintText: 'Full Name'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter name' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('Email *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: emailCtrl,
                        decoration: const InputDecoration(hintText: 'employee@davaogoldeneggs.com'),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter email';
                          if (!v.contains('@')) return 'Enter a valid email';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Password *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: '••••••••'),
                        validator: (v) => v == null || v.length < 6 ? 'Min 6 characters' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('Confirm Password *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: confirmPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: '••••••••'),
                        validator: (v) {
                          if (v != passCtrl.text) return 'Passwords do not match';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Role *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<EmployeeRole>(
                        value: selectedRole,
                        items: EmployeeRole.values.map((r) {
                          return DropdownMenuItem(value: r, child: Text(r.label));
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedRole = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Status *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        items: const [
                          DropdownMenuItem(value: 'Active', child: Text('Active')),
                          DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedStatus = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),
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
                  if (!formKey.currentState!.validate()) return;
                  try {
                    ref.read(systemRepositoryProvider).addEmployee(
                          name: nameCtrl.text,
                          email: emailCtrl.text,
                          role: selectedRole,
                          status: selectedStatus,
                          password: passCtrl.text,
                        );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Employee registered successfully!'),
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
                },
                child: const Text('Create Employee'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditEmployeeModal(Employee emp) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: emp.name);
    final emailCtrl = TextEditingController(text: emp.email);
    final passCtrl = TextEditingController();
    final confirmPassCtrl = TextEditingController();
    String selectedStatus = emp.status;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Text('Edit Employee', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: nameCtrl,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter name' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('Email', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: emailCtrl,
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter email' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('New Password (leave blank to keep current)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: passCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: '••••••••'),
                      ),
                      const SizedBox(height: 12),
                      const Text('Confirm New Password', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: confirmPassCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(hintText: '••••••••'),
                        validator: (v) {
                          if (passCtrl.text.isNotEmpty && v != passCtrl.text) {
                            return 'Passwords do not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: selectedStatus,
                        items: const [
                          DropdownMenuItem(value: 'Active', child: Text('Active')),
                          DropdownMenuItem(value: 'Inactive', child: Text('Inactive')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              selectedStatus = val;
                            });
                          }
                        },
                      ),
                    ],
                  ),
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
                  if (!formKey.currentState!.validate()) return;
                  ref.read(systemRepositoryProvider).updateEmployee(
                        id: emp.id,
                        name: nameCtrl.text,
                        email: emailCtrl.text,
                        role: emp.role,
                        status: selectedStatus,
                        newPassword: passCtrl.text,
                      );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Employee profile updated!'),
                      backgroundColor: AppColors.success,
                    ),
                  );
                },
                child: const Text('Update Employee'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteEmployee(Employee emp) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Employee'),
        content: Text('Are you sure you want to delete employee record "${emp.name}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              try {
                ref.read(systemRepositoryProvider).deleteEmployee(emp.id);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Employee removed.'), backgroundColor: AppColors.danger),
                );
              } catch (e) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString().replaceAll('Exception: ', '')), backgroundColor: AppColors.danger),
                );
              }
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final employees = ref.watch(employeesProvider);
    final activeCount = employees.where((e) => e.isActive).length;
    final inactiveCount = employees.where((e) => !e.isActive).length;

    final filtered = employees.where((e) {
      final matchesSearch = e.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          e.email.toLowerCase().contains(_searchQuery.toLowerCase());
      final matchesStatus = _statusFilter == 'All Statuses' || e.status.toLowerCase() == _statusFilter.toLowerCase();
      return matchesSearch && matchesStatus;
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Employee Management',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 4),
                  Text('Manage your team members and their access', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _showAddEmployeeModal,
                icon: const Icon(Icons.person_add_alt_1, size: 18),
                label: const Text('+ Add New Employee'),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // 3 Metric Cards
          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 700;
              return isWide
                  ? Row(
                      children: [
                        Expanded(child: _buildMetricCard('TOTAL EMPLOYEES', '${employees.length}', Icons.groups, AppColors.info)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMetricCard('ACTIVE EMPLOYEES', '$activeCount', Icons.person_outline, AppColors.success)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildMetricCard('INACTIVE EMPLOYEES', '$inactiveCount', Icons.person_off_outlined, AppColors.danger)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildMetricCard('TOTAL EMPLOYEES', '${employees.length}', Icons.groups, AppColors.info),
                        const SizedBox(height: 10),
                        _buildMetricCard('ACTIVE EMPLOYEES', '$activeCount', Icons.person_outline, AppColors.success),
                        const SizedBox(height: 10),
                        _buildMetricCard('INACTIVE EMPLOYEES', '$inactiveCount', Icons.person_off_outlined, AppColors.danger),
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
                  const Text('All Employees', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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
                            hintText: 'Search by name or email...',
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
                          items: ['All Statuses', 'Active', 'Inactive'].map((s) {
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

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: DataTable(
                      headingRowColor: WidgetStateProperty.all(AppColors.background),
                      columnSpacing: 20,
                      columns: const [
                        DataColumn(label: Text('NAME', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('EMAIL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ROLE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('LAST LOGIN', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('CREATED AT', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: filtered.map((emp) {
                        return DataRow(
                          cells: [
                            DataCell(
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  CircleAvatar(
                                    radius: 12,
                                    backgroundColor: AppColors.primary,
                                    child: Text(
                                      emp.name.isNotEmpty ? emp.name[0].toUpperCase() : 'U',
                                      style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(emp.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                            DataCell(Text(emp.email)),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.infoLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  emp.role.label,
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.info),
                                ),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: emp.isActive ? AppColors.successLight : AppColors.dangerLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '● ${emp.status}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: emp.isActive ? AppColors.success : AppColors.danger,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(emp.lastLogin != null ? Formatters.dateTime(emp.lastLogin!) : 'Never', style: const TextStyle(fontSize: 12))),
                            DataCell(Text(Formatters.date(emp.createdAt), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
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
                                    onPressed: () {
                                      showDialog(
                                        context: context,
                                        builder: (ctx) => AlertDialog(
                                          title: Text(emp.name),
                                          content: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text('Email: ${emp.email}'),
                                              const SizedBox(height: 6),
                                              Text('Role: ${emp.role.label}'),
                                              const SizedBox(height: 6),
                                              Text('Status: ${emp.status}'),
                                              const SizedBox(height: 6),
                                              Text('Last Login: ${emp.lastLogin != null ? Formatters.dateTime(emp.lastLogin!) : 'Never'}'),
                                            ],
                                          ),
                                          actions: [
                                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                                          ],
                                        ),
                                      );
                                    },
                                    icon: const Icon(Icons.visibility_outlined, size: 12),
                                    label: const Text('View'),
                                  ),
                                  const SizedBox(width: 6),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.warning,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      textStyle: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _showEditEmployeeModal(emp),
                                    icon: const Icon(Icons.edit, size: 12),
                                    label: const Text('Edit'),
                                  ),
                                  const SizedBox(width: 6),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.danger,
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      textStyle: const TextStyle(fontSize: 11),
                                    ),
                                    onPressed: () => _confirmDeleteEmployee(emp),
                                    icon: const Icon(Icons.delete_outline, size: 12),
                                    label: const Text('Delete'),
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
