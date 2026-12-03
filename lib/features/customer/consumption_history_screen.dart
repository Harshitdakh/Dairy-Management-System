import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../models/delivery_pause.dart';
import '../../models/milk_sale.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/pause_provider.dart';

class ConsumptionHistoryScreen extends ConsumerStatefulWidget {
  const ConsumptionHistoryScreen({super.key});

  @override
  ConsumerState<ConsumptionHistoryScreen> createState() =>
      _ConsumptionHistoryScreenState();
}

class _ConsumptionHistoryScreenState
    extends ConsumerState<ConsumptionHistoryScreen> {
  String _selectedFilter = 'All';

  final List<String> _filters = const [
    'All',
    'Cow Milk',
    'Buffalo Milk',
    'Paused',
  ];

  @override
  Widget build(BuildContext context) {
    final customerAsync = ref.watch(currentCustomerProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Delivery History',
          style: GoogleFonts.workSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: false,
        actions: [
          IconButton(
            onPressed: () => context.push('/calendar'),
            tooltip: 'Milk Calendar',
            icon: const Icon(
              Icons.calendar_month_rounded,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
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
            final pausesAsync = ref.watch(customerPausesProvider(customer.id));

            return salesAsync.when(
              data: (sales) {
                final pauses = pausesAsync.valueOrNull ?? const [];

                // Calculate summary metrics
                double totalLiters = 0;
                double totalSpent = 0;
                for (final s in sales) {
                  totalLiters += s.totalLiters;
                  totalSpent += s.totalAmount.toDouble();
                }

                // Filter sales based on chip selection
                List<MilkSale> filteredSales = sales;
                if (_selectedFilter == 'Cow Milk') {
                  filteredSales = sales
                      .where((s) => s.milkType.toLowerCase() == 'cow')
                      .toList();
                } else if (_selectedFilter == 'Buffalo Milk') {
                  filteredSales = sales
                      .where((s) => s.milkType.toLowerCase() == 'buffalo')
                      .toList();
                }

                // Group filtered sales by date string (yyyy-MM-dd)
                final grouped = <String, List<MilkSale>>{};
                for (final sale in filteredSales) {
                  final key = DateFormat('yyyy-MM-dd').format(sale.saleDate);
                  grouped.putIfAbsent(key, () => []).add(sale);
                }

                return SingleChildScrollView(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── 1. Top Summary Bento Grid (22px squircle radius) ──
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.border),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 16,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TOTAL MILK',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${totalLiters.toStringAsFixed(1)} L',
                                    style: GoogleFonts.workSans(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    customer.milkType.toLowerCase() == 'cow'
                                        ? 'Cow Milk'
                                        : customer.milkType.toLowerCase() ==
                                                'buffalo'
                                            ? 'Buffalo Milk'
                                            : 'Mixed Milk',
                                    style: GoogleFonts.workSans(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                                width: 1, height: 48, color: AppTheme.divider),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'TOTAL KHATA',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.6,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '₹${totalSpent.toStringAsFixed(0)}',
                                    style: GoogleFonts.workSans(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                  Text(
                                    '${sales.length} Deliveries',
                                    style: GoogleFonts.workSans(
                                      fontSize: 11,
                                      color: AppTheme.delivered,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // ── 2. Filter Chips Strip ──
                      SizedBox(
                        height: 38,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _filters.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 8),
                          itemBuilder: (context, index) {
                            final filter = _filters[index];
                            final isSelected = _selectedFilter == filter;

                            return ChoiceChip(
                              label: Text(filter),
                              selected: isSelected,
                              onSelected: (_) {
                                setState(() => _selectedFilter = filter);
                              },
                              selectedColor: AppTheme.primaryLight,
                              backgroundColor: Colors.white,
                              labelStyle: GoogleFonts.workSans(
                                fontSize: 12,
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: isSelected
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary,
                              ),
                              side: BorderSide(
                                color: isSelected
                                    ? AppTheme.primary
                                    : AppTheme.border,
                                width: isSelected ? 1.5 : 1,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              showCheckmark: false,
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 20),

                      // ── 3. Section Title ──
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _selectedFilter == 'Paused'
                                ? 'VACATION PAUSES'
                                : 'DELIVERY TIMELINE',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            _selectedFilter == 'Paused'
                                ? '${pauses.length} Records'
                                : '${filteredSales.length} Entries',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // ── 4. Main Timeline Content ──
                      if (_selectedFilter == 'Paused')
                        _buildPausesList(pauses)
                      else if (grouped.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(36),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                const Icon(
                                  Icons.history_toggle_off_rounded,
                                  size: 48,
                                  color: AppTheme.textMuted,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No delivery records match "$_selectedFilter"',
                                  style: GoogleFonts.workSans(
                                    fontSize: 14,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: grouped.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 12),
                          itemBuilder: (context, index) {
                            final dateKey = grouped.keys.elementAt(index);
                            final daySales = grouped[dateKey]!;
                            final date = DateTime.parse(dateKey);
                            final isToday = DateTime.now().year == date.year &&
                                DateTime.now().month == date.month &&
                                DateTime.now().day == date.day;

                            return Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isToday
                                      ? AppTheme.primary.withValues(alpha: 0.3)
                                      : AppTheme.border,
                                  width: isToday ? 1.5 : 1,
                                ),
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
                                  // Date Header Row
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 6),
                                            decoration: BoxDecoration(
                                              color: isToday
                                                  ? AppTheme.primaryLight
                                                  : AppTheme.background,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Text(
                                              DateFormat('dd MMM, EEE')
                                                  .format(date),
                                              style: GoogleFonts.workSans(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: isToday
                                                    ? AppTheme.primary
                                                    : AppTheme.textPrimary,
                                              ),
                                            ),
                                          ),
                                          if (isToday) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: AppTheme.deliveredBg,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                'TODAY',
                                                style: GoogleFonts.workSans(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  color: AppTheme.delivered,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                      // Status Badge (mint #ECFDF5 / #10B981)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFECFDF5),
                                          borderRadius:
                                              BorderRadius.circular(9999),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.check_circle_rounded,
                                              size: 13,
                                              color: Color(0xFF10B981),
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              'Delivered',
                                              style: GoogleFonts.workSans(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: const Color(0xFF10B981),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Sales for this day
                                  ...daySales.map((sale) {
                                    final isCow = sale.milkType.toLowerCase() ==
                                        'cow';
                                    final milkColor = isCow
                                        ? const Color(0xFFD97706) // Amber
                                        : const Color(0xFF06B6D4); // Cyan
                                    final milkBg = isCow
                                        ? const Color(0xFFFEF3C7) // Amber bg
                                        : const Color(0xFFCFFAFE); // Cyan bg
                                    final timestamp =
                                        DateFormat('hh:mm a').format(sale.saleDate);

                                    return Container(
                                      margin: const EdgeInsets.only(top: 6),
                                      padding: const EdgeInsets.all(12),
                                      decoration: BoxDecoration(
                                        color: AppTheme.background,
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 36,
                                            height: 36,
                                            decoration: BoxDecoration(
                                              color: milkBg,
                                              shape: BoxShape.circle,
                                            ),
                                            child: Icon(
                                              Icons.water_drop_rounded,
                                              size: 18,
                                              color: milkColor,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    // Dairy Variety Tag
                                                    Container(
                                                      padding: const EdgeInsets
                                                          .symmetric(
                                                          horizontal: 6,
                                                          vertical: 2),
                                                      decoration: BoxDecoration(
                                                        color: milkBg,
                                                        borderRadius:
                                                            BorderRadius
                                                                .circular(6),
                                                      ),
                                                      child: Text(
                                                        isCow
                                                            ? 'Cow Milk'
                                                            : 'Buffalo Milk',
                                                        style:
                                                            GoogleFonts.workSans(
                                                          fontSize: 10,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: milkColor,
                                                        ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      '${sale.totalLiters.toStringAsFixed(1)}L',
                                                      style:
                                                          GoogleFonts.workSans(
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppTheme
                                                            .textPrimary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  'Shift: ${sale.shift.toUpperCase()} • $timestamp',
                                                  style: GoogleFonts.workSans(
                                                    fontSize: 11,
                                                    color: AppTheme
                                                        .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Text(
                                            '₹${sale.totalAmount.toStringAsFixed(0)}',
                                            style: GoogleFonts.workSans(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ],
                              ),
                            );
                          },
                        ),

                      // Clearance padding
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

  Widget _buildPausesList(List<DeliveryPause> pauses) {
    if (pauses.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(36),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Center(
          child: Column(
            children: [
              const Icon(
                Icons.beach_access_rounded,
                size: 48,
                color: AppTheme.textMuted,
              ),
              const SizedBox(height: 12),
              Text(
                'No vacation pause records found',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: pauses.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final pause = pauses[index];
        final startStr = DateFormat('dd MMM').format(pause.startDate);
        final endStr = DateFormat('dd MMM yyyy').format(pause.endDate);
        final days = pause.endDate.difference(pause.startDate).inDays + 1;

        Color badgeColor;
        Color badgeBg;
        if (pause.isApproved) {
          badgeColor = const Color(0xFF10B981);
          badgeBg = const Color(0xFFECFDF5);
        } else if (pause.isPending) {
          badgeColor = AppTheme.amber;
          badgeBg = const Color(0xFFFEF3C7);
        } else {
          badgeColor = AppTheme.textMuted;
          badgeBg = AppTheme.background;
        }

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.025),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1EB),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.beach_access_rounded,
                  size: 20,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$startStr - $endStr ($days Days)',
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pause.reason ?? 'Vacation Pause (दूध बंद)',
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
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  pause.status.toUpperCase(),
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
