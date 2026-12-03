import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../services/upi_payment_service.dart';
import '../../widgets/qr_image_display.dart';
import '../../providers/auth_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/route_provider.dart';
import '../../providers/pause_provider.dart';
import '../../providers/notification_provider.dart';
import '../seller/pending_pauses_card.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  final GlobalKey _pausesSectionKey = GlobalKey();

  Future<void> _makePhoneCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final profile = ref.watch(profileProvider);
    final customerCount = ref.watch(customerCountProvider);
    final allCustomersAsync = ref.watch(allCustomersProvider);
    final allSalesAsync = ref.watch(allSalesProvider);
    final todayVolume = ref.watch(todayVolumeProvider);
    final todayRevenueAsync = ref.watch(todayRevenueProvider);
    final collectionSummary = ref.watch(collectionSummaryProvider(currentMonth));
    final pausesAsync = ref.watch(allPendingPausesProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    final userName = profile.valueOrNull?.fullName ?? 'Admin';

    // Real customer counts
    final customersList = allCustomersAsync.valueOrNull ?? [];
    final activeCustomersCount =
        customersList.where((c) => c.status == 'active').length;
    final inactiveCustomersCount = customersList.length - activeCustomersCount;
    final activeCustomersBadge = customersList.isEmpty
        ? 'No customers yet'
        : '$activeCustomersCount Active • $inactiveCustomersCount Inactive';
    final displayCustomerCount = allCustomersAsync.hasValue
        ? '$activeCustomersCount'
        : '${customerCount.valueOrNull ?? 0}';

    // Real today Cow vs Buffalo split
    final now = DateTime.now();
    double todayCowL = 0.0;
    double todayBufL = 0.0;
    for (final s in allSalesAsync.valueOrNull ?? []) {
      if (s.saleDate.year == now.year &&
          s.saleDate.month == now.month &&
          s.saleDate.day == now.day) {
        if (s.milkType.toLowerCase() == 'buffalo') {
          todayBufL += s.totalLiters;
        } else {
          todayCowL += s.totalLiters;
        }
      }
    }

    final paidAmount =
        (collectionSummary.valueOrNull?['paid'] as num?)?.toDouble() ?? 0.0;
    final pendingAmount =
        (collectionSummary.valueOrNull?['pending'] as num?)?.toDouble() ?? 0.0;
    final revenueBadge =
        'Paid ₹${NumberFormat('#,##0').format(paidAmount)} • Due ₹${NumberFormat('#,##0').format(pendingAmount)}';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sellerCountProvider);
            ref.invalidate(customerCountProvider);
            ref.invalidate(allCustomersProvider);
            ref.invalidate(allSalesProvider);
            ref.invalidate(todayVolumeProvider);
            ref.invalidate(todayRevenueProvider);
            ref.invalidate(collectionSummaryProvider(currentMonth));
            ref.invalidate(allPendingPausesProvider);
            ref.invalidate(allRoutesProvider);
            ref.invalidate(allSellersProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Minimal Top Bar: Squircle Logo + Admin Info + QR Hub + Notifications ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Squircle Hub Avatar (44x44)
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppTheme.primary,
                        borderRadius: BorderRadius.circular(13),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primary.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'MH',
                        style: GoogleFonts.workSans(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Admin Info (Single Column)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'MilkHub Admin',
                            style: GoogleFonts.workSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Welcome, $userName',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    // QR Action button
                    Material(
                      color: AppTheme.charcoal,
                      borderRadius: BorderRadius.circular(12),
                      elevation: 2,
                      shadowColor: Colors.black.withValues(alpha: 0.15),
                      child: Tooltip(
                        message: 'Dairy UPI QR Hub',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => _showQrHubDialog(context),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 22),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Notification Bell with unread badge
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
                            icon: const Icon(Icons.notifications_outlined, size: 22),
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
                const SizedBox(height: 18),

                // ── Quick Operational Action Pills ──
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _CalendarActionButton(
                        icon: Icons.event_available_rounded,
                        label: 'Monthly Calendar',
                        onPressed: () => context.push('/calendar'),
                      ),
                      const SizedBox(width: 8),
                      _CalendarActionButton(
                        icon: Icons.payments_outlined,
                        label: 'Collect Dues / बकाया वसूली',
                        onPressed: () => context.push('/reports/collections'),
                      ),
                      const SizedBox(width: 8),
                      _CalendarActionButton(
                        icon: Icons.water_drop_outlined,
                        label: 'Assign Stock / स्टॉक बाँटें',
                        onPressed: () => context.push('/admin/assign-milk'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── 2x2 Bento KPI Grid ──
                Row(
                  children: [
                    // KPI 1: Active Customers
                    Expanded(
                      child: _BentoKpiCard(
                        title: 'Active Customers',
                        value: displayCustomerCount,
                        badge: activeCustomersBadge,
                        badgeColor: AppTheme.delivered,
                        badgeBg: AppTheme.deliveredBg,
                        icon: Icons.people_alt_rounded,
                        iconColor: AppTheme.delivered,
                        iconBg: AppTheme.deliveredBg,
                        onTap: () => context.push('/admin/customers'),
                      ),
                    ),
                    const SizedBox(width: 14),
                    // KPI 2: Today Delivered
                    Expanded(
                      child: _BentoKpiCard(
                        title: 'Today Delivered',
                        value: '${todayVolume.valueOrNull?.toStringAsFixed(1) ?? '0'} L',
                        customBadgeWidget: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: _miniBadge(
                                'Cow ${todayCowL.toStringAsFixed(1)}L',
                                AppTheme.cowMilk,
                                AppTheme.cowMilkBg,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Flexible(
                              child: _miniBadge(
                                'Buf ${todayBufL.toStringAsFixed(1)}L',
                                AppTheme.buffaloMilk,
                                AppTheme.buffaloMilkBg,
                              ),
                            ),
                          ],
                        ),
                        icon: Icons.water_drop_rounded,
                        iconColor: AppTheme.primary,
                        iconBg: AppTheme.primaryLight,
                        onTap: () => context.push('/admin/assign-milk'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    // KPI 3: Vacation Pauses
                    Expanded(
                      child: _BentoKpiCard(
                        title: 'Vacation Pauses',
                        value: '${pausesAsync.valueOrNull?.length ?? 0}',
                        badge: 'Review All →',
                        badgeColor: AppTheme.error,
                        badgeBg: AppTheme.skippedBg,
                        icon: Icons.beach_access_rounded,
                        iconColor: AppTheme.error,
                        iconBg: AppTheme.skippedBg,
                        onTap: () {
                          final pending = pausesAsync.valueOrNull ?? [];
                          if (pending.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('No pending pause requests right now'),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          } else if (_pausesSectionKey.currentContext != null) {
                            Scrollable.ensureVisible(
                              _pausesSectionKey.currentContext!,
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOut,
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    // KPI 4: Today Revenue
                    Expanded(
                      child: _BentoKpiCard(
                        title: 'Today Revenue',
                        value: '₹${NumberFormat('#,##0').format(todayRevenueAsync.valueOrNull ?? 0)}',
                        badge: revenueBadge,
                        badgeColor: AppTheme.cyan,
                        badgeBg: AppTheme.buffaloMilkBg,
                        icon: Icons.account_balance_wallet_rounded,
                        iconColor: AppTheme.cyan,
                        iconBg: AppTheme.buffaloMilkBg,
                        onTap: () => context.push('/reports/collections'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // ── Owner-cum-Seller Shift Hero Card ──
                const _DeliveryShiftHeroCard(),
                const SizedBox(height: 22),

                // ── Delivery Partners / Solo Milkman Section ──
                _DeliveryPartnersSection(onCallRider: _makePhoneCall),
                const SizedBox(height: 22),

                // ── Pending Vacation Pauses Review Card (Admin View) ──
                Container(
                  key: _pausesSectionKey,
                  child: const PendingPausesCard(),
                ),
                const SizedBox(height: 28),

                // ── Recent Activity ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Recent Activity',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.workSans(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => context.push('/reports'),
                      child: Text(
                        'View All',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _buildRecentSales(ref),
                const SizedBox(height: 110),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _miniBadge(String label, Color color, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  void _showQrHubDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => const _QrHubDialog(),
    );
  }

  Widget _buildRecentSales(WidgetRef ref) {
    final salesAsync = ref.watch(allSalesProvider);

    return salesAsync.when(
      data: (sales) {
        if (sales.isEmpty) {
          return Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: Center(
              child: Column(
                children: [
                  const Icon(Icons.receipt_long, size: 48, color: AppTheme.textMuted),
                  const SizedBox(height: 12),
                  Text(
                    'No sales recorded yet',
                    style: GoogleFonts.workSans(color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
          );
        }
        return Container(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: sales.length > 5 ? 5 : sales.length,
            separatorBuilder: (_, __) => const Divider(height: 1, color: AppTheme.divider),
            itemBuilder: (context, index) {
              final sale = sales[index];
              final isCow = sale.milkType.toLowerCase() == 'cow';
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: isCow ? AppTheme.cowMilkBg : AppTheme.buffaloMilkBg,
                  child: Icon(
                    Icons.water_drop_rounded,
                    color: isCow ? AppTheme.cowMilk : AppTheme.buffaloMilk,
                    size: 20,
                  ),
                ),
                title: Text(
                  sale.customerName ?? 'Customer',
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                subtitle: Text(
                  '${sale.totalLiters.toStringAsFixed(1)} L • ${sale.milkType.toUpperCase()}',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                trailing: Text(
                  '₹${sale.totalAmount}',
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                    fontSize: 14,
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Text('Error: $e'),
    );
  }
}

// ── Bento KPI Card Widget ──
class _BentoKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String? badge;
  final Color? badgeColor;
  final Color? badgeBg;
  final Widget? customBadgeWidget;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  const _BentoKpiCard({
    required this.title,
    required this.value,
    this.badge,
    this.badgeColor,
    this.badgeBg,
    this.customBadgeWidget,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(16),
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
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: iconColor, size: 20),
                ),
                const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: AppTheme.textMuted),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: GoogleFonts.workSans(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              title,
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            if (customBadgeWidget != null)
              customBadgeWidget!
            else if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg ?? AppTheme.background,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  badge!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: badgeColor ?? AppTheme.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Owner-cum-Seller Shift Hero Card ──
class _DeliveryShiftHeroCard extends ConsumerStatefulWidget {
  const _DeliveryShiftHeroCard();

  @override
  ConsumerState<_DeliveryShiftHeroCard> createState() => _DeliveryShiftHeroCardState();
}

class _DeliveryShiftHeroCardState extends ConsumerState<_DeliveryShiftHeroCard> {
  String? _selectedRouteId;
  late String _selectedShift;

  @override
  void initState() {
    super.initState();
    _selectedShift = 'all';
  }

  @override
  Widget build(BuildContext context) {
    final routesAsync = ref.watch(allRoutesProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Delivery bike icon + Title & Subtitle
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.two_wheeler_rounded, color: AppTheme.primary, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Start Delivery Shift / डिलीवरी शुरू करें',
                      style: GoogleFonts.workSans(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: AppTheme.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Owner-Seller Delivery Run • मालिक डिलीवरी रन',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Shift Selector Pills (3 equal-width pills, zero clipping on 360dp)
          Row(
            children: [
              _shiftPill(
                value: 'morning',
                icon: Icons.wb_sunny_outlined,
                label: 'Morning AM / सुबह',
              ),
              const SizedBox(width: 6),
              _shiftPill(
                value: 'evening',
                icon: Icons.nights_stay_outlined,
                label: 'Evening PM / शाम',
              ),
              const SizedBox(width: 6),
              _shiftPill(
                value: 'all',
                icon: Icons.sync,
                label: 'All Shifts / दोनों',
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Route Selector & Action Button
          routesAsync.when(
            data: (routes) {
              if (routes.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'No routes found. Create a route to start deliveries.',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => context.push('/admin/routes'),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('+ Add Route / रूट जोड़ें'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          minimumSize: const Size(140, 44),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (_selectedRouteId == null || !routes.any((r) => r.id == _selectedRouteId)) {
                _selectedRouteId = routes.first.id;
              }
              final selectedRoute = routes.firstWhere((r) => r.id == _selectedRouteId);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<String>(
                    key: ValueKey(_selectedRouteId),
                    initialValue: _selectedRouteId,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: 'Select Route / रूट चुनें',
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    items: routes.map((r) {
                      return DropdownMenuItem<String>(
                        value: r.id,
                        child: Text(
                          '${r.name} (${r.customerCount ?? 0} ग्राहक)',
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedRouteId = val);
                    },
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton.icon(
                      onPressed: () {
                        context.push(
                          '/admin/route-delivery?routeId=${selectedRoute.id}&shift=$_selectedShift',
                        );
                      },
                      icon: const Icon(Icons.play_circle_filled_rounded, size: 22),
                      label: Text(
                        'Start Delivery Run (${selectedRoute.name}) / डिलीवरी शुरू करें',
                        style: GoogleFonts.workSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (e, _) => Text('Error: $e'),
          ),
        ],
      ),
    );
  }

  Widget _shiftPill({
    required String value,
    required IconData icon,
    required String label,
  }) {
    final selected = _selectedShift == value;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _selectedShift = value),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppTheme.primaryLight : AppTheme.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppTheme.primary : AppTheme.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 15,
                  color: selected ? AppTheme.primary : AppTheme.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppTheme.primary : AppTheme.textPrimary,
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

// ── Delivery Partners / Solo Milkman Section ──
class _DeliveryPartnersSection extends ConsumerWidget {
  final Future<void> Function(String? phone) onCallRider;

  const _DeliveryPartnersSection({required this.onCallRider});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellersAsync = ref.watch(hiredSellersProvider);
    final routesAsync = ref.watch(allRoutesProvider);

    return sellersAsync.when(
      data: (sellers) {
        if (sellers.isEmpty) {
          // Case A: 0 hired sellers (Solo Milkman Mode)
          return Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(20),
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.deliveredBg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.sports_motorsports_rounded,
                        color: AppTheme.delivered,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Solo Milkman Mode (मालिक सह-विक्रेता)',
                            style: GoogleFonts.workSans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'आप स्वयं सभी रूट पर दूध डिलीवर कर रहे हैं • कोई अन्य डिलीवरी बॉय नियुक्त नहीं है',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/admin/add-seller'),
                    icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                    label: const Text('+ Add Delivery Boy / दूधिया जोड़ें'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      side: const BorderSide(color: AppTheme.primary),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        // Case B: 1+ hired sellers
        final routes = routesAsync.valueOrNull ?? [];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Delivery Partners / दूधिए',
                      style: GoogleFonts.workSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '${sellers.length}',
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => context.go('/admin/sellers'),
                  child: Text(
                    'Manage All',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...sellers.map((seller) {
              final matchedRoute = routes.where((r) => r.sellerId == seller.id).firstOrNull;
              final routeLabel = matchedRoute?.name ?? (seller.routeName.isNotEmpty ? seller.routeName : 'No route assigned');
              final initial = (seller.fullName?.isNotEmpty == true)
                  ? seller.fullName!.substring(0, 1).toUpperCase()
                  : 'D';
              final isActive = seller.status.toLowerCase() == 'active';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: AppTheme.primaryLight,
                      child: Text(
                        initial,
                        style: GoogleFonts.workSans(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primary,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  seller.fullName ?? 'Delivery Partner',
                                  style: GoogleFonts.workSans(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: AppTheme.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: isActive ? AppTheme.deliveredBg : AppTheme.border,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isActive ? 'Active' : seller.status,
                                  style: GoogleFonts.workSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w600,
                                    color: isActive ? AppTheme.delivered : AppTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              const Icon(Icons.alt_route_rounded, size: 12, color: AppTheme.textSecondary),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  routeLabel,
                                  style: GoogleFonts.workSans(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (seller.phone != null && seller.phone!.isNotEmpty)
                      IconButton(
                        onPressed: () => onCallRider(seller.phone),
                        icon: const Icon(Icons.phone_outlined, size: 18),
                        color: AppTheme.primary,
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.primaryLight,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                  ],
                ),
              );
            }),
          ],
        );
      },
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, _) => Text('Error: $e'),
    );
  }
}

class _CalendarActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  const _CalendarActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppTheme.textPrimary,
        side: const BorderSide(color: AppTheme.divider),
        backgroundColor: AppTheme.surface,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}

// ── Dairy UPI QR Hub Dialog ──
class _QrHubDialog extends ConsumerStatefulWidget {
  const _QrHubDialog();

  @override
  ConsumerState<_QrHubDialog> createState() => _QrHubDialogState();
}

class _QrHubDialogState extends ConsumerState<_QrHubDialog> {
  String _vpa = 'milkhub@upi';
  String? _qrImageUrl;
  bool _isPickingImage = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _vpa = prefs.getString('owner_upi_vpa') ?? 'milkhub@upi';
        _qrImageUrl = prefs.getString('owner_qr_image_url');
      });
    }
  }

  Future<void> _updateVpa(String newVpa) async {
    final trimmed = newVpa.trim();
    if (trimmed.isEmpty || !UpiPaymentService.isValidUpiId(trimmed)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Invalid UPI ID format (e.g. dairy@oksbi)'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('owner_upi_vpa', trimmed);
    ref.invalidate(ownerUpiConfigProvider);
    if (mounted) {
      setState(() {
        _vpa = trimmed;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('UPI ID updated: $trimmed'),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _deletePreviousQrFiles(Directory docsDir) async {
    await for (final entity in docsDir.list()) {
      if (entity is File) {
        final name = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : '';
        if (name.startsWith('owner_upi_qr_')) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }
  }

  Future<void> _pickQrFromGallery() async {
    if (_isPickingImage) return;
    setState(() => _isPickingImage = true);
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 90,
      );
      if (picked == null) return;

      final docsDir = await getApplicationDocumentsDirectory();
      await _deletePreviousQrFiles(docsDir);

      final originalName = picked.name;
      final dotIdx = originalName.lastIndexOf('.');
      final ext = (dotIdx != -1 && dotIdx < originalName.length - 1)
          ? originalName.substring(dotIdx)
          : '.png';
      final millis = DateTime.now().millisecondsSinceEpoch;
      final destPath =
          '${docsDir.path}${Platform.pathSeparator}owner_upi_qr_$millis$ext';
      await File(picked.path).copy(destPath);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('owner_qr_image_url', destPath);
      ref.invalidate(ownerUpiConfigProvider);

      if (mounted) {
        setState(() {
          _qrImageUrl = destPath;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('QR Code image updated from gallery!'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to pick QR image: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImage = false);
      }
    }
  }

  Future<void> _resetQrToDefault() async {
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      await _deletePreviousQrFiles(docsDir);
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('owner_qr_image_url');
    ref.invalidate(ownerUpiConfigProvider);
    if (mounted) {
      setState(() {
        _qrImageUrl = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Reset to auto-generated UPI QR code'),
          backgroundColor: AppTheme.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<String?> _showSetVpaDialog(BuildContext context, String currentVpa) async {
    final controller = TextEditingController(text: currentVpa);
    return showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Edit UPI ID / यूपीआई आईडी बदलें',
          style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your active UPI ID (e.g. owner@oksbi, dairy@paytm) to receive customer payments directly.',
              style: GoogleFonts.workSans(fontSize: 13, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'UPI VPA / ID',
                hintText: 'e.g. owner@oksbi',
                prefixIcon: const Icon(Icons.payment_rounded),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel / रद्द करें'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.primary),
            child: const Text('Save / सुरक्षित करें'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final upiUri = 'upi://pay?pa=${Uri.encodeComponent(_vpa)}&pn=MilkHub%20Depot&cu=INR';
    final hasCustomQr = _qrImageUrl != null && _qrImageUrl!.trim().isNotEmpty;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      contentPadding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.qr_code_2_rounded, color: AppTheme.primary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dairy UPI Payment QR',
                  style: GoogleFonts.workSans(fontWeight: FontWeight.w700, fontSize: 16),
                ),
                Text(
                  'भुगतान क्यूआर • Instant Collections',
                  style: GoogleFonts.workSans(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border, width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    QrImageDisplay(
                      upiData: upiUri,
                      customImageUrl: _qrImageUrl,
                      size: 190,
                      borderRadius: 12,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Text(
                        _vpa,
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Option 1: Upload QR from Gallery / गैलरी से क्यूआर चुनें
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _isPickingImage ? null : _pickQrFromGallery,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.textPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    side: const BorderSide(color: AppTheme.border),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.photo_library_outlined, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          _isPickingImage
                              ? 'Selecting QR image...'
                              : 'Upload QR from Gallery / गैलरी से क्यूआर चुनें',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (hasCustomQr) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: _resetQrToDefault,
                  icon: const Icon(Icons.restart_alt_rounded, size: 16, color: AppTheme.error),
                  label: Text(
                    'Reset to Auto QR / डिफ़ॉल्ट क्यूआर',
                    style: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),

              // Option 2: Edit UPI ID / यूपीआई आईडी बदलें
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () async {
                    final newVpa = await _showSetVpaDialog(context, _vpa);
                    if (newVpa != null && newVpa.trim().isNotEmpty) {
                      await _updateVpa(newVpa);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.edit_rounded, size: 16),
                      SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Edit UPI ID / यूपीआई आईडी बदलें',
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Close',
            style: GoogleFonts.workSans(color: AppTheme.textSecondary, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
