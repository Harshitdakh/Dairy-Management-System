import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/collection_entry.dart';
import '../../models/customer_bill.dart';
import '../../models/milk_sale.dart';
import '../../models/seller.dart';
import '../../providers/billing_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/seller_provider.dart';

class SellerAnalyticsScreen extends ConsumerStatefulWidget {
  const SellerAnalyticsScreen({super.key});

  @override
  ConsumerState<SellerAnalyticsScreen> createState() =>
      _SellerAnalyticsScreenState();
}

class _SellerAnalyticsScreenState extends ConsumerState<SellerAnalyticsScreen> {
  String _selectedPeriod = 'month'; // 'today' | 'week' | 'month'

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<MilkSale> _filterSalesByPeriod(List<MilkSale> sales, DateTime now) {
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = todayStart.subtract(const Duration(days: 6));

    return sales.where((sale) {
      final d = DateTime(
        sale.saleDate.year,
        sale.saleDate.month,
        sale.saleDate.day,
      );
      switch (_selectedPeriod) {
        case 'today':
          return _isSameDay(d, todayStart);
        case 'week':
          return !d.isBefore(weekStart) && !d.isAfter(todayStart);
        case 'month':
        default:
          return sale.saleDate.year == now.year &&
              sale.saleDate.month == now.month;
      }
    }).toList();
  }

  String _periodLabel() {
    switch (_selectedPeriod) {
      case 'today':
        return 'Today';
      case 'week':
        return 'Last 7 Days';
      case 'month':
      default:
        return 'This Month';
    }
  }

