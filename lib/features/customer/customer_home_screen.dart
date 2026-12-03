import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../models/delivery_pause.dart';
import '../../models/milk_sale.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/pause_provider.dart';
import '../../services/whatsapp_share_service.dart';
import '../payment/upi_qr_dialog.dart';
import 'change_daily_quantity_modal.dart';
import 'pause_request_dialog.dart';
import 'request_extra_milk_modal.dart';


class CustomerHomeScreen extends ConsumerStatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  ConsumerState<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends ConsumerState<CustomerHomeScreen> {
  void _showPhoneUnavailableSnackBar() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Delivery partner phone number is not available'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _makeCall(String? phone) async {
    if (phone == null || phone.trim().isEmpty) {
      _showPhoneUnavailableSnackBar();
      return;
    }
    final uri = Uri.parse('tel:${phone.trim()}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openWhatsApp(String? phone, String name) async {
    if (phone == null || phone.trim().isEmpty) {
      _showPhoneUnavailableSnackBar();
      return;
    }
    String targetPhone;
    try {
      targetPhone = WhatsappShareService.sanitizeIndianPhone(phone);
    } on FormatException {
      final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.isEmpty) {
        _showPhoneUnavailableSnackBar();
        return;
      }
      targetPhone = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;
    }
    final encodedText =
        Uri.encodeComponent('नमस्ते $name जी, दूध डिलीवरी के संबंध में');
    final uri = Uri.parse('https://wa.me/$targetPhone?text=$encodedText');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  void _triggerUpiPay(
    Customer customer,
    DateTime currentMonth,
    double deliveredLiters,
    double pendingAmount,
  ) {
    final upiConfig = ref.read(ownerUpiConfigProvider).valueOrNull ??
        (vpa: 'milkhub@upi', qrImageUrl: null);
    final realBills = ref
        .read(monthlyBillsProvider(BillQuery(month: currentMonth, status: 'all')))
        .valueOrNull;
    final realBill =
        realBills?.where((b) => b.customerId == customer.id).firstOrNull;

    final bill = realBill ??
        CustomerBill(
          id: 'bill-${customer.id}',
          customerId: customer.id,
          sellerId: customer.sellerId ?? '',
          billMonth: currentMonth,
          totalQuantityLiters: deliveredLiters,
          totalAmount: pendingAmount,
          paidAmount: 0,
          pendingAmount: pendingAmount,
          status: pendingAmount <= 0 ? 'paid' : 'pending',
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
      onConfirmUpiReceived: null,
    );
  }

  void _showAddressDetails(Customer customer) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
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
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.location_on_rounded,
                      color: AppTheme.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Delivery Address',
                        style: GoogleFonts.workSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Doorstep drop location',
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Text(
                  (customer.location != null && customer.location!.isNotEmpty)
                      ? customer.location!
                      : 'Address not set',
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.charcoal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text('Close'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handlePauseToggle(
    Customer customer,
    bool isPaused,
    List<DeliveryPause> activePauses,
  ) async {
    if (!isPaused) {
      await PauseRequestDialog.show(
        context: context,
        customerId: customer.id,
        customerName: customer.fullName,
      );
      ref.invalidate(customerPausesProvider(customer.id));
    } else {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Resume Milk Delivery?',
            style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Do you want to cancel the vacation pause and resume your daily milk deliveries?',
            style: GoogleFonts.workSans(color: AppTheme.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Keep Paused'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Resume Delivery'),
            ),
          ],
        ),
      );

