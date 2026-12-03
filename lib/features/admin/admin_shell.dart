import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme.dart';

class AdminShell extends StatelessWidget {
  final Widget child;
  const AdminShell({super.key, required this.child});

  int _getIndex(BuildContext context) {
    final loc = GoRouterState.of(context).matchedLocation;
    if (loc == '/admin') return 0;
    if (loc.startsWith('/admin/routes')) return 1;
    if (loc.startsWith('/admin/analytics')) return 3;
    if (loc.startsWith('/admin/profile')) return 4;
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/admin');
        break;
      case 1:
        context.go('/admin/routes');
        break;
      case 2:
        _showQuickActionSheet(context);
        break;
      case 3:
        context.go('/admin/analytics');
        break;
      case 4:
        context.go('/admin/profile');
        break;
    }
  }

  void _showQuickActionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _QuickActionLauncherSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = _getIndex(context);

    return Scaffold(
      body: Stack(
        children: [
          child,
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Container(
                    height: 66,
                    decoration: BoxDecoration(
                      color: AppTheme.charcoal,
                      borderRadius: BorderRadius.circular(36),
                      border: Border.all(
                        color: AppTheme.borderDark,
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.35),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        // 0. Home
                        _buildNavItem(
                          icon: Icons.grid_view_rounded,
                          label: 'Home',
                          isSelected: currentIndex == 0,
                          onTap: () => _onTap(context, 0),
                        ),
                        // 1. Routes
                        _buildNavItem(
                          icon: Icons.alt_route_rounded,
                          label: 'Routes',
                          isSelected: currentIndex == 1,
                          onTap: () => _onTap(context, 1),
                        ),
                        // 2. Elevated Center FAB (+)
                        Transform.translate(
                          offset: const Offset(0, -10),
                          child: GestureDetector(
                            onTap: () => _onTap(context, 2),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              width: 50,
                              height: 50,
                              decoration: BoxDecoration(
                                color: AppTheme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.charcoal,
                                  width: 4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.primary.withValues(alpha: 0.45),
                                    blurRadius: 16,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.add_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                          ),
                        ),
                        // 3. Ledger / Khata
                        _buildNavItem(
                          icon: Icons.account_balance_wallet_rounded,
                          label: 'Ledger',
                          isSelected: currentIndex == 3,
                          onTap: () => _onTap(context, 3),
                        ),
                        // 4. Admin Hub
                        _buildNavItem(
                          icon: Icons.admin_panel_settings_rounded,
                          label: 'Admin',
                          isSelected: currentIndex == 4,
                          onTap: () => _onTap(context, 4),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final color = isSelected ? AppTheme.primary : AppTheme.textMuted;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 2),
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(height: 3),
            if (isSelected)
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: AppTheme.primary,
                  shape: BoxShape.circle,
                ),
              )
            else
              const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }
}

class _QuickActionLauncherSheet extends StatelessWidget {
  const _QuickActionLauncherSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: AppTheme.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.bolt_rounded, color: AppTheme.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Text(
                'Quick Actions',
                style: GoogleFonts.workSans(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _QuickOptionTile(
            icon: Icons.people_alt_rounded,
            iconColor: AppTheme.delivered,
            iconBg: AppTheme.deliveredBg,
            title: 'Customer Directory (सभी ग्राहक)',
            subtitle: 'View, search, edit & filter all customer accounts',
            onTap: () {
              Navigator.pop(context);
              context.push('/admin/customers');
            },
          ),
          const SizedBox(height: 10),
          _QuickOptionTile(
            icon: Icons.person_add_rounded,
            iconColor: AppTheme.primary,
            iconBg: AppTheme.primaryLight,
            title: 'Add Customer',
            subtitle: 'New doorstep subscription profile',
            onTap: () {
              Navigator.pop(context);
              context.push('/admin/add-customer');
            },
          ),
          const SizedBox(height: 10),
          _QuickOptionTile(
            icon: Icons.two_wheeler_rounded,
            iconColor: AppTheme.cyan,
            iconBg: AppTheme.buffaloMilkBg,
            title: 'Add Delivery Partner',
            subtitle: 'Register rider & assign route vehicle',
            onTap: () {
              Navigator.pop(context);
              context.push('/admin/add-seller');
            },
          ),
          const SizedBox(height: 10),
          _QuickOptionTile(
            icon: Icons.water_drop_rounded,
            iconColor: AppTheme.amber,
            iconBg: AppTheme.cowMilkBg,
            title: 'Assign Daily Milk Stock',
            subtitle: 'Morning depot inventory to riders',
            onTap: () {
              Navigator.pop(context);
              context.push('/admin/assign-milk');
            },
          ),
          const SizedBox(height: 10),
          _QuickOptionTile(
            icon: Icons.alt_route_rounded,
            iconColor: AppTheme.success,
            iconBg: AppTheme.deliveredBg,
            title: 'Manage Routes',
            subtitle: 'Optimized stops & delivery sequences',
            onTap: () {
              Navigator.pop(context);
              context.push('/admin/routes');
            },
          ),
        ],
      ),
    );
  }
}

class _QuickOptionTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _QuickOptionTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.workSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.workSans(
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppTheme.textMuted,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
