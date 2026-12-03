import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../config/theme.dart';
import 'request_extra_milk_modal.dart';

class CustomerShell extends StatelessWidget {
  final Widget child;
  const CustomerShell({super.key, required this.child});

  int _getIndex(BuildContext context) {
    try {
      final loc = GoRouterState.of(context).matchedLocation;
      if (loc == '/customer') return 0;
      if (loc == '/calendar') return 1;
      if (loc == '/customer/history') return 1;
      if (loc == '/customer/analytics') return 3;
      if (loc == '/customer/profile') return 4;
    } catch (_) {
      return 0;
    }
    return 0;
  }

  void _onTap(BuildContext context, int index) {
    switch (index) {
      case 0:
        context.go('/customer');
        break;
      case 1:
        context.go('/customer/history');
        break;
      case 2:
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const RequestExtraMilkModal(),
        );
        break;
      case 3:
        context.go('/customer/analytics');
        break;
      case 4:
        context.go('/customer/profile');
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
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 380),
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.charcoal,
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(
                      color: const Color(0xFF2A2E35),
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
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: [
                      // Tab 0: Home
                      Expanded(
                        child: _buildNavItem(
                          context: context,
                          icon: Icons.home_rounded,
                          isSelected: currentIndex == 0,
                          onTap: () => _onTap(context, 0),
                        ),
                      ),
                      // Tab 1: Calendar / Schedule
                      Expanded(
                        child: _buildNavItem(
                          context: context,
                          icon: Icons.calendar_month_outlined,
                          isSelected: currentIndex == 1,
                          onTap: () => _onTap(context, 1),
                        ),
                      ),
                      // Tab 2 (Center FAB): Elevated orange button (50x50)
                      Transform.translate(
                        offset: const Offset(0, -8),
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
                                  color: AppTheme.primary.withValues(alpha: 0.4),
                                  blurRadius: 14,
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
                      // Tab 3: Khata & Analytics
                      Expanded(
                        child: _buildNavItem(
                          context: context,
                          icon: Icons.receipt_long_outlined,
                          isSelected: currentIndex == 3,
                          onTap: () => _onTap(context, 3),
                        ),
                      ),
                      // Tab 4: Profile
                      Expanded(
                        child: _buildNavItem(
                          context: context,
                          icon: Icons.person_outline_rounded,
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
        ],
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: isSelected ? AppTheme.primary : Colors.grey.shade400,
              size: 22,
            ),
            const SizedBox(height: 4),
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
