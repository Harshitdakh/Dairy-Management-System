import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../config/theme.dart';
import '../../providers/auth_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/session_reset.dart';

class AdminProfileScreen extends ConsumerStatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  ConsumerState<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends ConsumerState<AdminProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(profileProvider);
    final profile = profileAsync.valueOrNull;
    final locale = ref.watch(localeProvider);
    final isHindi = locale.languageCode == 'hi';

    final displayName = (profile?.fullName != null && profile!.fullName.isNotEmpty)
        ? profile.fullName
        : 'Admin';
    final displayPhone = (profile?.phone != null && profile!.phone!.isNotEmpty)
        ? profile.phone!
        : 'Not set';
    final authEmail = ref.read(authRepositoryProvider).currentUser?.email ?? '';
    final activeRole = profile?.role ?? 'admin';

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Admin Profile (मालिक प्रोफ़ाइल)',
                style: GoogleFonts.workSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Central Depot Account & App Settings',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 20),

              // ── Header Card ──
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppTheme.primaryLight,
                      child: Text(
                        displayName.isNotEmpty ? displayName.substring(0, 1).toUpperCase() : 'A',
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
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  displayName,
                                  style: GoogleFonts.workSans(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryLight,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  'ADMIN / OWNER',
                                  style: GoogleFonts.workSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.phone_outlined, size: 13, color: AppTheme.textSecondary),
                              const SizedBox(width: 4),
                              Text(
                                displayPhone,
                                style: GoogleFonts.workSans(fontSize: 12, color: AppTheme.textSecondary),
                              ),
                            ],
                          ),
                          if (authEmail.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(Icons.email_outlined, size: 13, color: AppTheme.textSecondary),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    authEmail,
                                    style: GoogleFonts.workSans(fontSize: 12, color: AppTheme.textSecondary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Settings List ──
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Language
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.language_rounded, color: AppTheme.primary, size: 20),
                      ),
                      title: Text(
                        isHindi ? 'भाषा (Language)' : 'Language (भाषा)',
                        style: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        isHindi ? 'वर्तमान: हिन्दी (Hindi)' : 'Current: English',
                        style: GoogleFonts.workSans(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'en',
                            label: Text('EN', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                          ButtonSegment(
                            value: 'hi',
                            label: Text('हि', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ),
                        ],
                        selected: {isHindi ? 'hi' : 'en'},
                        onSelectionChanged: (val) {
                          ref.read(localeProvider.notifier).setLocale(Locale(val.first));
                        },
                        showSelectedIcon: false,
                        style: SegmentedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    const Divider(height: 1, indent: 56),

                    // Notifications
                    ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.cyan.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.notifications_outlined, color: AppTheme.cyan, size: 20),
                      ),
                      title: Text(
                        'Notifications & Alerts',
                        style: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                      subtitle: Text(
                        'Depot reminders & dispatch notices',
                        style: GoogleFonts.workSans(fontSize: 12, color: AppTheme.textSecondary),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                      onTap: () => context.push('/notifications'),
                    ),
                    if (kDebugMode) ...[
                      const Divider(height: 1, indent: 56),

                      // Role Switcher (Debug Testing Only)
                      ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.switch_account_rounded, color: AppTheme.amber, size: 20),
                        ),
                        title: Text(
                          'Role Switcher (Testing)',
                          style: GoogleFonts.workSans(fontWeight: FontWeight.w600, fontSize: 14),
                        ),
                        subtitle: Text(
                          'Current: ${_formatRoleName(activeRole)}',
                          style: GoogleFonts.workSans(fontSize: 12, color: AppTheme.textSecondary),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
                        onTap: () => _showRoleSwitcherSheet(context, activeRole),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Log Out Button ──
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => _showLogoutDialog(context),
                  icon: const Icon(Icons.logout_rounded, color: AppTheme.error, size: 18),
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
          ),
        ),
      ),
    );
  }

  String _formatRoleName(String role) {
    switch (role.toLowerCase()) {
      case 'seller':
        return 'Delivery Partner / Rider (वितरक)';
      case 'customer':
        return 'Customer (ग्राहक)';
      case 'admin':
      default:
        return 'Admin / Dairy Owner (मालिक)';
    }
  }

  void _showRoleSwitcherSheet(BuildContext context, String currentRole) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              'Switch Testing Persona (भूमिका परीक्षण)',
              style: GoogleFonts.workSans(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Switch role instantly to test operational app workflows',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            _personaTile(
              context: ctx,
              emoji: '👑',
              title: 'Admin / Dairy Owner',
              subtitle: 'मालिक एवं संचालक • admin@milkhub.io',
              isActive: currentRole == 'admin',
              onTap: () {
                Navigator.pop(ctx);
                _switchPersona(
                  email: 'admin@milkhub.io',
                  password: 'password123',
                  roleName: 'Admin',
                  targetRoute: '/admin',
                );
              },
            ),
            const SizedBox(height: 8),

            _personaTile(
              context: ctx,
              emoji: '🚴',
              title: 'Delivery Partner / Rider',
              subtitle: 'दूध वितरक • seller@milkhub.in',
              isActive: currentRole == 'seller',
              onTap: () {
                Navigator.pop(ctx);
                _switchPersona(
                  email: 'seller@milkhub.in',
                  password: 'password123',
                  roleName: 'Delivery Partner',
                  targetRoute: '/seller',
                );
              },
            ),
            const SizedBox(height: 8),

            _personaTile(
              context: ctx,
              emoji: '🏡',
              title: 'Customer / Consumer',
              subtitle: 'ग्राहक / उपभोक्ता • customer@milkhub.in',
              isActive: currentRole == 'customer',
              onTap: () {
                Navigator.pop(ctx);
                _switchPersona(
                  email: 'customer@milkhub.in',
                  password: 'password123',
                  roleName: 'Customer',
                  targetRoute: '/customer',
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _personaTile({
    required BuildContext context,
    required String emoji,
    required String title,
    required String subtitle,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isActive ? AppTheme.primaryLight.withValues(alpha: 0.3) : AppTheme.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActive ? AppTheme.primary : AppTheme.border,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: ListTile(
        onTap: onTap,
        leading: Text(emoji, style: const TextStyle(fontSize: 22)),
        title: Text(
          title,
          style: GoogleFonts.workSans(fontWeight: FontWeight.w700, fontSize: 14),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.workSans(fontSize: 11, color: AppTheme.textSecondary),
        ),
        trailing: isActive
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.deliveredBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'Active',
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.delivered,
                  ),
                ),
              )
            : const Icon(Icons.chevron_right_rounded, color: AppTheme.textSecondary),
      ),
    );
  }

  Future<void> _switchPersona({
    required String email,
    required String password,
    required String roleName,
    required String targetRoute,
  }) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      await ref.read(authRepositoryProvider).signIn(
            email: email,
            password: password,
          );
      await ref.read(authRepositoryProvider).setRememberMe(true);
      invalidateSessionCaches(ref);

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Switched to $roleName Mode!'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        context.go(targetRoute);
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to switch persona: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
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
