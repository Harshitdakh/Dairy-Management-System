import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme.dart';

class SellerShell extends StatelessWidget {
  final Widget child;
  const SellerShell({super.key, required this.child});

  int _getIndex(BuildContext context) {
    try {
      final loc = GoRouterState.of(context).matchedLocation;
      if (loc == '/seller') return 0;
      if (loc.startsWith('/seller/customers')) return 1;
      if (loc.startsWith('/seller/analytics')) return 3;
      if (loc.startsWith('/seller/profile')) return 4;
    } catch (_) {
      // Fallback when rendered outside GoRouter (e.g., isolated widget tests)
    }
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/seller');
        break;
      case 1:
        context.go('/seller/customers');
        break;
      case 2:
        context.push('/seller/record-sale');
        break;
      case 3:
        context.go('/seller/analytics');
        break;
      case 4:
        context.go('/seller/profile');
        break;
    }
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
                  constraints: const BoxConstraints(maxWidth: 400),
                  child: Container(
                    height: 64,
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
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(
                      children: [
                        // 0. Home
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.grid_view_rounded,
                            label: 'Home',
                            isSelected: currentIndex == 0,
                            onTap: () => _onTap(context, 0),
                          ),
                        ),
                        // 1. Route
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.alt_route_rounded,
                            label: 'Route',
                            isSelected: currentIndex == 1,
                            onTap: () => _onTap(context, 1),
                          ),
                        ),
                        // 2. Elevated Center FAB (+)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Transform.translate(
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
                                    width: 3.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppTheme.primary
                                          .withValues(alpha: 0.42),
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
                        ),
                        // 3. Stats
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.bar_chart_rounded,
                            label: 'Stats',
                            isSelected: currentIndex == 3,
                            onTap: () => _onTap(context, 3),
                          ),
                        ),
                        // 4. Profile
                        Expanded(
                          child: _buildNavItem(
                            icon: Icons.person_outline_rounded,
                            label: 'Profile',
                            isSelected: currentIndex == 4,
                            onTap: () => _onTap(context, 4),
                          ),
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
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 21),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: isSelected ? AppTheme.primary : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