      if (confirm == true && mounted) {
        final repo = ref.read(pauseRepositoryProvider);
        for (final p in activePauses) {
          if (p.isPending) {
            await repo.cancelPause(p.id);
          } else if (p.isApproved) {
            await Supabase.instance.client
                .from('delivery_pauses')
                .update({
                  'status': 'cancelled',
                  'updated_at': DateTime.now().toIso8601String(),
                })
                .eq('id', p.id);
          }
        }
        ref.invalidate(customerPausesProvider(customer.id));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Milk delivery resumed successfully!',
                style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
              ),
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  String _formatFriendlyDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diffDays = today.difference(target).inDays;
    if (diffDays == 0) {
      return 'Today, ${DateFormat('dd MMM').format(date)}';
    } else if (diffDays == 1) {
      return 'Yesterday, ${DateFormat('dd MMM').format(date)}';
    } else {
      return DateFormat('EEE, dd MMM').format(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final currentMonth = DateTime(now.year, now.month);
    final customerAsync = ref.watch(currentCustomerProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    ref.watch(ownerUpiConfigProvider);
    ref.watch(
      monthlyBillsProvider(BillQuery(month: currentMonth, status: 'all')),
    );

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.primary,
          onRefresh: () async {
            ref.invalidate(currentCustomerProvider);
            ref.invalidate(collectionSummaryProvider(currentMonth));
            ref.invalidate(collectionsProvider(currentMonth));
            ref.invalidate(ownerUpiConfigProvider);
            ref.invalidate(
              monthlyBillsProvider(
                BillQuery(month: currentMonth, status: 'all'),
              ),
            );
            ref.invalidate(notificationsProvider);
            final customer = customerAsync.valueOrNull;
            if (customer != null) {
              ref.invalidate(customerPausesProvider(customer.id));
              ref.invalidate(salesByCustomerProvider(customer.id));
            }
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Top Bar: Address chip & Notification bell
                _buildTopBar(
                  customer: customerAsync.valueOrNull,
                  unreadCount: unreadCount,
                ),
                const SizedBox(height: 14),

                customerAsync.when(
                  data: (customer) {
                    if (customer == null) {
                      return Container(
                        padding: const EdgeInsets.all(32),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Center(
                          child: Text(
                            'Customer record not found.\nPlease contact MilkHub administrator.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.workSans(
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      );
                    }

                    final salesAsync =
                        ref.watch(salesByCustomerProvider(customer.id));
                    final billsAsync = ref.watch(
                      monthlyBillsProvider(
                        BillQuery(month: currentMonth, status: 'all'),
                      ),
                    );
                    final collectionsAsync =
                        ref.watch(collectionsProvider(currentMonth));
                    final pausesAsync =
                        ref.watch(customerPausesProvider(customer.id));

                    final currentSales = salesAsync.valueOrNull ?? const [];
                    final pauses = pausesAsync.valueOrNull ?? const [];
                    final bills =
                        billsAsync.valueOrNull ?? const <CustomerBill>[];
                    final realBill = bills
                        .where((b) => b.customerId == customer.id)
                        .firstOrNull;
                    final collections = collectionsAsync.valueOrNull ?? const [];

                    // Calculate month-to-date metrics
                    double monthlyDeliveredLiters = 0;
                    double monthlyDeliveredAmount = 0;
                    for (final sale in currentSales) {
                      if (sale.saleDate.year == now.year &&
                          sale.saleDate.month == now.month) {
                        monthlyDeliveredLiters += sale.totalLiters;
                        monthlyDeliveredAmount += sale.totalAmount.toDouble();
                      }
                    }

                    final totals = computeMonthlyKhataTotals(
                      realBill: realBill,
                      calculatedBilled: monthlyDeliveredAmount,
                      collections: collections,
                      customerId: customer.id,
                    );
                    final totalBilled = totals.totalBilled;
                    final totalPaid = totals.totalPaid;
                    final pendingAmount = totals.pendingAmount;

                    final todayDate = DateTime(now.year, now.month, now.day);
                    final isTodayPaused = pauses.any((p) =>
                        p.isApproved && p.isActiveOn(todayDate));
                    final activePauses = pauses
                        .where((p) => p.isActiveOn(todayDate) || p.isPending)
                        .toList();

                    final todaySales = currentSales
                        .where((s) =>
                            s.saleDate.year == now.year &&
                            s.saleDate.month == now.month &&
                            s.saleDate.day == now.day)
                        .toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Greeting Subheader
                        _buildGreetingHeader(
                          customer: customer,
                          isTodayPaused: isTodayPaused,
                          isDelivered: todaySales.isNotEmpty,
                        ),
                        const SizedBox(height: 16),

                        // 2. Today's Milk Plan & Delivery Status Card
                        _buildTodayMilkPlanCard(
                          customer: customer,
                          isPaused: isTodayPaused,
                          activePauses: activePauses,
                          todaySales: todaySales,
                        ),
                        const SizedBox(height: 16),

                        // 4. Quick Actions Bento Grid
                        _buildQuickActionsBentoGrid(
                          customer: customer,
                          isTodayPaused: isTodayPaused,
                          activePauses: activePauses,
                          pendingAmount: pendingAmount,
                          currentMonth: currentMonth,
                          deliveredLiters: monthlyDeliveredLiters,
                        ),
                        const SizedBox(height: 16),

                        // 5. Monthly Usage & Billing Card
                        _buildMonthlyBillingCard(
                          customer: customer,
                          deliveredLiters: monthlyDeliveredLiters,
                          totalBilled: totalBilled,
                          totalPaid: totalPaid,
                          pendingAmount: pendingAmount,
                          currentMonth: currentMonth,
                        ),
                        const SizedBox(height: 20),

                        // 6. Recent Deliveries Feed
                        _buildRecentDeliveriesFeed(sales: currentSales),

                        // 7. Dock clearance padding
                        const SizedBox(height: 110),
                      ],
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 80),
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  ),
                  error: (e, _) => Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text('Error loading customer details: $e'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── 1. Top Bar Widget ──
  Widget _buildTopBar({
    required Customer? customer,
    required int unreadCount,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // Brand Logo & FRESH Pill
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.workSans(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.5,
                    ),
                    children: const [
                      TextSpan(
                        text: 'MILK',
                        style: TextStyle(color: AppTheme.charcoal),
                      ),
                      TextSpan(
                        text: 'HUB',
                        style: TextStyle(color: AppTheme.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFEADF),
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(
                      color: AppTheme.primary.withValues(alpha: 0.25),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'FRESH',
                    style: GoogleFonts.workSans(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppTheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),

            // Notification Bell (40x40 squircle)
            InkWell(
              onTap: () => context.push('/notifications'),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Icon(
                      Icons.notifications_outlined,
                      size: 20,
                      color: AppTheme.textPrimary,
                    ),
                    if (unreadCount > 0)
                      Positioned(
                        top: 7,
                        right: 7,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: AppTheme.error,
                            shape: BoxShape.circle,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 8,
                            minHeight: 8,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Address Selector Chip (📍 Green Acres...)
        InkWell(
          onTap: customer != null ? () => _showAddressDetails(customer) : null,
          borderRadius: BorderRadius.circular(9999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(color: AppTheme.border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: AppTheme.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_rounded,
                    size: 13,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    (customer?.location != null && customer!.location!.isNotEmpty)
                        ? customer.location!
                        : 'Address not set',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── 1.1 Greeting Subheader Widget ──
  Widget _buildGreetingHeader({
    required Customer customer,
    required bool isTodayPaused,
    required bool isDelivered,
  }) {
    final now = DateTime.now();
    final fullName = customer.fullName ?? 'Customer';
    final firstName = fullName.trim().isNotEmpty
        ? fullName.trim().split(' ').first
        : 'Customer';
    final dateStr = DateFormat('EEE, d MMMM').format(now);
    final routeStr = (customer.routeName != null && customer.routeName!.isNotEmpty)
        ? '${customer.routeName} • ${customer.deliveryShift}'
        : '${customer.deliveryShift} shift';

    final String statusLabel;
    final Color statusBg;
    final Color statusBorder;
    final Color statusColor;
    if (isTodayPaused) {
      statusLabel = 'Paused';
      statusBg = AppTheme.skippedBg;
      statusBorder = AppTheme.paused.withValues(alpha: 0.35);
      statusColor = AppTheme.paused;
    } else if (isDelivered) {
      statusLabel = 'Delivered';
      statusBg = const Color(0xFFECFDF5);
      statusBorder = const Color(0xFFA7F3D0);
      statusColor = const Color(0xFF10B981);
    } else {
      statusLabel = 'Scheduled';
      statusBg = AppTheme.primaryLight;
      statusBorder = AppTheme.primary.withValues(alpha: 0.25);
      statusColor = AppTheme.primary;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_getGreeting()}, $firstName 👋',
                style: GoogleFonts.workSans(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$dateStr • $routeStr',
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

        // Real Status Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: statusBg,
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(
              color: statusBorder,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: statusColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                statusLabel,
                style: GoogleFonts.workSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── 3. Quick Actions Bento Grid ──
  Widget _buildQuickActionsBentoGrid({
    required Customer customer,
    required bool isTodayPaused,
    required List<DeliveryPause> activePauses,
    required double pendingAmount,
    required DateTime currentMonth,
    required double deliveredLiters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'QUICK ACTIONS',
              style: GoogleFonts.workSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              'त्वरित सेवाएं',
              style: GoogleFonts.workSans(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppTheme.textMuted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // 1. Pause Milk (दूध बंद)
            Expanded(
              child: _buildBentoActionTile(
                icon: Icons.beach_access_rounded,
                iconColor: isTodayPaused ? AppTheme.error : AppTheme.primary,
                iconBg: isTodayPaused ? const Color(0xFFFEE2E2) : AppTheme.primaryLight,
                title: 'Pause Milk',
                vernacularTitle: 'दूध बंद',
                subtitle: isTodayPaused ? 'Active Vacation' : 'Skip Days',
                badgeText: isTodayPaused ? 'Paused' : null,
                badgeBg: isTodayPaused ? const Color(0xFFFEE2E2) : null,
                badgeColor: isTodayPaused ? AppTheme.error : null,
                onTap: () => _handlePauseToggle(customer, isTodayPaused, activePauses),
              ),
            ),
            const SizedBox(width: 10),

            // 2. Extra Milk (+0.5L / +1.0L)
            Expanded(
              child: _buildBentoActionTile(
                icon: Icons.add_circle_outline_rounded,
                iconColor: AppTheme.amber,
                iconBg: const Color(0xFFFEF3C7),
                title: 'Extra Milk',
                vernacularTitle: '+0.5L / +1.0L',
                subtitle: 'One-time drop',
                badgeText: 'Instant',
                badgeBg: const Color(0xFFFEF3C7),
                badgeColor: AppTheme.amber,
                onTap: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => RequestExtraMilkModal(customer: customer),
                  );
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            // 3. Pay Monthly Bill (Instant UPI)
            Expanded(
              child: _buildBentoActionTile(
                icon: Icons.bolt_rounded,
                iconColor: const Color(0xFF10B981),
                iconBg: const Color(0xFFECFDF5),
                title: 'Pay Bill',
                vernacularTitle: 'Instant UPI',
                subtitle: '₹${pendingAmount.toStringAsFixed(0)} due',
                badgeText: pendingAmount <= 0 ? 'Clear' : 'Pay',
                badgeBg: pendingAmount <= 0 ? const Color(0xFFECFDF5) : const Color(0xFFFFF1EB),
                badgeColor: pendingAmount <= 0 ? const Color(0xFF10B981) : AppTheme.primary,
                onTap: () => _triggerUpiPay(customer, currentMonth, deliveredLiters, pendingAmount),
              ),
            ),
            const SizedBox(width: 10),

            // 4. Milk Calendar (Monthly delivery logs)
            Expanded(
              child: _buildBentoActionTile(
                icon: Icons.calendar_month_rounded,
                iconColor: const Color(0xFF0284C7),
                iconBg: const Color(0xFFE0F2FE),
                title: 'Milk Calendar',
                vernacularTitle: 'कैलेंडर',
                subtitle: 'Monthly logs',
                badgeText: 'Logs',
                badgeBg: const Color(0xFFE0F2FE),
                badgeColor: const Color(0xFF0284C7),
                onTap: () => context.push('/calendar'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildBentoActionTile({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String vernacularTitle,
    required String subtitle,
    String? badgeText,
    Color? badgeBg,
    Color? badgeColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        height: 110,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: iconColor),
                ),
                if (badgeText != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: badgeBg ?? AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.workSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: badgeColor ?? AppTheme.primary,
                      ),
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        vernacularTitle,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.workSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: GoogleFonts.workSans(
                    fontSize: 10.5,
                    color: AppTheme.textMuted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── 4. Today's Milk Plan & Delivery Status Card ──
  Widget _buildTodayMilkPlanCard({
    required Customer customer,
    required bool isPaused,
    required List<DeliveryPause> activePauses,
    required List<MilkSale> todaySales,
  }) {
    final isDelivered = todaySales.isNotEmpty;
    final milkTypeLower = customer.milkType.toLowerCase();
    final String varietyLabel;
    final Color varietyBg;
    final Color varietyColor;
    if (milkTypeLower == 'cow') {
      varietyLabel = 'Cow Milk';
      varietyBg = AppTheme.cowMilkBg;
      varietyColor = AppTheme.cowMilk;
    } else if (milkTypeLower == 'buffalo') {
      varietyLabel = 'Buffalo Milk';
      varietyBg = AppTheme.buffaloMilkBg;
      varietyColor = AppTheme.buffaloMilk;
    } else {
      varietyLabel = 'Mixed';
      varietyBg = AppTheme.primaryLight;
      varietyColor = AppTheme.primary;
    }

    final shiftLower = customer.deliveryShift.toLowerCase();
    final String shiftLabel;
    if (shiftLower == 'evening') {
      shiftLabel = 'Evening';
    } else if (shiftLower == 'both') {
      shiftLabel = 'Both';
    } else {
      shiftLabel = 'Morning';
    }

    final sellerName = (customer.sellerName != null && customer.sellerName!.isNotEmpty)
        ? customer.sellerName!
        : 'Assigned Milkman';
    final sellerPhone = customer.sellerPhone;

    final todayDate = DateTime.now();
    final normalizedToday = DateTime(todayDate.year, todayDate.month, todayDate.day);
    final currentPause = activePauses
        .where((p) => p.isApproved && p.isActiveOn(normalizedToday))
        .firstOrNull;

    final double todayDeliveredLiters =
        todaySales.fold(0.0, (sum, s) => sum + s.totalLiters);
    final double todayDeliveredAmount =
        todaySales.fold(0.0, (sum, s) => sum + s.totalAmount.toDouble());
    final DateTime? latestDeliveryTime = todaySales.isNotEmpty
        ? (todaySales.first.createdAt ?? todaySales.first.saleDate)
        : null;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Milk Plan Header Row
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: varietyBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Icon(
                    Icons.water_drop_rounded,
                    color: varietyColor,
                    size: 20,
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
                        Text(
                          "Today's Milk Plan",
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: varietyBg,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            varietyLabel,
                            style: GoogleFonts.workSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: varietyColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${customer.totalDailyLiters.toStringAsFixed(1)} L/day • $shiftLabel • ₹${customer.ratePerLiter.toStringAsFixed(0)}/L',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) =>
                        ChangeDailyQuantityModal(customer: customer),
                  );
                },
                tooltip: 'Edit Daily Plan',
                icon: const Icon(Icons.edit_outlined, size: 18),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.primaryLight,
                  foregroundColor: AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Real Today's Status Banner
          if (isPaused)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.skippedBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.paused.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.pause_circle_outline_rounded,
                    color: AppTheme.paused,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Paused (दूध बंद)',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.paused,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          currentPause != null
                              ? '${DateFormat('dd MMM').format(currentPause.startDate)} – ${DateFormat('dd MMM').format(currentPause.endDate)}'
                              : 'Vacation pause active today',
                          style: GoogleFonts.workSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        _handlePauseToggle(customer, isPaused, activePauses),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.paused,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                    child: Text(
                      'Resume',
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else if (isDelivered)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppTheme.deliveredBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: AppTheme.delivered.withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.delivered,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delivered Today',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.delivered,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${todayDeliveredLiters.toStringAsFixed(1)} L • ₹${todayDeliveredAmount.toStringAsFixed(0)}',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (latestDeliveryTime != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        DateFormat('hh:mm a').format(latestDeliveryTime),
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.delivered,
                        ),
                      ),
                    ),
                ],
              ),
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
                    Icons.schedule_rounded,
                    color: AppTheme.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Scheduled for $shiftLabel',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (customer.routeName != null &&
                            customer.routeName!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            customer.routeName!,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 14),

          // Assigned Milkman Contact
          Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: AppTheme.primaryLight,
                child: Text(
                  sellerName.isNotEmpty ? sellerName[0] : 'R',
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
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
                      sellerName,
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      (customer.routeName != null && customer.routeName!.isNotEmpty)
                          ? 'Assigned Milkman • ${customer.routeName}'
                          : 'Assigned Milkman',
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: (sellerPhone != null && sellerPhone.isNotEmpty)
                    ? () => _openWhatsApp(sellerPhone, sellerName)
                    : _showPhoneUnavailableSnackBar,
                icon: const Icon(Icons.chat_bubble_outline_rounded, size: 16),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: (sellerPhone != null && sellerPhone.isNotEmpty)
                      ? AppTheme.deliveredBg
                      : AppTheme.background,
                  foregroundColor: (sellerPhone != null && sellerPhone.isNotEmpty)
                      ? AppTheme.delivered
                      : AppTheme.textMuted,
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: (sellerPhone != null && sellerPhone.isNotEmpty)
                    ? () => _makeCall(sellerPhone)
                    : _showPhoneUnavailableSnackBar,
                icon: const Icon(Icons.call_rounded, size: 16),
                constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                padding: EdgeInsets.zero,
                style: IconButton.styleFrom(
                  backgroundColor: AppTheme.background,
                  foregroundColor: (sellerPhone != null && sellerPhone.isNotEmpty)
                      ? AppTheme.textPrimary
                      : AppTheme.textMuted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── 5. Monthly Usage & Billing Card ──
  Widget _buildMonthlyBillingCard({
    required Customer customer,
    required double deliveredLiters,
    required double totalBilled,
    required double totalPaid,
    required double pendingAmount,
    required DateTime currentMonth,
  }) {
    final monthStr = DateFormat('MMMM yyyy').format(currentMonth);
    final isPaid = pendingAmount <= 0;
    final targetQuota = customer.totalDailyLiters * 30;
    final progress = targetQuota > 0
        ? (deliveredLiters / targetQuota).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'MONTHLY BILLING • $monthStr',
                style: GoogleFonts.workSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.5,
                  color: AppTheme.textSecondary,
                ),
              ),
              InkWell(
                onTap: () => context.go('/customer/analytics'),
                child: Text(
                  'Khata Ledger →',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3-Metric Strip: Total Dues, Paid, Payable
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.border),
            ),
            child: Row(
              children: [
                // 1. Total Billed
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Dues',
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
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        '${deliveredLiters.toStringAsFixed(1)}L Milk',
                        style: GoogleFonts.workSans(
                          fontSize: 9.5,
                          color: AppTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 36, color: AppTheme.divider),
                const SizedBox(width: 12),

                // 2. Paid
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Paid Settled',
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
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF10B981),
                        ),
                      ),
                      Text(
                        'Settled',
                        style: GoogleFonts.workSans(
                          fontSize: 9.5,
                          color: const Color(0xFF10B981),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(width: 1, height: 36, color: AppTheme.divider),
                const SizedBox(width: 12),

                // 3. Payable
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Payable',
                        style: GoogleFonts.workSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '₹${pendingAmount.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isPaid ? const Color(0xFF10B981) : AppTheme.primary,
                        ),
                      ),
                      Text(
                        isPaid ? 'All Clear ✓' : 'Due Soon',
                        style: GoogleFonts.workSans(
                          fontSize: 9.5,
                          color: isPaid ? const Color(0xFF10B981) : AppTheme.amber,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Consumption Goal Progress bar
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Monthly Target (${deliveredLiters.toStringAsFixed(1)} / ${targetQuota.toStringAsFixed(0)} L)',
                    style: GoogleFonts.workSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: GoogleFonts.workSans(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(9999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Instant Pay CTA with orange-glow shadow
          Container(
            width: double.infinity,
            height: 50,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primary.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ElevatedButton.icon(
              onPressed: () => _triggerUpiPay(customer, currentMonth, deliveredLiters, pendingAmount),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              icon: const Icon(Icons.bolt, size: 20),
              label: Text(
                isPaid ? 'Clear Balance (All Paid ✓)' : 'Pay Monthly Bill (Instant UPI / QR)',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Instant settlement via GPay, PhonePe, Paytm, BHIM',
              style: GoogleFonts.workSans(
                fontSize: 10.5,
                color: AppTheme.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── 6. Recent Deliveries Feed ──
  Widget _buildRecentDeliveriesFeed({required List<MilkSale> sales}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Deliveries',
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            InkWell(
              onTap: () => context.go('/customer/history'),
              child: Text(
                'See All →',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        if (sales.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: Center(
              child: Column(
                children: [
                  const Icon(
                    Icons.water_drop_outlined,
                    size: 36,
                    color: AppTheme.textMuted,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No deliveries logged yet this month',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.border),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: sales.length > 5 ? 5 : sales.length,
              separatorBuilder: (_, __) =>
                  const Divider(height: 1, color: AppTheme.divider),
              itemBuilder: (context, index) {
                final sale = sales[index];
                final isCow = sale.milkType.toLowerCase() == 'cow';
                final dateStr = _formatFriendlyDate(sale.saleDate);

                return Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      // Icon squircle (amber milk 🥛 or cyan bowl 🥣)
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: isCow
                              ? AppTheme.cowMilkBg
                              : AppTheme.buffaloMilkBg,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: Text(
                            isCow ? '🥛' : '🥣',
                            style: const TextStyle(fontSize: 18),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Date and Volume badge
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dateStr,
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isCow
                                        ? AppTheme.cowMilkBg
                                        : AppTheme.buffaloMilkBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    '${isCow ? "Cow" : "Buffalo"} ${sale.totalLiters.toStringAsFixed(1)}L',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: isCow
                                          ? AppTheme.cowMilk
                                          : AppTheme.buffaloMilk,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '• ${sale.shift.isNotEmpty ? sale.shift : 'morning'}',
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      // Status pill & Amount
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFECFDF5),
                              borderRadius: BorderRadius.circular(9999),
                            ),
                            child: Text(
                              'Delivered',
                              style: GoogleFonts.workSans(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '₹${sale.totalAmount.toStringAsFixed(0)}',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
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
