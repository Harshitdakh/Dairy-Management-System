import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/collection_entry.dart';
import '../../models/milk_sale.dart';
import '../../models/seller.dart';
import '../../providers/auth_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/billing_provider.dart';

class AdminAnalyticsScreen extends ConsumerStatefulWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  ConsumerState<AdminAnalyticsScreen> createState() =>
      _AdminAnalyticsScreenState();
}

class _AdminAnalyticsScreenState extends ConsumerState<AdminAnalyticsScreen> {
  Map<String, double> _verifiedCashBySeller = {};

  @override
  void initState() {
    super.initState();
    _loadVerifiedHandovers();
  }

  Future<void> _loadVerifiedHandovers() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final suffix = '_${DateFormat('yyyy-MM-dd').format(DateTime.now())}';
      const prefix = 'cash_handover_verified_';
      final loaded = <String, double>{};
      for (final key in prefs.getKeys()) {
        if (key.startsWith(prefix) && key.endsWith(suffix)) {
          final sellerId =
              key.substring(prefix.length, key.length - suffix.length);
          final val = prefs.getDouble(key);
          if (val != null) {
            loaded[sellerId] = val;
          }
        }
      }
      if (mounted) {
        setState(() {
          _verifiedCashBySeller = loaded;
        });
      }
    } catch (_) {}
  }

  Future<void> _verifyCashHandover(
    Seller seller,
    double partnerCash,
    NumberFormat currencyFormatter,
  ) async {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final key = 'cash_handover_verified_${seller.id}_$todayStr';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(key, partnerCash);
    if (mounted) {
      setState(() {
        _verifiedCashBySeller[seller.id] = partnerCash;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cash handover verified for ${seller.fullName ?? "seller"} (${currencyFormatter.format(partnerCash)})!',
          ),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final salesAsync = ref.watch(allSalesProvider);
    final sellersAsync = ref.watch(allSellersProvider);
    final currentAdminId = ref.watch(profileProvider).valueOrNull?.id;
    final collectionSummary = ref.watch(collectionSummaryProvider(currentMonth));
    final collectionsAsync = ref.watch(collectionsProvider(currentMonth));

    // Real financial summary values
    final totalIncome = collectionSummary.valueOrNull?['total'] ?? 0.0;
    final pendingDues = collectionSummary.valueOrNull?['pending'] ?? 0.0;
    final paidAmount = collectionSummary.valueOrNull?['paid'] ?? 0.0;
    final realizedPct = totalIncome > 0 ? ((paidAmount / totalIncome) * 100).toInt() : 0;

    // Settled collections split
    final collections = collectionsAsync.valueOrNull ?? <CollectionEntry>[];
    double upiTotal = 0.0;
    double cashTotal = 0.0;
    for (final c in collections) {
      if (c.paymentMode.toLowerCase() == 'upi') {
        upiTotal += c.amountPaid.toDouble();
      } else {
        cashTotal += c.amountPaid.toDouble();
      }
    }
    final settledTotal = upiTotal + cashTotal;
    final upiPct = settledTotal > 0 ? ((upiTotal / settledTotal) * 100).round() : 0;
    final cashPct = settledTotal > 0 ? (100 - upiPct) : 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Financial Ledger & Khata',
                style: GoogleFonts.workSans(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Depot Revenue, Collections & Route Settlements',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // ── Section 1: Total Invoiced & Collections (Cash vs UPI) ──
              _buildMacroFinancialBento(
                totalIncome: totalIncome,
                pendingDues: pendingDues,
                paidAmount: paidAmount,
                realizedPct: realizedPct,
                settledTotal: settledTotal,
                upiTotal: upiTotal,
                cashTotal: cashTotal,
                upiPct: upiPct,
                cashPct: cashPct,
                context: context,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/reports/collections'),
                      icon: const Icon(Icons.payments_outlined, size: 17),
                      label: const Text('Collections Hub'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        side: BorderSide(
                            color: AppTheme.primary.withValues(alpha: 0.4)),
                        backgroundColor: AppTheme.primaryLight,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/reports/monthly-income'),
                      icon: const Icon(Icons.receipt_long_outlined, size: 17),
                      label: const Text('Monthly Invoices'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.border),
                        backgroundColor: AppTheme.surface,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Section 2: Rider & Owner Sales Breakdown (विक्रेता / राइडर विवरण) ──
              _buildRiderAndOwnerSalesBreakdown(
                salesAsync: salesAsync,
                sellersAsync: sellersAsync,
                currentAdminId: currentAdminId,
                collections: collections,
                context: context,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMacroFinancialBento({
    required double totalIncome,
    required double pendingDues,
    required double paidAmount,
    required int realizedPct,
    required double settledTotal,
    required double upiTotal,
    required double cashTotal,
    required int upiPct,
    required int cashPct,
    required BuildContext context,
  }) {
    final currencyFormatter =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    final realizedRatio =
        totalIncome > 0 ? (paidAmount / totalIncome).clamp(0.0, 1.0) : 0.0;

    return Column(
      children: [
        // Gross Invoiced Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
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
                    'Gross Invoiced (Current Month)',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.deliveredBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$realizedPct% Realized',
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.delivered,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                currencyFormatter.format(totalIncome),
                style: GoogleFonts.workSans(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: realizedRatio,
                  minHeight: 8,
                  backgroundColor: AppTheme.background,
                  color: AppTheme.delivered,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Split Row: Settled Collections split & Outstanding Khata Dues
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Settled Collections split
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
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
                          'Settled Collections',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          currencyFormatter.format(settledTotal),
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.cyan,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'UPI: ${currencyFormatter.format(upiTotal)} ($upiPct%)',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.cyan,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppTheme.amber,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Cash: ${currencyFormatter.format(cashTotal)} ($cashPct%)',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amber,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: settledTotal > 0
                          ? Row(
                              children: [
                                Expanded(
                                  flex: upiPct > 0 ? upiPct : 1,
                                  child: Container(height: 6, color: AppTheme.cyan),
                                ),
                                const SizedBox(width: 2),
                                Expanded(
                                  flex: cashPct > 0 ? cashPct : 1,
                                  child: Container(height: 6, color: AppTheme.amber),
                                ),
                              ],
                            )
                          : Container(height: 6, color: AppTheme.background),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Outstanding Khata Dues Alert
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.skippedBg.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.error.withValues(alpha: 0.3)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 14, color: AppTheme.error),
                        const SizedBox(width: 4),
                        Text(
                          'Khata Dues',
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.error,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      currencyFormatter.format(pendingDues),
                      style: GoogleFonts.workSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.error,
                      ),
                    ),
                    const SizedBox(height: 8),
                    InkWell(
                      onTap: () => context.push('/reports/collections'),
                      child: Row(
                        children: [
                          Text(
                            'Collect Dues',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.error,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                          const SizedBox(width: 2),
                          const Icon(Icons.arrow_forward_rounded, size: 12, color: AppTheme.error),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRiderAndOwnerSalesBreakdown({
    required AsyncValue<List<MilkSale>> salesAsync,
    required AsyncValue<List<Seller>> sellersAsync,
    required String? currentAdminId,
    required List<CollectionEntry> collections,
    required BuildContext context,
  }) {
    final currencyFormatter =
        NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

    final sales = salesAsync.valueOrNull ?? <MilkSale>[];
    final sellers = sellersAsync.valueOrNull ?? <Seller>[];
    final ownerSellerIds = sellers
        .where((s) => currentAdminId != null && s.userId == currentAdminId)
        .map((s) => s.id)
        .toSet();
    final hiredSellers = sellers
        .where((s) => currentAdminId == null || s.userId != currentAdminId)
        .toList();
    final hiredSellerIds = hiredSellers.map((s) => s.id).toSet();

    // 1. Owner / Admin Solo Deliveries
    final ownerSales = sales
        .where((s) =>
            ownerSellerIds.contains(s.sellerId) ||
            !hiredSellerIds.contains(s.sellerId))
        .toList();
    final ownerDeliveredLiters =
        ownerSales.fold(0.0, (sum, s) => sum + s.totalLiters);
    final ownerCollections = collections
        .where((c) =>
            ownerSellerIds.contains(c.sellerId) ||
            !hiredSellerIds.contains(c.sellerId))
        .toList();
    final ownerCash = ownerCollections
        .where((c) => c.paymentMode.toLowerCase() != 'upi')
        .fold(0.0, (sum, c) => sum + c.amountPaid.toDouble());
    final ownerUpi = ownerCollections
        .where((c) => c.paymentMode.toLowerCase() == 'upi')
        .fold(0.0, (sum, c) => sum + c.amountPaid.toDouble());
    final ownerTotalEarned = ownerSales.fold(0.0, (sum, s) => sum + s.totalAmount.toDouble()) > 0
        ? ownerSales.fold(0.0, (sum, s) => sum + s.totalAmount.toDouble())
        : (ownerCash + ownerUpi);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rider & Owner Sales Breakdown',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'विक्रेता / राइडर विवरण • Delivery & Collection Audit',
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // a) Owner / Admin Solo Deliveries Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('👑', style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Owner / Admin Solo Deliveries (मालिक स्वयं)',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Depot Direct Deliveries & Solo Runs',
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Admin Direct',
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: AppTheme.divider),
              const SizedBox(height: 10),
              if (ownerDeliveredLiters == 0 && ownerTotalEarned == 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      const Icon(Icons.info_outline,
                          size: 16, color: AppTheme.textSecondary),
                      const SizedBox(width: 6),
                      Text(
                        '0.0 L • ₹0.00 (No solo runs recorded for this period)',
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _auditMetric('Delivered Volume',
                              '${ownerDeliveredLiters.toStringAsFixed(1)} L', AppTheme.primary),
                        ),
                        Expanded(
                          child: _auditMetric('Cash Collected',
                              currencyFormatter.format(ownerCash), AppTheme.amber),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _auditMetric('UPI Received',
                              currencyFormatter.format(ownerUpi), AppTheme.cyan),
                        ),
                        Expanded(
                          child: _auditMetric('Total Earned',
                              currencyFormatter.format(ownerTotalEarned), AppTheme.delivered),
                        ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // b) Hired Delivery Partners Audit
        Text(
          'Hired Delivery Partners Audit (डिलीवरी पार्टनर्स ऑडिट)',
          style: GoogleFonts.workSans(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),

        sellersAsync.when(
          data: (sellerList) {
            final filteredHiredSellers = sellerList
                .where((s) => currentAdminId == null || s.userId != currentAdminId)
                .toList();
            if (filteredHiredSellers.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Center(
                  child: Column(
                    children: [
                      const Icon(Icons.directions_bike_outlined,
                          size: 36, color: AppTheme.textSecondary),
                      const SizedBox(height: 8),
                      Text(
                        'No delivery partners hired yet',
                        style: GoogleFonts.workSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/admin/sellers'),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Manage Delivery Partners'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.primary,
                          side: const BorderSide(color: AppTheme.primary),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: filteredHiredSellers.map((seller) {
                final partnerSales =
                    sales.where((s) => s.sellerId == seller.id).toList();
                final partnerDeliveredLiters = partnerSales.fold(
                    0.0, (sum, s) => sum + s.totalLiters);
                final partnerCollections =
                    collections.where((c) => c.sellerId == seller.id).toList();
                final partnerCash = partnerCollections
                    .where((c) => c.paymentMode.toLowerCase() != 'upi')
                    .fold(0.0, (sum, c) => sum + c.amountPaid.toDouble());
                final partnerUpi = partnerCollections
                    .where((c) => c.paymentMode.toLowerCase() == 'upi')
                    .fold(0.0, (sum, c) => sum + c.amountPaid.toDouble());
                final verifiedAmount = _verifiedCashBySeller[seller.id];
                final isHandoverVerified =
                    partnerCash > 0 && (verifiedAmount ?? 0) >= partnerCash;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.03),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppTheme.primaryLight,
                            child: Text(
                              (seller.fullName ?? 'R')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: GoogleFonts.workSans(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  seller.fullName ?? 'Delivery Partner',
                                  style: GoogleFonts.workSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${seller.phone ?? "No phone"} • ${seller.routeName}',
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.deliveredBg,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Active / On-Duty',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.delivered,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1, color: AppTheme.divider),
                      const SizedBox(height: 10),
                      Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _auditMetric(
                                    'Assigned Milk',
                                    MilkUtils.formatQuantity(
                                        seller.assignedMilkLiters,
                                        seller.assignedMilkMl),
                                    AppTheme.textPrimary),
                              ),
                              Expanded(
                                child: _auditMetric('Delivered Volume',
                                    '${partnerDeliveredLiters.toStringAsFixed(1)} L', AppTheme.primary),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: _auditMetric('Cash Collected',
                                    currencyFormatter.format(partnerCash), AppTheme.amber),
                              ),
                              Expanded(
                                child: _auditMetric('UPI Received',
                                    currencyFormatter.format(partnerUpi), AppTheme.cyan),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (isHandoverVerified)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: AppTheme.deliveredBg,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: AppTheme.delivered.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.verified_rounded,
                                size: 16,
                                color: AppTheme.delivered,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Handover Verified ✓ (${currencyFormatter.format(verifiedAmount)})',
                                style: GoogleFonts.workSans(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.delivered,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: partnerCash <= 0
                                ? null
                                : () => _verifyCashHandover(
                                      seller,
                                      partnerCash,
                                      currencyFormatter,
                                    ),
                            icon: const Icon(Icons.check_circle_outline, size: 16),
                            label: const Text('Verify Cash Handover / रोकड़ मिलान'),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppTheme.primary,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error loading sellers: $e'),
        ),
      ],
    );
  }

  Widget _auditMetric(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.workSans(fontSize: 10, color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: GoogleFonts.workSans(
              fontSize: 13, fontWeight: FontWeight.w800, color: color),
        ),
      ],
    );
  }
}