  @override
  Widget build(BuildContext context) {
    final sellerAsync = ref.watch(currentSellerProvider);
    final activeSeller = sellerAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(currentSellerProvider);
            if (activeSeller != null) {
              ref.invalidate(salesBySellerProvider(activeSeller.id));
              ref.invalidate(sellerBillsProvider(activeSeller.id));
              ref.invalidate(sellerCollectionsProvider(activeSeller.id));
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Header & Period Pill Switcher ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Earnings & Analytics',
                            style: GoogleFonts.workSans(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            activeSeller?.routeName ?? 'Delivery performance',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/reports/collections'),
                      icon: const Icon(Icons.menu_book_rounded, size: 16),
                      label: Text(
                        'Khata',
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primary,
                        backgroundColor: AppTheme.primaryLight,
                        side: BorderSide(
                          color: AppTheme.primary.withValues(alpha: 0.35),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        minimumSize: const Size(0, 38),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                _buildPeriodSwitcher(),
                const SizedBox(height: 18),

                sellerAsync.when(
                  data: (seller) {
                    if (seller == null) {
                      return Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Center(
                          child: Text(
                            'Seller profile not found.',
                            style: GoogleFonts.workSans(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }
                    return _buildSellerAnalyticsBody(seller);
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (e, _) => Text('Error: $e'),
                ),

                const SizedBox(height: 110),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPeriodSwitcher() {
    final tabs = const [
      (key: 'today', label: 'Today'),
      (key: 'week', label: '7 Days'),
      (key: 'month', label: 'This Month'),
    ];

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: tabs.map((tab) {
          final isSelected = _selectedPeriod == tab.key;
          return Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedPeriod = tab.key),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? AppTheme.charcoal : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSellerAnalyticsBody(Seller seller) {
    final salesAsync = ref.watch(salesBySellerProvider(seller.id));
    final billsAsync = ref.watch(sellerBillsProvider(seller.id));
    final collectionsAsync = ref.watch(sellerCollectionsProvider(seller.id));

    return salesAsync.when(
      data: (sales) {
        final now = DateTime.now();
        final todayStart = DateTime(now.year, now.month, now.day);
        final weekStart = todayStart.subtract(const Duration(days: 6));

        final periodSales = _filterSalesByPeriod(sales, now)
          ..sort((a, b) {
            final cmp = b.saleDate.compareTo(a.saleDate);
            if (cmp != 0) return cmp;
            if (a.createdAt != null && b.createdAt != null) {
              return b.createdAt!.compareTo(a.createdAt!);
            }
            return 0;
          });

        double periodVolume = 0.0;
        double periodRevenue = 0.0;
        double cowLiters = 0.0;
        double buffaloLiters = 0.0;
        double mixedLiters = 0.0;

        for (final sale in periodSales) {
          final liters = sale.totalLiters;
          periodVolume += liters;
          periodRevenue += sale.totalAmount.toDouble();
          final type = sale.milkType.toLowerCase();
          if (type == 'buffalo') {
            buffaloLiters += liters;
          } else if (type == 'mixed') {
            mixedLiters += liters;
          } else {
            cowLiters += liters;
          }
        }

        double todayVolume = 0.0;
        double weekVolume = 0.0;
        double monthVolume = 0.0;
        for (final sale in sales) {
          final d = DateTime(
            sale.saleDate.year,
            sale.saleDate.month,
            sale.saleDate.day,
          );
          final liters = sale.totalLiters;
          if (_isSameDay(d, todayStart)) {
            todayVolume += liters;
          }
          if (!d.isBefore(weekStart) && !d.isAfter(todayStart)) {
            weekVolume += liters;
          }
          if (sale.saleDate.year == now.year &&
              sale.saleDate.month == now.month) {
            monthVolume += liters;
          }
        }

        final bills = billsAsync.valueOrNull ?? const <CustomerBill>[];
        final collections =
            collectionsAsync.valueOrNull ?? const <CollectionEntry>[];

        double billedTotal = 0.0;
        double collectedTotal = 0.0;
        double pendingTotal = 0.0;
        for (final bill in bills) {
          if (bill.billMonth.year == now.year &&
              bill.billMonth.month == now.month) {
            billedTotal += bill.totalAmount.toDouble();
            collectedTotal += bill.paidAmount.toDouble();
            pendingTotal += bill.pendingAmount.toDouble();
          }
        }

        double cashTotal = 0.0;
        double upiTotal = 0.0;
        for (final entry in collections) {
          if (entry.billMonth.year == now.year &&
              entry.billMonth.month == now.month) {
            if (entry.paymentMode.toLowerCase() == 'upi') {
              upiTotal += entry.amountPaid.toDouble();
            } else {
              cashTotal += entry.amountPaid.toDouble();
            }
          }
        }

        final settledTotal = cashTotal + upiTotal;
        final cashPct =
            settledTotal > 0 ? ((cashTotal / settledTotal) * 100).round() : 0;
        final upiPct = settledTotal > 0 ? (100 - cashPct) : 0;
        final realizedRatio = billedTotal > 0
            ? (collectedTotal / billedTotal).clamp(0.0, 1.0)
            : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── 2. Hero Revenue & Collections Bento Card ──
            _buildHeroRevenueCard(
              periodRevenue: periodRevenue,
              dropCount: periodSales.length,
              billedTotal: billedTotal,
              collectedTotal: collectedTotal,
              pendingTotal: pendingTotal,
              cashTotal: cashTotal,
              upiTotal: upiTotal,
              cashPct: cashPct,
              upiPct: upiPct,
              realizedRatio: realizedRatio,
            ),
            const SizedBox(height: 16),

            // ── 3. 2-Column Volume & Variety Split Bento ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildVolumeBreakdownCard(
                    periodVolume: periodVolume,
                    todayVolume: todayVolume,
                    weekVolume: weekVolume,
                    monthVolume: monthVolume,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildVarietySplitCard(
                    cowLiters: cowLiters,
                    buffaloLiters: buffaloLiters,
                    mixedLiters: mixedLiters,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // ── 4. 7-Day Volume Bar Chart ──
            _buildSevenDayBarChartCard(sales, now),
            const SizedBox(height: 16),

            // ── 5. Recent Deliveries List ──
            _buildRecentDeliveriesCard(periodSales),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Text('Error loading analytics: $e'),
    );
  }

  Widget _buildHeroRevenueCard({
    required double periodRevenue,
    required int dropCount,
    required double billedTotal,
    required double collectedTotal,
    required double pendingTotal,
    required double cashTotal,
    required double upiTotal,
    required int cashPct,
    required int upiPct,
    required double realizedRatio,
  }) {
    final currencyFmt = NumberFormat('#,##0');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${_periodLabel().toUpperCase()} REVENUE',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$dropCount ${dropCount == 1 ? 'drop' : 'drops'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '₹${currencyFmt.format(periodRevenue)}',
              style: GoogleFonts.workSans(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Cash vs UPI Split Strip (current month)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.amber,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'Cash $cashPct% (₹${currencyFmt.format(cashTotal)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.cyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          'UPI $upiPct% (₹${currencyFmt.format(upiTotal)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Billed / Collected / Pending Strip (current month)
          Row(
            children: [
              Expanded(
                child: _MiniFinanceStat(
                  label: 'Billed',
                  value: '₹${currencyFmt.format(billedTotal)}',
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniFinanceStat(
                  label: 'Collected',
                  value: '₹${currencyFmt.format(collectedTotal)}',
                  color: AppTheme.delivered,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MiniFinanceStat(
                  label: 'Pending',
                  value: '₹${currencyFmt.format(pendingTotal)}',
                  color: AppTheme.amber,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: realizedRatio,
              minHeight: 7,
              backgroundColor: AppTheme.background,
              color: AppTheme.delivered,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVolumeBreakdownCard({
    required double periodVolume,
    required double todayVolume,
    required double weekVolume,
    required double monthVolume,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VOLUME',
            style: GoogleFonts.workSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${periodVolume.toStringAsFixed(1)} L',
              style: GoogleFonts.workSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 12),
          _BreakdownRow(
            label: 'Today',
            value: '${todayVolume.toStringAsFixed(1)} L',
          ),
          const SizedBox(height: 4),
          _BreakdownRow(
            label: '7 Days',
            value: '${weekVolume.toStringAsFixed(1)} L',
          ),
          const SizedBox(height: 4),
          _BreakdownRow(
            label: 'Month',
            value: '${monthVolume.toStringAsFixed(1)} L',
          ),
        ],
      ),
    );
  }

  Widget _buildVarietySplitCard({
    required double cowLiters,
    required double buffaloLiters,
    required double mixedLiters,
  }) {
    final total = cowLiters + buffaloLiters + mixedLiters;
    final cowFlex = total > 0 ? ((cowLiters / total) * 1000).round() : 0;
    final bufFlex = total > 0 ? ((buffaloLiters / total) * 1000).round() : 0;
    final mixFlex = total > 0 ? ((mixedLiters / total) * 1000).round() : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'VARIETY SPLIT',
            style: GoogleFonts.workSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 10),
          _VarietyDotRow(
            color: AppTheme.cowMilk,
            label: 'Cow',
            value: '${cowLiters.toStringAsFixed(1)} L',
          ),
          const SizedBox(height: 6),
          _VarietyDotRow(
            color: AppTheme.buffaloMilk,
            label: 'Buffalo',
            value: '${buffaloLiters.toStringAsFixed(1)} L',
          ),
          if (mixedLiters > 0) ...[
            const SizedBox(height: 6),
            _VarietyDotRow(
              color: AppTheme.primary,
              label: 'Mixed',
              value: '${mixedLiters.toStringAsFixed(1)} L',
            ),
          ],
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 8,
              child: total <= 0
                  ? Container(color: AppTheme.background)
                  : Row(
                      children: [
                        if (cowFlex > 0)
                          Expanded(
                            flex: cowFlex,
                            child: Container(color: AppTheme.cowMilk),
                          ),
                        if (bufFlex > 0)
                          Expanded(
                            flex: bufFlex,
                            child: Container(color: AppTheme.buffaloMilk),
                          ),
                        if (mixFlex > 0)
                          Expanded(
                            flex: mixFlex,
                            child: Container(color: AppTheme.primary),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSevenDayBarChartCard(List<MilkSale> sales, DateTime now) {
    final days = List.generate(
      7,
      (i) => DateTime(now.year, now.month, now.day - (6 - i)),
    );
    final volumes = <double>[];
    double maxDay = 0.0;

    for (final day in days) {
      double dayTotal = 0.0;
      for (final sale in sales) {
        if (_isSameDay(sale.saleDate, day)) {
          dayTotal += sale.totalLiters;
        }
      }
      volumes.add(dayTotal);
      maxDay = math.max(maxDay, dayTotal);
    }

    final maxY = math.max(5.0, (maxDay * 1.25).ceilToDouble());

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '7-Day Delivery Volume',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Daily liters delivered across all shifts',
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          if (sales.isEmpty)
            SizedBox(
              height: 160,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.bar_chart_rounded,
                      size: 36,
                      color: AppTheme.textMuted,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'No deliveries recorded yet',
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            SizedBox(
              height: 190,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: maxY / 4,
                    getDrawingHorizontalLine: (_) => const FlLine(
                      color: AppTheme.border,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 34,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}L',
                          style: GoogleFonts.workSans(
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              DateFormat('E').format(days[idx]),
                              style: GoogleFonts.workSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(7, (idx) {
                    return BarChartGroupData(
                      x: idx,
                      barRods: [
                        BarChartRodData(
                          toY: volumes[idx],
                          width: 18,
                          color: AppTheme.primary,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6),
                          ),
                          backDrawRodData: BackgroundBarChartRodData(
                            show: true,
                            toY: maxY,
                            color: AppTheme.background,
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentDeliveriesCard(List<MilkSale> periodSales) {
    final recent = periodSales.take(10).toList();
    final dateFmt = DateFormat('dd MMM');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Recent Deliveries',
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
              Flexible(
                child: Text(
                  _periodLabel(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (recent.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'No deliveries in this period',
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: recent.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 16, color: AppTheme.border),
              itemBuilder: (context, index) {
                final sale = recent[index];
                final isBuffalo = sale.milkType.toLowerCase() == 'buffalo';
                final isMixed = sale.milkType.toLowerCase() == 'mixed';
                final badgeColor = isBuffalo
                    ? AppTheme.buffaloMilk
                    : isMixed
                        ? AppTheme.primary
                        : AppTheme.cowMilk;
                final badgeBg = isBuffalo
                    ? AppTheme.buffaloMilkBg
                    : isMixed
                        ? AppTheme.primaryLight
                        : AppTheme.cowMilkBg;

                return Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.water_drop_rounded,
                        size: 18,
                        color: badgeColor,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sale.customerName ?? 'Customer',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${dateFmt.format(sale.saleDate)} • ${sale.shift.toUpperCase()} • ${sale.milkType.toUpperCase()}',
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
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '₹${sale.totalAmount.toStringAsFixed(0)}',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          MilkUtils.formatQuantity(
                            sale.quantityLiters,
                            sale.quantityMl,
                          ),
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _MiniFinanceStat extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MiniFinanceStat({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.workSans(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;

  const _BreakdownRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VarietyDotRow extends StatelessWidget {
  final Color color;
  final String label;
  final String value;

  const _VarietyDotRow({
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
