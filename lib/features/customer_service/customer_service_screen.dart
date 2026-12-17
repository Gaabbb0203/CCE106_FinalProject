import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_ticket.dart';
import '../../services/system_providers.dart';

class CustomerServiceScreen extends ConsumerStatefulWidget {
  const CustomerServiceScreen({super.key});

  @override
  ConsumerState<CustomerServiceScreen> createState() => _CustomerServiceScreenState();
}

class _CustomerServiceScreenState extends ConsumerState<CustomerServiceScreen> {
  String _statusFilter = 'All Statuses';

  void _showCreateTicketModal() {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    String concernType = 'Inquiry';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: const Text('Log Customer Concern / Ticket', style: TextStyle(fontWeight: FontWeight.bold)),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Customer Name *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(hintText: 'e.g. Davao Grocery Store'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter customer name' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('Contact Number *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: contactCtrl,
                        decoration: const InputDecoration(hintText: '0912-345-6789'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter contact number' : null,
                      ),
                      const SizedBox(height: 12),
                      const Text('Concern Type *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      DropdownButtonFormField<String>(
                        value: concernType,
                        items: const [
                          DropdownMenuItem(value: 'Inquiry', child: Text('Inquiry')),
                          DropdownMenuItem(value: 'Complaint', child: Text('Complaint')),
                          DropdownMenuItem(value: 'Feedback', child: Text('Feedback')),
                        ],
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() {
                              concernType = val;
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      const Text('Description *', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: descCtrl,
                        maxLines: 3,
                        decoration: const InputDecoration(hintText: 'Provide complete details of the customer inquiry or concern...'),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Enter concern details' : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  if (!formKey.currentState!.validate()) return;
                  ref.read(systemRepositoryProvider).addCustomerTicket(
                        customerName: nameCtrl.text,
                        contactNumber: contactCtrl.text,
                        concernType: concernType,
                        description: descCtrl.text,
                      );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Customer ticket created successfully!'), backgroundColor: AppColors.success),
                  );
                },
                child: const Text('Create Ticket'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showUpdateTicketModal(CustomerTicket ticket) {
    TicketStatus selectedStatus = ticket.status;
    final notesCtrl = TextEditingController(text: ticket.resolutionNotes);

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          return AlertDialog(
            title: Text('Update Ticket #${ticket.id} - ${ticket.customerName}'),
            content: SizedBox(
              width: 440,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Concern Type: ${ticket.concernType}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Details: ${ticket.description}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 16),
                  const Text('Update Status', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<TicketStatus>(
                    value: selectedStatus,
                    items: TicketStatus.values.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s.label));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setModalState(() {
                          selectedStatus = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                  const Text('Resolution Notes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  TextField(
                    controller: notesCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(hintText: 'Enter staff remarks or action taken...'),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  ref.read(systemRepositoryProvider).updateTicketStatus(
                        ticket.id,
                        selectedStatus,
                        notes: notesCtrl.text,
                      );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ticket updated.'), backgroundColor: AppColors.success),
                  );
                },
                child: const Text('Save Status'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tickets = ref.watch(ticketsProvider);
    final openCount = tickets.where((t) => t.status == TicketStatus.open).length;
    final inProgressCount = tickets.where((t) => t.status == TicketStatus.inProgress).length;
    final resolvedCount = tickets.where((t) => t.status == TicketStatus.resolved || t.status == TicketStatus.closed).length;

    final filtered = tickets.where((t) {
      if (_statusFilter == 'All Statuses') return true;
      return t.status.label.toLowerCase() == _statusFilter.toLowerCase();
    }).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Customer Service', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  SizedBox(height: 4),
                  Text('Inquiries, complaints, and feedback records', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
              ElevatedButton.icon(
                onPressed: _showCreateTicketModal,
                icon: const Icon(Icons.add_comment_outlined, size: 18),
                label: const Text('+ Log Customer Concern'),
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
                        Expanded(child: _buildTicketStat('OPEN TICKETS', '$openCount', AppColors.warning)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildTicketStat('IN PROGRESS', '$inProgressCount', AppColors.info)),
                        const SizedBox(width: 16),
                        Expanded(child: _buildTicketStat('RESOLVED / CLOSED', '$resolvedCount', AppColors.success)),
                      ],
                    )
                  : Column(
                      children: [
                        _buildTicketStat('OPEN TICKETS', '$openCount', AppColors.warning),
                        const SizedBox(height: 10),
                        _buildTicketStat('IN PROGRESS', '$inProgressCount', AppColors.info),
                        const SizedBox(height: 10),
                        _buildTicketStat('RESOLVED / CLOSED', '$resolvedCount', AppColors.success),
                      ],
                    );
            },
          ),
          const SizedBox(height: 24),

          // Tickets Table Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Support Tickets', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      SizedBox(
                        width: 150,
                        height: 36,
                        child: DropdownButtonFormField<String>(
                          value: _statusFilter,
                          decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 10)),
                          items: ['All Statuses', 'Open', 'In Progress', 'Resolved', 'Closed'].map((s) {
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
                        DataColumn(label: Text('TICKET #', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('CUSTOMER', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('TYPE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('DESCRIPTION', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('STATUS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('DATE', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                        DataColumn(label: Text('ACTIONS', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
                      ],
                      rows: filtered.map((ticket) {
                        return DataRow(
                          cells: [
                            DataCell(Text('#${ticket.id}', style: const TextStyle(fontWeight: FontWeight.bold))),
                            DataCell(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(ticket.customerName, style: const TextStyle(fontWeight: FontWeight.bold)),
                                  Text(ticket.contactNumber, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
                                ],
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(ticket.concernType, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primaryDark)),
                              ),
                            ),
                            DataCell(
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 280),
                                child: Text(ticket.description, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                            DataCell(
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: ticket.status == TicketStatus.resolved ? AppColors.successLight : AppColors.warningLight,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  ticket.status.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: ticket.status == TicketStatus.resolved ? AppColors.success : AppColors.warning,
                                  ),
                                ),
                              ),
                            ),
                            DataCell(Text(Formatters.date(ticket.date), style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))),
                            DataCell(
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  textStyle: const TextStyle(fontSize: 11),
                                ),
                                onPressed: () => _showUpdateTicketModal(ticket),
                                icon: const Icon(Icons.edit, size: 12),
                                label: const Text('Update'),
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

  Widget _buildTicketStat(String title, String val, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            const SizedBox(height: 6),
            Text(val, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
      ),
    );
  }
}
