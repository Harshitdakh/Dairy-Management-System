import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/session_reset.dart';

class SellerProfileScreen extends ConsumerStatefulWidget {
  const SellerProfileScreen({super.key});

  @override
  ConsumerState<SellerProfileScreen> createState() =>
      _SellerProfileScreenState();
}

class _SellerProfileScreenState extends ConsumerState<SellerProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final sellerAsync = ref.watch(currentSellerProvider);
    final locale = ref.watch(localeProvider);
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final isHindi = locale.languageCode == 'hi';

    final profile = profileAsync.valueOrNull;
    final seller = sellerAsync.valueOrNull;

    final rawName = (profile?.fullName.trim().isNotEmpty ?? false)
        ? profile!.fullName.trim()
        : (seller?.fullName?.trim().isNotEmpty ?? false)
            ? seller!.fullName!.trim()
            : 'Seller';
    final displayName = rawName;
    final initial = displayName.trim().isNotEmpty
        ? displayName.trim()[0].toUpperCase()
        : 'S';

    final displayPhone = (profile?.phone?.trim().isNotEmpty ?? false)
        ? profile!.phone!.trim()
        : (seller?.phone?.trim().isNotEmpty ?? false)
            ? seller!.phone!.trim()
            : 'Not set';

    String authEmail = '';
    try {
      authEmail = ref.read(authRepositoryProvider).currentUser?.email ?? '';
    } catch (_) {
      // Supabase may not be initialized in isolated widget tests.
    }

    final sellerStatus = (seller?.status.trim().isNotEmpty ?? false)
        ? seller!.status.trim().toUpperCase()
        : 'ACTIVE';
    final isSellerActive = sellerStatus == 'ACTIVE';
    final assignedRoute = (seller?.routeName.trim().isNotEmpty ?? false)
        ? seller!.routeName.trim()
        : 'Unassigned Route';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Partner Profile',
                style: GoogleFonts.workSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Delivery Partner Account & App Settings',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              if (profileAsync.isLoading && profile == null)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: CircularProgressIndicator(),
                  ),
                )
              else ...[
                // ── Identity Header Card (20px squircle) ──
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: AppTheme.primaryLight,
                            child: Text(
                              initial,
                              style: GoogleFonts.workSans(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.workSans(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryLight,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        'DELIVERY PARTNER',
                                        style: GoogleFonts.workSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: AppTheme.primary,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isSellerActive
                                            ? AppTheme.deliveredBg
                                            : AppTheme.cowMilkBg,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        sellerStatus,
                                        style: GoogleFonts.workSans(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: isSellerActive
                                              ? AppTheme.delivered
                                              : AppTheme.amber,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        child: Divider(height: 1, color: AppTheme.border),
                      ),
                      _IdentityDetailRow(
                        icon: Icons.route_rounded,
                        label: 'Assigned Route',
                        value: assignedRoute,
                      ),
                      const SizedBox(height: 8),
                      _IdentityDetailRow(
                        icon: Icons.phone_outlined,
                        label: 'Phone',
                        value: displayPhone,
                      ),
                      const SizedBox(height: 8),
                      _IdentityDetailRow(
                        icon: Icons.email_outlined,
                        label: 'Email',
                        value: authEmail.isNotEmpty ? authEmail : 'Not set',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // ── Settings & Shortcuts Card (20px squircle) ──
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.border),
                    boxShadow: AppTheme.cardShadow,
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        leading: _MenuIconBox(
                          icon: Icons.language_rounded,
                          color: AppTheme.primary,
                          bgColor: AppTheme.primaryLight,
                        ),
                        title: Text(
                          isHindi ? 'भाषा (Language)' : 'Language (भाषा)',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          isHindi
                              ? 'वर्तमान: हिन्दी (Hindi)'
                              : 'Current: English',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        trailing: SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'en',
                              label: Text(
                                'EN',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ButtonSegment(
                              value: 'hi',
                              label: Text(
                                'हि',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                          selected: {isHindi ? 'hi' : 'en'},
                          onSelectionChanged: (val) {
                            ref
                                .read(localeProvider.notifier)
                                .setLocale(Locale(val.first));
                          },
                          showSelectedIcon: false,
                          style: SegmentedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: _MenuIconBox(
                          icon: Icons.notifications_outlined,
                          color: AppTheme.cyan,
                          bgColor: AppTheme.buffaloMilkBg,
                        ),
                        title: Text(
                          'Notifications',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Route updates & pause requests',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (unreadCount > 0)
                              Container(
                                margin: const EdgeInsets.only(right: 6),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  unreadCount > 9 ? '9+' : '$unreadCount',
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppTheme.textSecondary,
                            ),
                          ],
                        ),
                        onTap: () => context.push('/notifications'),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: _MenuIconBox(
                          icon: Icons.explore_outlined,
                          color: AppTheme.amber,
                          bgColor: AppTheme.cowMilkBg,
                        ),
                        title: Text(
                          'Explore Products',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'Dairy catalog & rates',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary,
                        ),
                        onTap: () => context.push('/explore-products'),
                      ),
                      const Divider(height: 1, indent: 56),
                      ListTile(
                        leading: _MenuIconBox(
                          icon: Icons.calendar_month_rounded,
                          color: AppTheme.delivered,
                          bgColor: AppTheme.deliveredBg,
                        ),
                        title: Text(
                          'Monthly Delivery Calendar',
                          style: GoogleFonts.workSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          'View day-by-day delivery ledger',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppTheme.textSecondary,
                        ),
                        onTap: () => context.push('/calendar'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ── Log Out Button ──
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.tonalIcon(
                    onPressed: () => _showLogoutDialog(context),
                    icon: const Icon(
                      Icons.logout_rounded,
                      color: AppTheme.error,
                      size: 18,
                    ),
                    label: Text(
                      'Log Out / लॉग आउट',
                      style: GoogleFonts.workSans(
                        color: AppTheme.error,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.error.withValues(alpha: 0.08),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 110),
            ],
          ),
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log Out / लॉग आउट',
          style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Are you sure you want to log out of MilkHub?',
          style: GoogleFonts.workSans(fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel / रद्द करें',
              style: GoogleFonts.workSans(color: AppTheme.textSecondary),
            ),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              final repo = ref.read(authRepositoryProvider);
              await repo.signOut();
              invalidateSessionCaches(ref);
              if (context.mounted) {
                context.go('/login');
              }
            },
            style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
            child: Text(
              'Log Out',
              style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityDetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _IdentityDetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 15, color: AppTheme.textSecondary),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.workSans(
            fontSize: 12,
            color: AppTheme.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        Expanded(
          child: Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
              fontSize: 12,
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuIconBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _MenuIconBox({
    required this.icon,
    required this.color,
    required this.bgColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
