import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../models/collection_entry.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../models/milk_sale.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../services/whatsapp_share_service.dart';
import '../payment/upi_qr_dialog.dart';

/// Formats the Khata due status badge label for [selectedMonth] relative to
/// the 5th of the following month.
String formatKhataDueBadge({
  required DateTime selectedMonth,
  required bool hasDues,
  DateTime? now,
}) {
  if (!hasDues) return 'All Clear ✓';
  final refNow = now ?? DateTime.now();
  final today = DateTime(refNow.year, refNow.month, refNow.day);
  final dueDate = DateTime(selectedMonth.year, selectedMonth.month + 1, 5);
  if (today.isAfter(dueDate)) {
    return 'Overdue ${today.difference(dueDate).inDays} Days';
  }
  return 'Due by ${DateFormat('dd MMM').format(dueDate)}';
}

class CustomerAnalyticsScreen extends ConsumerStatefulWidget {
  const CustomerAnalyticsScreen({super.key});

  @override
  ConsumerState<CustomerAnalyticsScreen> createState() =>
      _CustomerAnalyticsScreenState();
}

class _CustomerAnalyticsScreenState
    extends ConsumerState<CustomerAnalyticsScreen> {
  late DateTime _selectedMonth;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
  }

  Future<void> _shareKhataOnWhatsapp({
    required Customer customer,
    required double totalLiters,
    required double totalAmount,
    required double paidAmount,
    required double pendingAmount,
    required String monthYear,
    required String upiId,
  }) async {
    final text = WhatsappShareService.formatDairyInvoice(
      dairyName: customer.sellerName ?? 'Milk HUB Dairy',
      customerName: customer.fullName ?? 'Customer',
      monthYear: monthYear,
      totalLiters: totalLiters,
      milkType: customer.milkType.toLowerCase() == 'buffalo'
          ? 'Buffalo Milk (भैंस)'
          : 'Cow Milk (गाय)',
      totalAmount: totalAmount,
      paidAmount: paidAmount,
      pendingAmount: pendingAmount,
      upiId: upiId,
      isHindi: true,
    );

    final phone = customer.phone ?? '';
    final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
    final target = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;
    final encoded = Uri.encodeComponent(text);
    final uri = Uri.parse(target.isNotEmpty
        ? 'https://wa.me/$target?text=$encoded'
        : 'https://wa.me/?text=$encoded');

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openPayDueSheet({
    required Customer customer,
    required CustomerBill? realBill,
    required OwnerUpiConfig upiConfig,
    required double monthLiters,
    required double totalBilled,
    required double totalPaid,
    required double netDue,
  }) {
    final bill = realBill ??
        CustomerBill(
          id: 'bill-${customer.id}-${_selectedMonth.month}',
          customerId: customer.id,
          sellerId: customer.sellerId ?? '',
          billMonth: _selectedMonth,
          totalQuantityLiters: monthLiters,
          totalAmount: totalBilled,
          paidAmount: totalPaid,
          pendingAmount: netDue,
          status: netDue <= 0 ? 'paid' : 'pending',
          customerName: customer.fullName,
          sellerName: customer.sellerName,
        );

    UpiQrDialog.show(
      context: context,
      bill: bill,
      sellerUpiId: upiConfig.vpa,
      customQrImageUrl: upiConfig.qrImageUrl,
      sellerName: bill.sellerName ?? customer.sellerName ?? 'Milk HUB Dairy',
      customerName: bill.customerName ?? customer.fullName,
      ratePerLiter: customer.ratePerLiter > 0
          ? customer.ratePerLiter.toDouble()
          : null,
    );
  }

  void _selectBillingCycle(BuildContext context) async {
    final now = DateTime.now();
    final months = List.generate(6, (i) {
      return DateTime(now.year, now.month - i);
    });

    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Select Billing Cycle',
                style: GoogleFonts.workSans(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              ...months.map((m) {
                final isSelected = m.year == _selectedMonth.year &&
                    m.month == _selectedMonth.month;
                return ListTile(
                  onTap: () => Navigator.of(ctx).pop(m),
                  title: Text(
                    DateFormat('MMMM yyyy').format(m),
                    style: GoogleFonts.workSans(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: isSelected
                          ? AppTheme.primary
                          : AppTheme.textPrimary,
                    ),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: AppTheme.primary)
                      : null,
                );
              }),
            ],
          ),
        ),
      ),
    );

    if (picked != null) {
      setState(() => _selectedMonth = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerAsync = ref.watch(currentCustomerProvider);
    final monthStr = DateFormat('MMMM yyyy').format(_selectedMonth);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Khata & Bills',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'खाता एवं मासिक बिल',
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: customerAsync.when(
          data: (customer) {
            if (customer == null) {
              return Center(
                child: Text(
                  'No customer profile found',
                  style: GoogleFonts.workSans(color: AppTheme.textSecondary),
                ),
              );
            }

            final salesAsync = ref.watch(salesByCustomerProvider(customer.id));
            final collectionsAsync =
                ref.watch(collectionsProvider(_selectedMonth));
            final billsAsync = ref.watch(
              monthlyBillsProvider(
                BillQuery(month: _selectedMonth, status: 'all'),
              ),
            );
            final upiConfig = ref.watch(ownerUpiConfigProvider).valueOrNull ??
                (vpa: 'milkhub@upi', qrImageUrl: null);

            return salesAsync.when(
              data: (sales) {
                final collections = collectionsAsync.valueOrNull ?? const [];
                final customerCollections = collections
                    .where((c) => c.customerId == customer.id)
                    .toList();
                final bills = billsAsync.valueOrNull ?? const <CustomerBill>[];
                final realBill = bills
                    .where((b) => b.customerId == customer.id)
                    .firstOrNull;

                // Filter sales for the selected month
                final monthSales = sales.where((s) {
                  return s.saleDate.year == _selectedMonth.year &&
                      s.saleDate.month == _selectedMonth.month;
                }).toList();

                double monthLiters = 0;
                double calculatedBilled = 0;
                for (final s in monthSales) {
                  monthLiters += s.totalLiters;
                  calculatedBilled += s.totalAmount.toDouble();
                }

                final totals = computeMonthlyKhataTotals(
                  realBill: realBill,
                  calculatedBilled: calculatedBilled,
                  collections: customerCollections,
                  customerId: customer.id,
                );
                final totalBilled = totals.totalBilled;
                final totalPaid = totals.totalPaid;
                final pendingAmount = totals.pendingAmount;

                final bool hasDues = pendingAmount > 0;
                final double advanceFloat =
                    pendingAmount < 0 ? -pendingAmount : 0.0;
                final double netDue = pendingAmount > 0 ? pendingAmount : 0.0;

                return SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── 1. Hero Net Khata Due Banner ──
                      _buildHeroKhataBanner(
                        netDue: netDue,
                        hasDues: hasDues,
                        totalBilled: totalBilled,
                        totalPaid: totalPaid,
                        advanceFloat: advanceFloat,
                        monthLiters: monthLiters,
                        onPayDue: (hasDues && netDue > 0)
                            ? () => _openPayDueSheet(
                                  customer: customer,
                                  realBill: realBill,
                                  upiConfig: upiConfig,
                                  monthLiters: monthLiters,
                                  totalBilled: totalBilled,
                                  totalPaid: totalPaid,
                                  netDue: netDue,
                                )
                            : null,
                      ),
                      const SizedBox(height: 14),

                      // ── 2. Quick Action Strip ──
                      _buildQuickActionStrip(
                        context: context,
                        customer: customer,
                        monthLiters: monthLiters,
                        totalBilled: totalBilled,
                        totalPaid: totalPaid,
                        pendingAmount: pendingAmount,
                        monthStr: monthStr,
                        upiId: upiConfig.vpa,
                      ),
                      const SizedBox(height: 18),

                      // ── 3. 7-Day Consumption Bar Chart (20px Card) ──
                      _buildChartCard(sales),
                      const SizedBox(height: 18),

                      // ── 4. Passbook Audit Trail (Debits & Credits) ──
                      _buildPassbookAuditTrail(
                        sales: monthSales,
                        collections: customerCollections,
                      ),

                      // Clearance Dock Padding
                      const SizedBox(height: 110),
                    ],
                  ),
                );
              },
              loading: () => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: CircularProgressIndicator(color: AppTheme.primary),
                ),
              ),
              error: (e, _) => Center(child: Text('Error: $e')),
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppTheme.primary),
          ),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }

  // ── Hero Net Khata Due Banner ──
  Widget _buildHeroKhataBanner({
    required double netDue,
    required bool hasDues,
    required double totalBilled,
    required double totalPaid,
    required double advanceFloat,
    required double monthLiters,
    VoidCallback? onPayDue,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: hasDues ? const Color(0xFFFFF5F5) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: hasDues
              ? const Color(0xFFFECACA)
              : const Color(0xFFBBF7D0),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: (hasDues ? AppTheme.error : AppTheme.success)
                .withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: Label & Status Pill
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'NET KHATA DUE • कुल बकाया राशि',
                style: GoogleFonts.workSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: hasDues ? const Color(0xFFB91C1C) : const Color(0xFF15803D),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: hasDues ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasDues
                          ? Icons.warning_amber_rounded
                          : Icons.check_circle_rounded,
                      size: 13,
                      color: hasDues ? AppTheme.error : const Color(0xFF16A34A),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      formatKhataDueBadge(
                        selectedMonth: _selectedMonth,
                        hasDues: hasDues,
                      ),
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: hasDues ? AppTheme.error : const Color(0xFF16A34A),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Bold Due Amount
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '₹${netDue.toStringAsFixed(0)}',
                style: GoogleFonts.workSans(
                  fontSize: 34,
                  fontWeight: FontWeight.w900,
                  color: hasDues ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                  letterSpacing: -1,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                hasDues ? 'Payable Due' : 'Zero Balance',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: hasDues ? const Color(0xFFDC2626) : const Color(0xFF16A34A),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3-Grid Metric Strip (Billed, Settled, Advance Float)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: hasDues
                    ? const Color(0xFFFEE2E2)
                    : const Color(0xFFDCFCE7),
              ),
            ),
            child: Row(
              children: [
                // Col 1: Billed
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Billed',
                        style: GoogleFonts.workSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${totalBilled.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 28, color: AppTheme.divider),
                const SizedBox(width: 10),

                // Col 2: Settled
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Settled',
                        style: GoogleFonts.workSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${totalPaid.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 28, color: AppTheme.divider),
                const SizedBox(width: 10),

                // Col 3: Advance Float
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Advance Float',
                        style: GoogleFonts.workSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${advanceFloat.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: advanceFloat > 0
                              ? const Color(0xFF0284C7)
                              : AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (onPayDue != null) ...[
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 46,
              child: FilledButton.icon(
                onPressed: onPayDue,
                icon: const Icon(Icons.bolt_rounded, size: 18),
                label: Text(
                  'Pay Due ₹${netDue.toStringAsFixed(0)} (UPI / QR)',
                  style: GoogleFonts.workSans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Quick Action Strip ──
  Widget _buildQuickActionStrip({
    required BuildContext context,
    required Customer customer,
    required double monthLiters,
    required double totalBilled,
    required double totalPaid,
    required double pendingAmount,
    required String monthStr,
    required String upiId,
  }) {
    return Row(
      children: [
        // WhatsApp Share Button
        Expanded(
          child: InkWell(
            onTap: () => _shareKhataOnWhatsapp(
              customer: customer,
              totalLiters: monthLiters,
              totalAmount: totalBilled,
              paidAmount: totalPaid,
              pendingAmount: pendingAmount,
              monthYear: monthStr,
              upiId: upiId,
            ),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_outline_rounded,
                      size: 16, color: Color(0xFF10B981)),
                  const SizedBox(width: 6),
                  Text(
                    'WhatsApp',
                    style: GoogleFonts.workSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF065F46),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Invoices Navigation Button
        Expanded(
          child: InkWell(
            onTap: () => context.push('/reports/monthly-income'),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFEFF6FF),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFBFDBFE)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.receipt_long_rounded,
                      size: 16, color: Color(0xFF2563EB)),
                  const SizedBox(width: 6),
                  Text(
                    'Invoices',
                    style: GoogleFonts.workSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF1E40AF),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Billing Cycle Selector Chip
        Flexible(
          child: InkWell(
            onTap: () => _selectBillingCycle(context),
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.calendar_today_rounded,
                      size: 14, color: AppTheme.primary),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      monthStr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_drop_down,
                      size: 18, color: AppTheme.textSecondary),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── 7-Day Consumption Bar Chart (20px Card) ──
  Widget _buildChartCard(List<MilkSale> sales) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.025),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '7-Day Consumption Trend',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Daily Liters (L)',
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 190,
            child: _buildChart(sales),
          ),
        ],
      ),
    );
  }

  Widget _buildChart(List<MilkSale> sales) {
    if (sales.isEmpty) {
      return Center(
        child: Text(
          'No consumption data recorded yet',
          style: GoogleFonts.workSans(color: AppTheme.textSecondary),
        ),
      );
    }

    final now = DateTime.now();
    final spots = <FlSpot>[];
    final dayLabels = <String>[];

    for (int i = 6; i >= 0; i--) {
      final date = DateTime(now.year, now.month, now.day - i);
      double dayTotal = 0;
      for (final sale in sales) {
        if (sale.saleDate.year == date.year &&
            sale.saleDate.month == date.month &&
            sale.saleDate.day == date.day) {
          dayTotal += sale.totalLiters;
        }
      }
      spots.add(FlSpot((6 - i).toDouble(), dayTotal));
      dayLabels.add(DateFormat('E').format(date).substring(0, 1));
    }

    return BarChart(
      BarChartData(
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(),
          rightTitles: const AxisTitles(),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (v, _) => Text(
                '${v.toInt()}L',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx >= 0 && idx < dayLabels.length) {
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      dayLabels[idx],
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: idx == 6
                            ? AppTheme.primary
                            : AppTheme.textSecondary,
                      ),
                    ),
                  );
                }
                return const SizedBox();
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1,
          getDrawingHorizontalLine: (_) => const FlLine(
            color: Color(0xFFF3F4F6),
            strokeWidth: 1,
          ),
        ),
        barGroups: spots.map((spot) {
          final isToday = spot.x.toInt() == 6;
          return BarChartGroupData(
            x: spot.x.toInt(),
            barRods: [
              BarChartRodData(
                toY: spot.y,
                color: isToday ? AppTheme.primary : const Color(0xFFFFB899),
                width: 22,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(6),
                  topRight: Radius.circular(6),
                ),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }

  // ── Passbook Audit Trail (Debits & Credits) ──
  Widget _buildPassbookAuditTrail({
    required List<MilkSale> sales,
    required List<CollectionEntry> collections,
  }) {
    // Merge into combined transactions sorted descending
    final transactions = <_AuditTransaction>[];

    for (final s in sales) {
      transactions.add(
        _AuditTransaction(
          date: s.saleDate,
          title: '${s.totalLiters.toStringAsFixed(1)}L ${s.milkType.toLowerCase() == "cow" ? "Cow Milk" : "Buffalo Milk"} Delivered',
          subtitle: 'Daily drop • ${s.shift.toUpperCase()} Shift',
          amount: s.totalAmount.toDouble(),
          isCredit: false, // Debit
        ),
      );
    }

    for (final c in collections) {
      transactions.add(
        _AuditTransaction(
          date: c.paidOn,
          title: 'Payment Received (${c.paymentMode.toUpperCase()})',
          subtitle: c.notes ?? 'Settlement logged by dairy',
          amount: c.amountPaid.toDouble(),
          isCredit: true, // Credit
        ),
      );
    }

    transactions.sort((a, b) => b.date.compareTo(a.date));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'PASSBOOK AUDIT TRAIL',
              style: GoogleFonts.workSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              'खाता बही (Debits & Credits)',
              style: GoogleFonts.workSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: Center(
              child: Text(
                'No passbook transactions for this cycle',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: transactions.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppTheme.divider),
              itemBuilder: (context, index) {
                final tx = transactions[index];
                final dateStr = DateFormat('dd MMM, hh:mm a').format(tx.date);

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: tx.isCredit
                              ? const Color(0xFFECFDF5)
                              : const Color(0xFFFFF1EB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          tx.isCredit
                              ? Icons.arrow_downward_rounded
                              : Icons.water_drop_rounded,
                          size: 18,
                          color: tx.isCredit
                              ? const Color(0xFF10B981)
                              : AppTheme.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tx.title,
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$dateStr • ${tx.subtitle}',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '${tx.isCredit ? "+" : "-"}₹${tx.amount.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: tx.isCredit
                              ? const Color(0xFF10B981)
                              : const Color(0xFFEF4444),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}

class _AuditTransaction {
  final DateTime date;
  final String title;
  final String subtitle;
  final double amount;
  final bool isCredit;

  _AuditTransaction({
    required this.date,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isCredit,
  });
}
