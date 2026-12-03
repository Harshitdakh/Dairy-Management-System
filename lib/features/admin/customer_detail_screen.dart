import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/collection_entry.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../services/whatsapp_share_service.dart';

class CustomerDetailScreen extends ConsumerWidget {
  final String customerId;

  const CustomerDetailScreen({super.key, required this.customerId});

  Future<void> _callPhone(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<void> _openWhatsApp(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    String? normalized;
    try {
      normalized = WhatsappShareService.sanitizeIndianPhone(phone.trim());
    } on FormatException {
      final digits = phone.replaceAll(RegExp(r'\D'), '');
      if (digits.isNotEmpty) {
        normalized = digits;
      }
    }
    if (normalized == null || normalized.isEmpty) return;
    final uri = Uri.parse('https://wa.me/$normalized');
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customerAsync = ref.watch(customerByIdProvider(customerId));
    final billsAsync = ref.watch(customerBillsProvider(customerId));
    final collectionsAsync = ref.watch(customerCollectionsProvider(customerId));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppTheme.textPrimary,
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Customer Details',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Edit Customer',
              onPressed: () =>
                  context.push('/admin/edit-customer?customerId=$customerId'),
              icon: const Icon(Icons.edit_rounded, color: AppTheme.primary),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(customerByIdProvider(customerId));
            ref.invalidate(customerBillsProvider(customerId));
            ref.invalidate(customerCollectionsProvider(customerId));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                customerAsync.when(
                  data: (customer) {
                    if (customer == null) {
                      return _BentoContainer(
                        child: Text(
                          'Customer not found',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CustomerHeroCard(
                          customer: customer,
                          onCall: () => _callPhone(customer.phone),
                          onWhatsApp: () => _openWhatsApp(customer.phone),
                          onEdit: () => context.push(
                            '/admin/edit-customer?customerId=$customerId',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _MilkSubscriptionBento(customer: customer),
                        const SizedBox(height: 16),
                        _QuickActionStrip(
                          customerId: customerId,
                          customer: customer,
                        ),
                      ],
                    );
                  },
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error: $error'),
                  ),
                ),
                const SizedBox(height: 16),

                // Billing Summary Bento
                billsAsync.when(
                  data: (bills) => _BillingSummaryBento(bills: bills),
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error loading bills: $error'),
                  ),
                ),
                const SizedBox(height: 16),

                // Payment History Bento
                collectionsAsync.when(
                  data: (collections) =>
                      _PaymentHistoryBento(payments: collections),
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error loading payments: $error'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BentoContainer extends StatelessWidget {
  final Widget child;
  const _BentoContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class _CustomerHeroCard extends StatelessWidget {
  final Customer customer;
  final VoidCallback onCall;
  final VoidCallback onWhatsApp;
  final VoidCallback onEdit;

  const _CustomerHeroCard({
    required this.customer,
    required this.onCall,
    required this.onWhatsApp,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final name = (customer.fullName?.trim().isNotEmpty == true)
        ? customer.fullName!.trim()
        : 'Unknown Customer';
    final initial = name[0].toUpperCase();
    final status = customer.status.toLowerCase();
    final statusColor = status == 'active'
        ? AppTheme.delivered
        : status == 'paused'
            ? AppTheme.warning
            : AppTheme.error;
    final statusBg = status == 'active'
        ? AppTheme.deliveredBg
        : status == 'paused'
            ? AppTheme.cowMilkBg
            : AppTheme.skippedBg;

    final milkColor = customer.milkType.toLowerCase() == 'mixed'
        ? AppTheme.primary
        : AppTheme.getMilkColor(customer.milkType);
    final milkBg = customer.milkType.toLowerCase() == 'mixed'
        ? AppTheme.primaryLight
        : AppTheme.getMilkBgColor(customer.milkType);

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: milkBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: GoogleFonts.workSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: milkColor,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color: statusColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 14),
          _MetaRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: customer.phone ?? 'N/A',
          ),
          if (customer.location != null && customer.location!.trim().isNotEmpty)
            _MetaRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: customer.location!,
            ),
          _MetaRow(
            icon: Icons.two_wheeler_outlined,
            label: 'Assigned Seller',
            value: customer.sellerName ?? 'Unassigned',
          ),
          if (customer.createdAt != null)
            _MetaRow(
              icon: Icons.calendar_today_outlined,
              label: 'Joined',
              value: DateFormat('MMM d, y').format(customer.createdAt!),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionPill(
                icon: Icons.call_rounded,
                label: 'Call',
                color: AppTheme.primary,
                bg: AppTheme.primaryLight,
                onTap: onCall,
              ),
              _ActionPill(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'WhatsApp',
                color: AppTheme.delivered,
                bg: AppTheme.deliveredBg,
                onTap: onWhatsApp,
              ),
              _ActionPill(
                icon: Icons.edit_outlined,
                label: 'Edit',
                color: AppTheme.charcoal,
                bg: const Color(0xFFEEF0F4),
                onTap: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MilkSubscriptionBento extends StatelessWidget {
  final Customer customer;

  const _MilkSubscriptionBento({required this.customer});

  @override
  Widget build(BuildContext context) {
    final milkLower = customer.milkType.toLowerCase();
    final milkColor = milkLower == 'mixed'
        ? AppTheme.primary
        : AppTheme.getMilkColor(customer.milkType);
    final milkBg = milkLower == 'mixed'
        ? AppTheme.primaryLight
        : AppTheme.getMilkBgColor(customer.milkType);
    final formattedQty = MilkUtils.formatQuantity(
      customer.dailyQuantityLiters,
      customer.dailyQuantityMl,
    );
    final estimatedMonthly =
        customer.totalDailyLiters * 30 * customer.ratePerLiter;

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Milk Subscription',
                  style: GoogleFonts.workSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: milkBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  customer.milkType.toUpperCase(),
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: milkColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _MetaRow(
            icon: Icons.water_drop_outlined,
            label: 'Daily Quantity',
            value:
                '$formattedQty (${customer.totalDailyLiters.toStringAsFixed(2)} L/day)',
          ),
          _MetaRow(
            icon: Icons.currency_rupee_rounded,
            label: 'Rate',
            value: '₹${customer.ratePerLiter}/L',
          ),
          _MetaRow(
            icon: Icons.wb_sunny_outlined,
            label: 'Delivery Shift',
            value: customer.deliveryShift[0].toUpperCase() +
                customer.deliveryShift.substring(1),
          ),
          _MetaRow(
            icon: Icons.alt_route_rounded,
            label: 'Route & Stop',
            value:
                '${customer.routeName ?? 'Unassigned'} • Stop #${customer.deliverySequence}',
          ),
          _MetaRow(
            icon: Icons.calculate_outlined,
            label: 'Est. Monthly Spend',
            value: '₹${estimatedMonthly.toStringAsFixed(0)}',
            valueColor: AppTheme.primary,
          ),
        ],
      ),
    );
  }
}

class _QuickActionStrip extends StatelessWidget {
  final String customerId;
  final Customer customer;

  const _QuickActionStrip({
    required this.customerId,
    required this.customer,
  });

  @override
  Widget build(BuildContext context) {
    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Quick Actions',
            style: GoogleFonts.workSans(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuickActionButton(
                icon: Icons.calendar_month_rounded,
                label: 'View Monthly Calendar',
                onTap: () =>
                    context.push('/calendar?customerId=$customerId'),
              ),
              _QuickActionButton(
                icon: Icons.payments_outlined,
                label: 'Collect Payment',
                onTap: () => context.push('/reports/collections'),
              ),
              _QuickActionButton(
                icon: Icons.add_circle_outline_rounded,
                label: 'Record Sale',
                onTap: () {
                  final name = Uri.encodeComponent(customer.fullName ?? '');
                  final type = Uri.encodeComponent(customer.milkType);
                  final seller = Uri.encodeComponent(customer.sellerId ?? '');
                  context.push(
                    '/seller/record-sale?customerId=$customerId&customerName=$name&milkType=$type&rate=${customer.ratePerLiter}&sellerId=$seller',
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BillingSummaryBento extends StatelessWidget {
  final List<CustomerBill> bills;

  const _BillingSummaryBento({required this.bills});

  @override
  Widget build(BuildContext context) {
    double totalAmount = 0;
    double paidAmount = 0;
    double pendingAmount = 0;

    for (final bill in bills) {
      totalAmount += bill.totalAmount.toDouble();
      paidAmount += bill.paidAmount.toDouble();
      pendingAmount += bill.pendingAmount.toDouble();
    }

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Billing Summary',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  label: 'Total Billed',
                  value: '₹${totalAmount.toStringAsFixed(0)}',
                  color: AppTheme.charcoal,
                  bg: AppTheme.background,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: 'Paid',
                  value: '₹${paidAmount.toStringAsFixed(0)}',
                  color: AppTheme.delivered,
                  bg: AppTheme.deliveredBg,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MetricTile(
                  label: 'Pending',
                  value: '₹${pendingAmount.toStringAsFixed(0)}',
                  color: AppTheme.cowMilk,
                  bg: AppTheme.cowMilkBg,
                ),
              ),
            ],
          ),
          if (bills.isEmpty) ...[
            const SizedBox(height: 14),
            Text(
              'No bills generated yet',
              style: GoogleFonts.workSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ] else ...[
            const SizedBox(height: 16),
            Text(
              'Recent Bills',
              style: GoogleFonts.workSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            ...bills.take(5).map((bill) {
              final statusColor = bill.status == 'paid'
                  ? AppTheme.delivered
                  : bill.status == 'partial'
                      ? AppTheme.warning
                      : AppTheme.error;
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        bill.status == 'paid'
                            ? Icons.check_circle_outline_rounded
                            : Icons.receipt_long_rounded,
                        color: statusColor,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('MMMM y').format(bill.billMonth),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.onSurface,
                            ),
                          ),
                          Text(
                            bill.status.toUpperCase(),
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: statusColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${bill.totalAmount.toStringAsFixed(0)}',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.onSurface,
                          ),
                        ),
                        Text(
                          'Due: ₹${bill.pendingAmount.toStringAsFixed(0)}',
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}

class _PaymentHistoryBento extends StatelessWidget {
  final List<CollectionEntry> payments;

  const _PaymentHistoryBento({required this.payments});

  @override
  Widget build(BuildContext context) {
    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment History',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          if (payments.isEmpty)
            Text(
              'No payments recorded',
              style: GoogleFonts.workSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            )
          else
            ...payments.take(10).map((payment) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.deliveredBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: AppTheme.delivered,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₹${payment.amountPaid.toStringAsFixed(2)}',
                            style: GoogleFonts.workSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.onSurface,
                            ),
                          ),
                          Text(
                            '${DateFormat('MMM d, y').format(payment.paidOn)} • ${payment.paymentMode.toUpperCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      DateFormat('MMM y').format(payment.billMonth),
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? AppTheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: AppTheme.primary),
      label: Text(
        label,
        style: GoogleFonts.workSans(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: AppTheme.onSurface,
        ),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: AppTheme.border),
        backgroundColor: AppTheme.background,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _MetricTile({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
