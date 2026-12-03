import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/auth_provider.dart';
import 'milk_hub_splash_painter.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  Timer? _startDelayTimer;
  String? _resolvedRoute;
  bool _animationCompleted = false;
  bool _navigated = false;

  static double _remap(double t, double startMs, double endMs) {
    final ms = t * 2971.0;
    if (ms <= startMs) return 0.0;
    if (ms >= endMs) return 1.0;
    return (ms - startMs) / (endMs - startMs);
  }

  static double _lerp(double a, double b, double t) => a + (b - a) * t;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: kMilkHubSplashBg,
        systemNavigationBarIconBrightness: Brightness.dark,
      ),
    );

    _controller = AnimationController(
      duration: kSplashAnimDuration,
      vsync: this,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _animationCompleted = true;
        _tryNavigate();
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startDelayTimer = Timer(const Duration(milliseconds: 80), () {
        if (mounted) {
          _controller.forward();
        }
      });
    });

    _bootstrapNavigation();
  }

  void _tryNavigate() {
    if (_navigated ||
        !mounted ||
        !_animationCompleted ||
        _resolvedRoute == null) {
      return;
    }
    _navigated = true;
    context.go(_resolvedRoute!);
  }

  Future<void> _bootstrapNavigation() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final onboardingDone = prefs.getBool('onboarding_done') ?? false;
      if (!onboardingDone) {
        _resolvedRoute = '/onboarding';
        _tryNavigate();
        return;
      }

      final authRepo = ref.read(authRepositoryProvider);
      final rememberMe = await authRepo.getRememberMe();
      if (!mounted) return;

      if (!rememberMe) {
        final hasUser = authRepo.currentUser != null;
        if (hasUser) {
          try {
            await authRepo.signOut();
          } catch (_) {}
        }
        _resolvedRoute = '/login';
        _tryNavigate();
        return;
      }

      final profile = await authRepo.getProfile();
      if (!mounted) return;

      if (profile == null) {
        _resolvedRoute = '/login';
        _tryNavigate();
        return;
      }
      _redirectByRole(profile.role);
    } catch (e) {
      debugPrint('Bootstrap navigation error: $e');
      _resolvedRoute = '/login';
      _tryNavigate();
    }
  }

  void _redirectByRole(String role) {
    switch (role) {
      case 'admin':
        _resolvedRoute = '/admin';
        break;
      case 'seller':
        _resolvedRoute = '/seller';
        break;
      case 'customer':
        _resolvedRoute = '/customer';
        break;
      default:
        _resolvedRoute = '/login';
    }
    _tryNavigate();
  }

  @override
  void dispose() {
    _startDelayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tagline = l10n.appTagline;
    final width = MediaQuery.sizeOf(context).width;
    final s = (width / kRefWidthDp).clamp(0.75, 1.35);

    return Scaffold(
      backgroundColor: kMilkHubSplashBg,
      body: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;
          final ms = progress * 2971.0;

          final logoAlpha =
              Curves.easeOut.transform(_remap(progress, 1745.0, 2050.0));
          final taglineAlpha =
              Curves.easeOut.transform(_remap(progress, 2450.0, 2600.0));

          double lockupScale = 1.0;
          if (ms >= 2705.0 && ms < 2788.0) {
            final t = Curves.easeOut.transform(_remap(progress, 2705.0, 2788.0));
            lockupScale = _lerp(1.0, 1.20, t);
          } else if (ms >= 2788.0) {
            final t = Curves.easeIn.transform(_remap(progress, 2788.0, 2971.0));
            lockupScale = _lerp(1.20, 0.0, t);
          }

          return Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: MilkHubSplashPainter(progress: progress),
              ),
              Center(
                child: Transform.scale(
                  scale: lockupScale,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Opacity(
                        opacity: logoAlpha,
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 180 * s,
                          height: 180 * s,
                          fit: BoxFit.contain,
                          color: kMilkHubSplashBg,
                          colorBlendMode: BlendMode.multiply,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            width: 180 * s,
                            height: 180 * s,
                            alignment: Alignment.center,
                            color: AppTheme.primaryLight,
                            child: Icon(
                              Icons.water_drop,
                              size: 64 * s,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(height: 12 * s),
                      Opacity(
                        opacity: taglineAlpha,
                        child: Text(
                          tagline,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.workSans(
                            fontSize: 15 * s,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
