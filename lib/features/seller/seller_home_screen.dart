import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../l10n/l10n.dart';
import '../../models/delivery_route.dart';
import '../../models/milk_sale.dart';
import '../../models/seller.dart';
import '../../providers/auth_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/pause_provider.dart';
import '../../providers/route_provider.dart';
import '../../providers/seller_provider.dart';
import 'pending_pauses_card.dart';

class SellerHomeScreen extends ConsumerStatefulWidget {
  const SellerHomeScreen({super.key});

  @override
  ConsumerState<SellerHomeScreen> createState() => _SellerHomeScreenState();
}

class _SellerHomeScreenState extends ConsumerState<SellerHomeScreen> {
  String? _selectedRouteId;
  late String _selectedShift;

  @override
  void initState() {
    super.initState();
    _selectedShift = 'all';
  }

  String _timeAwareGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final profile = ref.watch(profileProvider);
    final sellerAsync = ref.watch(currentSellerProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final displayName =
        (profile.valueOrNull?.fullName.trim().isNotEmpty ?? false)
            ? profile.valueOrNull!.fullName.trim()
            : l10n.seller;
    final badgeInitial = displayName[0].toUpperCase();
    final activeSeller = sellerAsync.valueOrNull;

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(profileProvider);
            ref.invalidate(currentSellerProvider);
            ref.invalidate(collectionSummaryProvider(currentMonth));
            ref.invalidate(notificationsProvider);
            final seller = sellerAsync.valueOrNull;
            if (seller != null) {
              ref.invalidate(sellerTodaySoldProvider(seller.id));
              ref.invalidate(salesBySellerProvider(seller.id));
              ref.invalidate(sellerDailyReconciliationProvider(seller.id));
              ref.invalidate(routesBySellerProvider(seller.id));
              ref.invalidate(pendingPausesForSellerProvider(seller.id));
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── 1. Header Row ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        badgeInitial,
                        style: GoogleFonts.workSans(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _timeAwareGreeting(),
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          if (activeSeller != null) ...[
                            const SizedBox(height: 4),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: activeSeller.status == 'active'
                                    ? AppTheme.deliveredBg
                                    : AppTheme.cowMilkBg,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: activeSeller.status == 'active'
                                          ? AppTheme.delivered
                                          : AppTheme.amber,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      '${activeSeller.routeName} • ${activeSeller.status.toUpperCase()}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.workSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: activeSeller.status == 'active'
                                            ? AppTheme.delivered
                                            : AppTheme.amber,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () => context.push('/notifications'),
                            icon: const Icon(
                              Icons.notifications_outlined,
                              size: 22,
                            ),
                            style: IconButton.styleFrom(
                              backgroundColor: AppTheme.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: const BorderSide(color: AppTheme.border),
                              ),
                            ),
                          ),
                          if (unreadCount > 0)
                            Positioned(
                              right: 2,
                              top: 2,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppTheme.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // ── 2. Horizontal Quick Actions Strip ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _QuickActionPill(
                        icon: Icons.calendar_month_rounded,
                        label: l10n.openCalendar,
                        onPressed: () => context.push('/calendar'),
                      ),
                      const SizedBox(width: 8),
                      _QuickActionPill(
                        icon: Icons.play_arrow_rounded,
                        label: 'Start Delivery Run',
                        onPressed: () =>
                            context.push('/seller/customers?shift=all'),
                      ),
                      const SizedBox(width: 8),
                      _QuickActionPill(
                        icon: Icons.payments_outlined,
                        label: 'Collect Dues',
                        onPressed: () =>
                            context.push('/reports/collections'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Body by Seller State ──
                sellerAsync.when(
                  data: (seller) {
                    if (seller == null) {
                      return Container(
                        padding: const EdgeInsets.all(28),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Center(
                          child: Text(
                            l10n.sellerNotFound,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.workSans(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }

                    return _SellerDashboardContent(
                      seller: seller,
                      currentMonth: currentMonth,
                      selectedRouteId: _selectedRouteId,
                      selectedShift: _selectedShift,
                      onRouteChanged: (routeId) =>
                          setState(() => _selectedRouteId = routeId),
                      onShiftChanged: (shift) =>
                          setState(() => _selectedShift = shift),
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(40),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (e, _) => Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text('Error: $e'),
                  ),
                ),

                // Dock clearance
                const SizedBox(height: 110),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SellerDashboardContent extends ConsumerWidget {
  final Seller seller;
  final DateTime currentMonth;
  final String? selectedRouteId;
  final String selectedShift;
  final ValueChanged<String?> onRouteChanged;
  final ValueChanged<String> onShiftChanged;

  const _SellerDashboardContent({
    required this.seller,
    required this.currentMonth,
    required this.selectedRouteId,
    required this.selectedShift,
    required this.onRouteChanged,
    required this.onShiftChanged,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final todaySoldAsync = ref.watch(sellerTodaySoldProvider(seller.id));
    final salesAsync = ref.watch(salesBySellerProvider(seller.id));
    final reconAsync =
        ref.watch(sellerDailyReconciliationProvider(seller.id));
    final routesAsync = ref.watch(routesBySellerProvider(seller.id));
    final collectionSummary =
        ref.watch(collectionSummaryProvider(currentMonth));

    // Real remaining stock & dispatched volume
    final remainingStr = MilkUtils.formatQuantity(
      seller.assignedMilkLiters,
      seller.assignedMilkMl,
    );
    final remainingVol = MilkUtils.toDecimal(
      seller.assignedMilkLiters,
      seller.assignedMilkMl,
    );
    final soldVol = todaySoldAsync.valueOrNull ?? 0.0;
    final deliveredVol = reconAsync.valueOrNull?.deliveredVolume ?? 0.0;
    final dispatchedToday = math.max(deliveredVol, soldVol);
    final totalRun = remainingVol + dispatchedToday;
    final dispatchRatio =
        totalRun > 0 ? (dispatchedToday / totalRun).clamp(0.0, 1.0) : 0.0;

    // Real today Cow vs Buffalo split
    final now = DateTime.now();
    final sales = salesAsync.valueOrNull ?? const <MilkSale>[];
    double todayCowL = 0.0;
    double todayBuffaloL = 0.0;
    for (final s in sales) {
      if (s.saleDate.year == now.year &&
          s.saleDate.month == now.month &&
          s.saleDate.day == now.day) {
        if (s.milkType.toLowerCase() == 'buffalo') {
          todayBuffaloL += s.totalLiters;
        } else {
          todayCowL += s.totalLiters;
        }
      }
    }

    // Collection snapshot values
    final billed = collectionSummary.valueOrNull?['total'] ?? 0.0;
    final collected = collectionSummary.valueOrNull?['paid'] ?? 0.0;
    final pending = collectionSummary.valueOrNull?['pending'] ?? 0.0;
    final collectionProgress =
        billed > 0 ? (collected / billed).clamp(0.0, 1.0) : 0.0;
    final currencyFmt = NumberFormat('#,##0');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── 3. Live Inventory & Daily Run Hero Card ──
        Container(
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
                      l10n.todaysInventory.toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.7,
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
                      '${dispatchedToday.toStringAsFixed(1)} L Delivered',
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
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            remainingStr,
                            style: GoogleFonts.workSans(
                              fontSize: 30,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                              height: 1.1,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Remaining stock',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            '${dispatchedToday.toStringAsFixed(1)} L',
                            style: GoogleFonts.workSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.delivered,
                            ),
                          ),
                        ),
                        Text(
                          'Delivered today',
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
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: dispatchRatio,
                  minHeight: 8,
                  backgroundColor: AppTheme.background,
                  color: AppTheme.primary,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeroTag(
                    label: 'Cow: ${todayCowL.toStringAsFixed(1)} L',
                    color: AppTheme.cowMilk,
                    bgColor: AppTheme.cowMilkBg,
                    icon: Icons.water_drop_rounded,
                  ),
                  _HeroTag(
                    label: 'Buffalo: ${todayBuffaloL.toStringAsFixed(1)} L',
                    color: AppTheme.buffaloMilk,
                    bgColor: AppTheme.buffaloMilkBg,
                    icon: Icons.water_drop_rounded,
                  ),
                  _HeroTag(
                    label: seller.routeName,
                    color: AppTheme.textPrimary,
                    bgColor: AppTheme.background,
                    icon: Icons.route_rounded,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── 4. Prominent Start Delivery Shift Card ──
        Container(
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
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.two_wheeler_rounded,
                      color: AppTheme.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Start Delivery Shift',
                          style: GoogleFonts.workSans(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          'Pick shift & route to open stop list',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    ChoiceChip(
                      avatar: const Icon(Icons.wb_sunny_outlined, size: 14),
                      label: Text(l10n.morningShift),
                      selected: selectedShift == 'morning',
                      onSelected: (sel) {
                        if (sel) onShiftChanged('morning');
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: const Icon(Icons.nights_stay_outlined, size: 14),
                      label: Text(l10n.eveningShift),
                      selected: selectedShift == 'evening',
                      onSelected: (sel) {
                        if (sel) onShiftChanged('evening');
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      avatar: const Icon(Icons.sync_rounded, size: 14),
                      label: Text(l10n.allShifts),
                      selected: selectedShift == 'all',
                      onSelected: (sel) {
                        if (sel) onShiftChanged('all');
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              routesAsync.when(
                data: (routes) => _buildRouteLaunchControls(
                  context,
                  routes,
                ),
                loading: () => const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: CircularProgressIndicator(),
                  ),
                ),
                error: (e, _) => Text(
                  'Unable to load routes: $e',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    color: AppTheme.error,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── 5. Collection Snapshot Bento ──
        Container(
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
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      l10n.collectionSnapshot,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/reports/collections'),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(0, 36),
                    ),
                    child: Text(
                      'Open Collections →',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _CollectionStatCell(
                      label: l10n.billed,
                      value: '₹${currencyFmt.format(billed)}',
                      color: AppTheme.primary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CollectionStatCell(
                      label: l10n.collected,
                      value: '₹${currencyFmt.format(collected)}',
                      color: AppTheme.delivered,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _CollectionStatCell(
                      label: l10n.pending,
                      value: '₹${currencyFmt.format(pending)}',
                      color: AppTheme.amber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: collectionProgress,
                  minHeight: 7,
                  backgroundColor: AppTheme.background,
                  color: AppTheme.delivered,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // ── 6. Pending Vacation Pauses Review Card ──
        PendingPausesCard(sellerId: seller.id),
      ],
    );
  }

  Widget _buildRouteLaunchControls(
    BuildContext context,
    List<DeliveryRoute> routes,
  ) {
    final activeRouteId = routes.isNotEmpty
        ? (routes.any((r) => r.id == selectedRouteId)
            ? selectedRouteId!
            : routes.first.id)
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (routes.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: activeRouteId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: 'Delivery Route',
              prefixIcon: const Icon(
                Icons.alt_route_rounded,
                color: AppTheme.primary,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            items: routes
                .map(
                  (route) => DropdownMenuItem<String>(
                    value: route.id,
                    child: Text(
                      route.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: (val) => onRouteChanged(val),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.map_outlined,
                  color: AppTheme.primary,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seller.routeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.workSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (seller.location != null &&
                          seller.location!.trim().isNotEmpty)
                        Text(
                          seller.location!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        SizedBox(
          height: 50,
          child: FilledButton.icon(
            onPressed: () {
              final target = activeRouteId != null
                  ? '/seller/customers?routeId=$activeRouteId&shift=$selectedShift'
                  : '/seller/customers?shift=$selectedShift';
              context.push(target);
            },
            icon: const Icon(Icons.play_arrow_rounded, size: 22),
            label: Text(
              'Start Delivery Run',
              style: GoogleFonts.workSans(
                fontSize: 15,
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
    );
  }
}

class _QuickActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _QuickActionPill({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 17, color: AppTheme.primary),
      label: Text(
        label,
        style: GoogleFonts.workSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppTheme.surface,
        side: const BorderSide(color: AppTheme.border),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        minimumSize: const Size(0, 42),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

class _HeroTag extends StatelessWidget {
  final String label;
  final Color color;
  final Color bgColor;
  final IconData icon;

  const _HeroTag({
    required this.label,
    required this.color,
    required this.bgColor,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionStatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _CollectionStatCell({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.border),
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
