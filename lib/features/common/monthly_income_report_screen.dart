import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/collection_entry.dart';
import '../../models/customer_bill.dart';
import '../../providers/auth_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../payment/upi_qr_dialog.dart';

class MonthlyIncomeReportScreen extends ConsumerStatefulWidget {
  const MonthlyIncomeReportScreen({super.key});

  @override
  ConsumerState<MonthlyIncomeReportScreen> createState() =>
      _MonthlyIncomeReportScreenState();
}

class _MonthlyIncomeReportScreenState
    extends ConsumerState<MonthlyIncomeReportScreen> {
  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month);
  String _selectedStatus = 'all';
  bool _isPaying = false;

  void _prevMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  void _invalidateAll(BillQuery query) {
    ref.invalidate(monthlyBillsProvider(query));
    ref.invalidate(
      monthlyBillsProvider(BillQuery(month: _selectedMonth, status: 'all')),
    );
    ref.invalidate(collectionSummaryProvider(_selectedMonth));
    ref.invalidate(collectionsProvider(_selectedMonth));
  }

  @override
  Widget build(BuildContext context) {
    final query = BillQuery(month: _selectedMonth, status: _selectedStatus);
    final allBillsQuery = BillQuery(month: _selectedMonth, status: 'all');
    final billsAsync = ref.watch(monthlyBillsProvider(query));
    final allBillsForMonth =
        ref.watch(monthlyBillsProvider(allBillsQuery)).valueOrNull ??
            const <CustomerBill>[];
    final summaryAsync = ref.watch(collectionSummaryProvider(_selectedMonth));
    final collectionsAsync = ref.watch(collectionsProvider(_selectedMonth));
    final profile = ref.watch(profileProvider).valueOrNull;
    final isCustomer = profile?.role == 'customer';
    final currentCustomer =
        isCustomer ? ref.watch(currentCustomerProvider).valueOrNull : null;
    final upiConfig = ref.watch(ownerUpiConfigProvider).valueOrNull ??
        (vpa: 'milkhub@upi', qrImageUrl: null);

    double totalDeliveredLiters = 0;
    for (final b in allBillsForMonth) {
      totalDeliveredLiters += b.totalQuantityLiters.toDouble();
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Invoices & Billing',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'भुगतान इतिहास • Monthly Statements',
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => _invalidateAll(query),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            _buildMonthSwitcher(),
            const SizedBox(height: 12),

            // Active Ledger Hero Banner
            _buildHeroLedgerBanner(
              summaryAsync.valueOrNull,
              totalDeliveredLiters: totalDeliveredLiters,
            ),
            const SizedBox(height: 14),

            // Stitch Segment Filter Pills
            _buildSegmentFilterPills(),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Monthly Invoices',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.workSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            if (billsAsync.isLoading && billsAsync.valueOrNull == null)
              _emptyState('Loading monthly report...')
            else if ((billsAsync.valueOrNull ?? const []).isEmpty)
              _emptyState('No billing data for selected month')
            else
              Column(
                children: (billsAsync.valueOrNull ?? const [])
                    .map(
                      (bill) => _buildInvoiceCard(
                        context: context,
                        bill: bill,
                        query: query,
                        isCustomer: isCustomer,
                        ratePerLiter: currentCustomer != null &&
                                currentCustomer.ratePerLiter > 0
                            ? currentCustomer.ratePerLiter.toDouble()
                            : null,
                        upiConfig: upiConfig,
                      ),
                    )
                    .toList(),
              ),

            const SizedBox(height: 20),
            Text(
              'Settled Payments',
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            collectionsAsync.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return _emptyState('No settled payments for this month');
                }
                return Column(
                  children: rows.map((row) => _buildPaymentTile(row)).toList(),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => _emptyState('Failed to load payments: $e'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthSwitcher() {
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            onPressed: _prevMonth,
            icon: const Icon(Icons.chevron_left_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          Flexible(
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: [
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: GoogleFonts.workSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (isCurrentMonth)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    child: Text(
                      'Current',
                      style: GoogleFonts.workSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          IconButton(
            onPressed: _nextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
            style: IconButton.styleFrom(
              backgroundColor: AppTheme.background,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroLedgerBanner(
    Map<String, double>? summary, {
    required double totalDeliveredLiters,
  }) {
    final total = summary?['total'] ?? 0.0;
    final paid = summary?['paid'] ?? 0.0;
    final pending = summary?['pending'] ?? 0.0;
    final allCleared = pending <= 0;
    final progress = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ACTIVE LEDGER BALANCE',
                      style: GoogleFonts.workSans(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₹${pending.toStringAsFixed(2)}',
                      style: GoogleFonts.workSans(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color:
                            allCleared ? AppTheme.delivered : AppTheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color:
                      allCleared ? AppTheme.deliveredBg : AppTheme.cowMilkBg,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      allCleared
                          ? Icons.check_circle_rounded
                          : Icons.schedule_rounded,
                      size: 14,
                      color: allCleared ? AppTheme.delivered : AppTheme.amber,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      allCleared ? 'All Cleared' : 'Dues Pending',
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color:
                            allCleared ? AppTheme.delivered : AppTheme.amber,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              _bentoStat('Total Billed', '₹${total.toStringAsFixed(0)}'),
              const SizedBox(width: 8),
              _bentoStat(
                'Total Paid',
                '₹${paid.toStringAsFixed(0)}',
                color: AppTheme.delivered,
              ),
              const SizedBox(width: 8),
              _bentoStat(
                'Delivered Vol',
                '${totalDeliveredLiters.toStringAsFixed(1)} L',
                color: AppTheme.amber,
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppTheme.background,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.delivered),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bentoStat(String label, String value, {Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 10.5,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: color ?? AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentFilterPills() {
    const filters = [
      ('all', 'All'),
      ('pending', 'Pending'),
      ('partial', 'Partial'),
      ('paid', 'Paid'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((item) {
          final isSelected = _selectedStatus == item.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(item.$2),
              selected: isSelected,
              selectedColor: AppTheme.charcoal,
              backgroundColor: AppTheme.surface,
              labelStyle: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isSelected ? Colors.white : AppTheme.textSecondary,
              ),
              side: BorderSide(
                color: isSelected ? AppTheme.charcoal : AppTheme.border,
              ),
              onSelected: (_) => setState(() => _selectedStatus = item.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildInvoiceCard({
    required BuildContext context,
    required CustomerBill bill,
    required BillQuery query,
    required bool isCustomer,
    required double? ratePerLiter,
    required OwnerUpiConfig upiConfig,
  }) {
    final pending = bill.pendingAmount.toDouble();
    final canCustomerPay = isCustomer && bill.status != 'paid' && pending > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: AppTheme.cowMilkBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 20,
                  color: AppTheme.amber,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.customerName ?? 'Customer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      '${DateFormat('MMM yyyy').format(bill.billMonth)} • ${bill.totalQuantityLiters.toStringAsFixed(1)} L',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _statusChip(bill.status),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _metric('Amount', '₹${bill.totalAmount.toStringAsFixed(0)}'),
                _metric(
                  'Paid',
                  '₹${bill.paidAmount.toStringAsFixed(0)}',
                  color: AppTheme.delivered,
                ),
                _metric(
                  'Pending',
                  '₹${pending.toStringAsFixed(0)}',
                  color: pending <= 0 ? AppTheme.delivered : AppTheme.error,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (canCustomerPay)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () {
                    UpiQrDialog.show(
                      context: context,
                      bill: bill,
                      sellerUpiId: upiConfig.vpa,
                      customQrImageUrl: upiConfig.qrImageUrl,
                      sellerName: bill.sellerName ?? 'Milk HUB Dairy',
                      customerName: bill.customerName,
                      ratePerLiter: ratePerLiter,
                    );
                  },
                  icon: const Icon(Icons.qr_code_2_rounded, size: 17),
                  label: const Text('UPI QR'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    side: BorderSide(
                        color: AppTheme.primary.withValues(alpha: 0.4)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: _isPaying
                      ? null
                      : () async {
                          setState(() => _isPaying = true);
                          final result = await context.push<bool>(
                            '/payment/fake?customerId=${bill.customerId}'
                            '&billMonth=${DateFormat('yyyy-MM-dd').format(bill.billMonth)}',
                          );
                          if (!context.mounted) return;
                          if (result == true) {
                            _invalidateAll(query);
                          }
                          setState(() => _isPaying = false);
                        },
                  icon: const Icon(Icons.payment, size: 17),
                  label: Text('Pay Now ₹${pending.toStringAsFixed(0)}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            )
          else if (!isCustomer)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/calendar?customerId=${bill.customerId}'),
                  icon: const Icon(Icons.calendar_month_outlined, size: 16),
                  label: const Text('Daily Log'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    side: const BorderSide(color: AppTheme.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => context.push('/reports/collections'),
                  icon: const Icon(Icons.payments_outlined, size: 16),
                  label: const Text('Collect'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: color ?? AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentTile(CollectionEntry row) {
    final mode = row.paymentMode.toUpperCase();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: mode == 'UPI'
                  ? AppTheme.buffaloMilkBg
                  : AppTheme.deliveredBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              mode,
              style: GoogleFonts.workSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: mode == 'UPI' ? AppTheme.cyan : AppTheme.delivered,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.customerName ?? 'Customer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  DateFormat('dd MMM yyyy').format(row.paidOn),
                  style: GoogleFonts.workSans(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '+₹${row.amountPaid.toStringAsFixed(0)}',
            style: GoogleFonts.workSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.delivered,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusChip(String status) {
    Color color;
    switch (status) {
      case 'paid':
        color = AppTheme.success;
        break;
      case 'partial':
        color = AppTheme.amber;
        break;
      default:
        color = AppTheme.error;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        status.toUpperCase(),
        style: GoogleFonts.workSans(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _emptyState(String message) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Center(
        child: Text(
          message,
          style: GoogleFonts.workSans(color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}
