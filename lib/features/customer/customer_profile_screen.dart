import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/session_reset.dart';
import '../../services/whatsapp_share_service.dart';
import 'change_daily_quantity_modal.dart';
import 'pause_request_dialog.dart';

class CustomerProfileScreen extends ConsumerWidget {
  const CustomerProfileScreen({super.key});

  void _showPhoneUnavailableSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Delivery partner phone number is not available'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _makeCall(BuildContext context, String? phone) async {
    if (phone == null || phone.trim().isEmpty) {
      _showPhoneUnavailableSnackBar(context);
      return;
    }
    final uri = Uri.parse('tel:${phone.trim()}');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _openWhatsApp(
      BuildContext context, String? phone, String name) async {
    if (phone == null || phone.trim().isEmpty) {
      _showPhoneUnavailableSnackBar(context);
      return;
    }
    String targetPhone;
    try {
      targetPhone = WhatsappShareService.sanitizeIndianPhone(phone);
    } on FormatException {
      final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
      if (cleanPhone.isEmpty) {
        _showPhoneUnavailableSnackBar(context);
        return;
      }
      targetPhone = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;
    }
    final encodedText =
        Uri.encodeComponent('नमस्ते $name जी, मिल्कहब प्रोफ़ाइल सहायता');
    final uri = Uri.parse('https://wa.me/$targetPhone?text=$encodedText');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _showLogoutConfirmation(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'लॉग आउट की पुष्टि (Confirm Logout)',
          style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'क्या आप वास्तव में MilkHub से लॉग आउट करना चाहते हैं?',
          style: GoogleFonts.workSans(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'रद्द करें',
              style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await ref.read(authRepositoryProvider).signOut();
              invalidateSessionCaches(ref);
              if (context.mounted) {
                context.go('/login');
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.error,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: Text(
              'लॉग आउट',
              style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = AppLocalizations.of(context);
    final profileAsync = ref.watch(profileProvider);
    final customerAsync = ref.watch(currentCustomerProvider);
    final activeLocale = ref.watch(localeProvider);
    final isHindi = activeLocale.languageCode == 'hi';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.profileAndSettings,
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'प्रोफ़ाइल एवं सदस्यता प्रबंधन',
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => context.push('/notifications'),
            icon: const Icon(Icons.notifications_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── 1. Customer Identity Card ──
              profileAsync.when(
                data: (profile) {
                  final customer = customerAsync.valueOrNull;
                  final fullName = profile?.fullName ?? customer?.fullName ?? 'Customer';
                  final phone = profile?.phone ?? customer?.phone ?? 'Not set';
                  final location = (customer?.location != null && customer!.location!.isNotEmpty)
                      ? customer.location!
                      : 'Address not set';
                  final initial =
                      fullName.isNotEmpty ? fullName[0].toUpperCase() : 'C';

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.025),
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
                            // 56x56 gradient squircle avatar (#FF5C00 to #F59E0B)
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [Color(0xFFFF5C00), Color(0xFFF59E0B)],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary.withValues(alpha: 0.3),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  initial,
                                  style: GoogleFonts.workSans(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),

                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    fullName,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.workSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    phone,
                                    style: GoogleFonts.workSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Doorstep Address Pill
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 7),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8F9FA),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.location_on_rounded,
                                  size: 14, color: AppTheme.primary),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  location,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.workSans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox(height: 100),
                error: (e, _) => const SizedBox(),
              ),
              const SizedBox(height: 16),

              // ── 2. Active Subscription Card ──
              customerAsync.when(
                data: (customer) {
                  final dailyQty = customer?.totalDailyLiters ?? 0.0;
                  final milkType = customer?.milkType ?? 'cow';
                  final isCow = milkType.toLowerCase() == 'cow';
                  final rate = customer?.ratePerLiter.toDouble() ?? 0.0;
                  final dailyCost = dailyQty * rate;

                  return Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: AppTheme.border),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.025),
                          blurRadius: 10,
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
                              loc.activeDailyPlan,
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppTheme.deliveredBg,
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Text(
                                'Active (सक्रिय)',
                                style: GoogleFonts.workSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.delivered,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Milk Type Tag & Quantity Rate
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: isCow
                                    ? const Color(0xFFFEF3C7)
                                    : const Color(0xFFCFFAFE),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isCow ? 'Cow Milk (गाय)' : 'Buffalo Milk (भैंस)',
                                style: GoogleFonts.workSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: isCow
                                      ? const Color(0xFFD97706)
                                      : const Color(0xFF06B6D4),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${dailyQty.toStringAsFixed(1)}L Fresh Daily • ₹${rate.toStringAsFixed(0)}/L',
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${customer?.deliveryShift ?? "morning"} शिफ्ट • ₹${dailyCost.toStringAsFixed(0)}/दिन',
                          style: GoogleFonts.workSans(
                            fontSize: 11.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Action Buttons: Change Quantity & Pause Milk
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => ChangeDailyQuantityModal(
                                      customer: customer,
                                    ),
                                  );
                                },
                                icon: const Icon(Icons.edit_note, size: 16),
                                label: Text(
                                  loc.changeQuantity,
                                  style: GoogleFonts.workSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.primary,
                                  side:
                                      const BorderSide(color: AppTheme.primary),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () {
                                  if (customer != null) {
                                    PauseRequestDialog.show(
                                      context: context,
                                      customerId: customer.id,
                                      customerName: customer.fullName,
                                    );
                                  }
                                },
                                icon: const Icon(Icons.beach_access, size: 16),
                                label: Text(
                                  'दूध बंद करें',
                                  style: GoogleFonts.workSans(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppTheme.textPrimary,
                                  side:
                                      const BorderSide(color: AppTheme.border),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                      vertical: 10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox(height: 140),
                error: (e, _) => const SizedBox(),
              ),
              const SizedBox(height: 16),

              // ── 3. Assigned Milkman Card ──
              customerAsync.when(
                data: (customer) {
                  final milkmanName = (customer?.sellerName != null &&
                          customer!.sellerName!.isNotEmpty)
                      ? customer.sellerName!
                      : (customer?.sellerId != null &&
                              customer!.sellerId!.isNotEmpty)
                          ? 'Assigned Milkman'
                          : 'Not assigned';
                  final sellerPhone = customer?.sellerPhone;
                  final route = (customer?.routeName != null &&
                          customer!.routeName!.isNotEmpty)
                      ? customer.routeName!
                      : 'No route assigned';

                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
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
                        CircleAvatar(
                          radius: 22,
                          backgroundColor: AppTheme.primaryLight,
                          child: Text(
                            milkmanName.isNotEmpty ? milkmanName[0] : 'D',
                            style: GoogleFonts.workSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                milkmanName,
                                style: GoogleFonts.workSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '$route • ${customer?.deliveryShift ?? "morning"}',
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
                              ? () => _openWhatsApp(context, sellerPhone, milkmanName)
                              : () => _showPhoneUnavailableSnackBar(context),
                          icon: const Icon(Icons.chat_bubble_outline_rounded,
                              size: 18),
                          style: IconButton.styleFrom(
                            backgroundColor:
                                (sellerPhone != null && sellerPhone.isNotEmpty)
                                    ? AppTheme.deliveredBg
                                    : AppTheme.background,
                            foregroundColor:
                                (sellerPhone != null && sellerPhone.isNotEmpty)
                                    ? AppTheme.delivered
                                    : AppTheme.textMuted,
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: (sellerPhone != null && sellerPhone.isNotEmpty)
                              ? () => _makeCall(context, sellerPhone)
                              : () => _showPhoneUnavailableSnackBar(context),
                          icon: const Icon(Icons.call_rounded, size: 18),
                          style: IconButton.styleFrom(
                            backgroundColor: AppTheme.background,
                            foregroundColor:
                                (sellerPhone != null && sellerPhone.isNotEmpty)
                                    ? AppTheme.textPrimary
                                    : AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () => const SizedBox(),
                error: (e, _) => const SizedBox(),
              ),
              const SizedBox(height: 16),

              // ── 4. Shortcut Tiles Group ──
              // Tile A: Billing & Khata Statement
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: ListTile(
                  onTap: () => context.go('/customer/analytics'),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_long_rounded,
                        color: AppTheme.primary, size: 20),
                  ),
                  title: Text(
                    'Billing & Khata Statement',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    'मासिक हिसाब एवं पासबुक',
                    style: GoogleFonts.workSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      size: 18, color: AppTheme.textSecondary),
                ),
              ),

              // Tile C: Help & Customer Care (मदद 24x7)
              Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: ListTile(
                  onTap: () => _makeCall(
                    context,
                    customerAsync.valueOrNull?.sellerPhone,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.support_agent_rounded,
                        color: Color(0xFF2563EB), size: 20),
                  ),
                  title: Text(
                    'Help & Customer Care (मदद 24x7)',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    (customerAsync.valueOrNull?.sellerPhone != null &&
                            customerAsync.valueOrNull!.sellerPhone!.isNotEmpty)
                        ? 'Call delivery partner: ${customerAsync.valueOrNull!.sellerPhone}'
                        : 'Contact your dairy / delivery partner',
                    style: GoogleFonts.workSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      size: 18, color: AppTheme.textSecondary),
                ),
              ),

              // Tile D: Language Toggle
              Container(
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                ),
                child: ListTile(
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.language_rounded,
                        color: AppTheme.primary, size: 20),
                  ),
                  title: Text(
                    'Language / भाषा',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  subtitle: Text(
                    isHindi ? 'हिन्दी (Hindi)' : 'English',
                    style: GoogleFonts.workSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  trailing: Switch(
                    value: isHindi,
                    onChanged: (val) {
                      ref.read(localeProvider.notifier).toggleLocale();
                    },
                    activeThumbColor: AppTheme.primary,
                  ),
                ),
              ),

              // ── 5. Log Out Button ──
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: () => _showLogoutConfirmation(context, ref),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.error,
                    backgroundColor: const Color(0xFFFEF2F2),
                    side: BorderSide(
                        color: AppTheme.error.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: Text(
                    loc.logoutOfMilkhub,
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),

              // Bottom Dock Clearance
              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }
}
