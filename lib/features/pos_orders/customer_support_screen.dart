import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../models/customer_ticket.dart';
import '../../services/system_providers.dart';

class CustomerSupportScreen extends ConsumerStatefulWidget {
  const CustomerSupportScreen({super.key});

  @override
  ConsumerState<CustomerSupportScreen> createState() =>
      _CustomerSupportScreenState();
}

class _CustomerSupportScreenState extends ConsumerState<CustomerSupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _contactCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _concernType = 'Inquiry';

  @override
  void initState() {
    super.initState();
    final user = ref.read(currentUserProvider);
    if (user != null && user.phone.isNotEmpty) {
      _contactCtrl.text = user.phone;
    }
  }

  @override
  void dispose() {
    _contactCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _submitConcern() {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);

    ref.read(systemRepositoryProvider).addCustomerTicket(
          customerName: Formatters.titleCase(user?.name ?? 'Customer'),
          contactNumber: _contactCtrl.text,
          concernType: _concernType,
          description: _descCtrl.text,
        );

    _descCtrl.clear();
    setState(() => _concernType = 'Inquiry');

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Your message has been sent to Davao Golden Eggs Support!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = ref.watch(systemRepositoryProvider);
    final user = ref.watch(currentUserProvider);
    final myTickets = user == null
        ? <CustomerTicket>[]
        : repo.ticketsForCustomer(user);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Help & Support',
            style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary),
          ),
          const SizedBox(height: 4),
          const Text(
            'Send an inquiry, pickup concern, or feedback to our team',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 20),

          LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;
              final formCard = _buildSubmitCard();
              final historyCard = _buildTicketsCard(myTickets);

              return isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 380, child: formCard),
                        const SizedBox(width: 24),
                        Expanded(child: historyCard),
                      ],
                    )
                  : Column(
                      children: [
                        formCard,
                        const SizedBox(height: 20),
                        historyCard,
                      ],
                    );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSubmitCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.support_agent_outlined,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 8),
                  Text('Submit a Concern',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Concern Type *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _concernType,
                items: const [
                  DropdownMenuItem(value: 'Inquiry', child: Text('Inquiry')),
                  DropdownMenuItem(value: 'Complaint', child: Text('Complaint')),
                  DropdownMenuItem(value: 'Feedback', child: Text('Feedback')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _concernType = val);
                },
              ),
              const SizedBox(height: 14),
              const Text('Contact Number *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _contactCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(hintText: '0917-123-4567'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter contact number' : null,
              ),
              const SizedBox(height: 14),
              const Text('Message / Details *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _descCtrl,
                maxLines: 4,
                decoration: const InputDecoration(
                    hintText: 'Describe your question, pickup concern, or feedback...'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter message details' : null,
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _submitConcern,
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('Submit Message'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTicketsCard(List<CustomerTicket> tickets) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('My Submitted Tickets (${tickets.length})',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Divider(),
            if (tickets.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'You have not submitted any inquiries or concerns yet.',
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
                itemCount: tickets.length,
                separatorBuilder: (_, __) => const Divider(height: 20),
                itemBuilder: (context, index) {
                  final t = tickets[index];
                  final isResolved = t.status == TicketStatus.resolved ||
                      t.status == TicketStatus.closed;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.concernType,
                              style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primaryDark),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isResolved
                                  ? AppColors.successLight
                                  : AppColors.warningLight,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              t.status.label,
                              style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isResolved
                                      ? AppColors.success
                                      : AppColors.warning),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(t.description,
                          style: const TextStyle(
                              fontSize: 13, color: AppColors.textPrimary)),
                      if (t.resolutionNotes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.successLight.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            'Staff Reply: ${t.resolutionNotes}',
                            style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w500),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Text(
                        'Submitted ${Formatters.dateTime(t.date)}',
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
