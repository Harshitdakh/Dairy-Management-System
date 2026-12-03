import 'dart:math' as math;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../providers/locale_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Drag? _drag;

  @override
  void dispose() {
    _drag?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    if (_pageController.hasClients) {
      _drag = _pageController.position.drag(details, () {
        _drag = null;
      });
    }
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    _drag?.update(details);
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    _drag?.end(details);
    _drag = null;
  }

  void _handleHorizontalDragCancel() {
    _drag?.cancel();
    _drag = null;
  }

  Future<void> _completeOnboarding() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('onboarding_done', true);
    } catch (_) {}
    if (!mounted) return;
    context.go('/login');
  }

  void _nextPage() {
    if (_currentPage < 2) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentLocale = ref.watch(localeProvider);
    final isHi = currentLocale.languageCode == 'hi';
    final screenWidth = MediaQuery.sizeOf(context).width;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomPadding = math.max(bottomInset + 8, 16.0);
    final isCompact = screenHeight < 680;

    return Scaffold(
      backgroundColor: const Color(0xFFFF5416),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFF5919),
              Color(0xFFFF5416),
              Color(0xFFF94706),
            ],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _buildTopBar(isHi),
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    return _buildHeroSection(index);
                  },
                ),
              ),
              _buildBottomCard(isHi, isCompact, screenWidth, bottomPadding),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(bool isHi) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Skip Button
          InkWell(
            onTap: _completeOnboarding,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Text(
                isHi ? 'छोड़ें' : 'SKIP',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.90),
                  letterSpacing: 0.8,
                ),
              ),
            ),
          ),

          // Glassmorphic Bilingual Switcher
          InkWell(
            onTap: () {
              ref
                  .read(localeProvider.notifier)
                  .setLocale(Locale(isHi ? 'en' : 'hi'));
            },
            borderRadius: BorderRadius.circular(9999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.language_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 5),
                  if (!isHi) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'EN',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF292524),
                          height: 1,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(
                        '/',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Text(
                      'हि',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                  ] else ...[
                    Text(
                      'EN',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Text(
                        '/',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.60),
                          fontSize: 10,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'हि',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFF292524),
                          height: 1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  (String, String) _getStepText(int stepIndex, bool isHi) {
    switch (stepIndex) {
      case 0:
        return (
          isHi
              ? 'ताज़ा दूध, हर सुबह\nयहाँ से शुरू'
              : 'Your Fresh Morning\nBegins Here',
          isHi
              ? '100% शुद्ध, फार्म से सीधे आपके घर तक रोज़ सुबह 6:30 बजे तक दूध वितरण।'
              : '100% pure, farm-sourced pasteurized milk delivered straight to your door by 6:30 AM every day.',
        );
      case 1:
        return (
          isHi
              ? 'लचीला दैनिक खाता एवं\n1-टैप में दूध बंद'
              : 'Flexible Daily Khata &\n1-Tap Pause',
          isHi
              ? 'शहर से बाहर जा रहे हैं? रात 10 बजे से पहले 1-टैप में दूध बंद करें। सुबह का हिसाब और मासिक बिल आसानी से देखें।'
              : 'Going out of town? Pause deliveries with a single tap before 10 PM. Track every morning drop and monthly bill seamlessly.',
        );
      case 2:
      default:
        return (
          isHi
              ? 'सुबह 6:30 बजे तक\nताज़ा दूध वितरण'
              : 'Fresh Milk Delivered\nBy 6:30 AM',
          isHi
              ? 'लैब-परीक्षित शुद्ध दूध आपके दरवाज़े पर आपके जागने से पहले। आसान मासिक सदस्यता।'
              : 'Lab-tested pure unadulterated milk silently placed on your doorstep before you wake up. Easy monthly subscriptions.',
        );
    }
  }

  Widget _buildHeroSection(int index) {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        double page = _currentPage.toDouble();
        if (_pageController.hasClients &&
            _pageController.position.hasContentDimensions) {
          page = _pageController.page ?? _currentPage.toDouble();
        }
        final diff = page - index;
        final factor = (1.0 - diff.abs()).clamp(0.0, 1.0);
        final scale = (1.0 - (diff.abs() * 0.12)).clamp(0.88, 1.0);
        final opacity = factor;
        final parallaxOffset = diff * 35.0;

        return Stack(
          alignment: Alignment.center,
          children: [
            _buildAmbientDecorations(index),
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 6,
                ),
                child: Transform.translate(
                  offset: Offset(parallaxOffset, 0),
                  child: Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: _buildHeroCard(index),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildBottomCard(
    bool isHi,
    bool isCompact,
    double screenWidth,
    double bottomPadding,
  ) {
    final (headline, subtitle) = _getStepText(_currentPage, isHi);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: _handleHorizontalDragStart,
      onHorizontalDragUpdate: _handleHorizontalDragUpdate,
      onHorizontalDragEnd: _handleHorizontalDragEnd,
      onHorizontalDragCancel: _handleHorizontalDragCancel,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: Radius.elliptical(screenWidth * 0.5, 36),
                topRight: Radius.elliptical(screenWidth * 0.5, 36),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 20,
                  offset: const Offset(0, -6),
                ),
              ],
            ),
            padding: EdgeInsets.fromLTRB(
              24,
              38,
              24,
              bottomPadding,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0.0, 0.06),
                          end: Offset.zero,
                        ).animate(CurvedAnimation(
                          parent: animation,
                          curve: Curves.easeOutCubic,
                        )),
                        child: child,
                      ),
                    );
                  },
                  child: KeyedSubtree(
                    key: ValueKey<int>(_currentPage),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildStepPill(_currentPage),
                        SizedBox(height: isCompact ? 6 : 10),
                        Text(
                          headline,
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isCompact ? 22 : 25,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            height: 1.2,
                            color: const Color(0xFF121417),
                          ),
                        ),
                        SizedBox(height: isCompact ? 4 : 8),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: isCompact ? 12 : 13,
                              fontWeight: FontWeight.w500,
                              height: 1.45,
                              color: const Color(0xFF68737D),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: isCompact ? 12 : 18),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.88, end: 1.0).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: Curves.easeOutCubic,
                          ),
                        ),
                        child: child,
                      ),
                    );
                  },
                  child: _buildActionButtons(_currentPage, isHi, isCompact),
                ),
                SizedBox(height: isCompact ? 8 : 14),
                _buildPaginationDots(_currentPage),
              ],
            ),
          ),

          // Overlapping Center Floating Badge at Apex
          Positioned(
            top: -28,
            child: _buildCenterFloatingBadge(),
          ),
        ],
      ),
    );
  }

  Widget _buildStepPill(int stepIndex) {
    final stepText = stepIndex == 0
        ? 'STEP 01'
        : (stepIndex == 1 ? 'STEP 02' : 'STEP 03');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFE8F3FF),
        borderRadius: BorderRadius.circular(9999),
        border: Border.all(color: const Color(0xFFDBEAFE)),
      ),
      child: Text(
        stepText,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.2,
          color: const Color(0xFF2563EB),
        ),
      ),
    );
  }

  Widget _buildActionButtons(int stepIndex, bool isHi, bool isCompact) {
    if (stepIndex < 2) {
      return GestureDetector(
        key: const ValueKey('next_button'),
        onTap: _nextPage,
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFF2B7FF7),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF2563EB).withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.arrow_forward_rounded,
            color: Colors.white,
            size: 24,
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('get_started_section'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 290),
          child: SizedBox(
            width: double.infinity,
            height: isCompact ? 48 : 52,
            child: ElevatedButton(
              onPressed: _completeOnboarding,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5416),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                shadowColor: const Color(0xFFFF5416).withValues(alpha: 0.35),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    isHi ? 'शुरू करें' : 'Get Started',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          onTap: () => context.go('/login'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text.rich(
              TextSpan(
                text: isHi ? 'पहले से सदस्य हैं? ' : 'Already a subscriber? ',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF9CA3AF),
                ),
                children: [
                  TextSpan(
                    text: isHi ? 'साइन इन करें' : 'Sign In',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFFFF5416),
                      decoration: TextDecoration.underline,
                      decorationColor:
                          const Color(0xFFFF5416).withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPaginationDots(int activeIndex) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) {
        final isActive = index == activeIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          margin: const EdgeInsets.symmetric(horizontal: 3),
          height: 4,
          width: isActive ? 24 : 6,
          decoration: BoxDecoration(
            color: isActive
                ? const Color(0xFF121417)
                : const Color(0xFFD6D3D1),
            borderRadius: BorderRadius.circular(2),
          ),
        );
      }),
    );
  }

  Widget _buildCenterFloatingBadge() {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: const Color(0xFF121417),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white, width: 3.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: CustomPaint(
          size: const Size(26, 26),
          painter: FourPointStarPainter(
            starColor: Colors.white,
            dotColor: const Color(0xFFFF5416),
          ),
        ),
      ),
    );
  }

  Widget _buildAmbientDecorations(int stepIndex) {
    return Stack(
      children: [
        Positioned(
          top: 14,
          left: 20,
          child: Opacity(
            opacity: 0.30,
            child: CustomPaint(
              size: const Size(22, 22),
              painter: SparklePainter(),
            ),
          ),
        ),
        Positioned(
          top: 24,
          right: 28,
          child: Opacity(
            opacity: 0.35,
            child: CustomPaint(
              size: const Size(24, 24),
              painter: SparklePainter(),
            ),
          ),
        ),
        Positioned(
          bottom: 24,
          left: 16,
          child: Opacity(
            opacity: 0.25,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    3,
                    (i) => Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    3,
                    (i) => Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.all(2),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(int stepIndex) {
    switch (stepIndex) {
      case 0:
        return _buildStep1Card();
      case 1:
        return _buildStep2Card();
      case 2:
      default:
        return _buildStep3Card();
    }
  }

  Widget _buildStep1Card() {
    return Container(
      width: 286,
      height: 286,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.30),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8F3),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.80),
            width: 2,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: Step1ArtworkPainter(),
                ),
              ),
              Positioned(
                bottom: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.95),
                    borderRadius: BorderRadius.circular(9999),
                    border: Border.all(color: const Color(0xFFFFEDD5)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '100% PURE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: const Color(0xFF292524),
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
    );
  }

  Widget _buildStep2Card() {
    return Container(
      width: 300,
      height: 276,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFFDF9), Color(0xFFFFF3E8)],
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.70),
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF5416).withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20,
            right: -20,
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFDE68A).withValues(alpha: 0.35),
              ),
            ),
          ),
          Positioned(
            bottom: -20,
            left: -20,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFED7AA).withValues(alpha: 0.30),
              ),
            ),
          ),

          // Top Row: Status Pills
          Positioned(
            top: 14,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(color: const Color(0xFFFEF3C7)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 5,
                            height: 5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF10B981),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'DAILY DELIVERIES',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF334155),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF5416).withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(9999),
                        border: Border.all(
                          color: const Color(0xFFFF5416).withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        'दूध बंद • 1-TAP',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 8.5,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFFF5416),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Center Assembly
          Positioned.fill(
            child: Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFBBF24), Color(0xFFFB923C)],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFFF59E0B).withValues(alpha: 0.25),
                          blurRadius: 16,
                        ),
                      ],
                    ),
                    child: Center(
                      child: Container(
                        width: 102,
                        height: 102,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFFFFFBF5).withValues(alpha: 0.95),
                        ),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Floating Calendar Mini-Card
                      Transform.rotate(
                        angle: -0.10,
                        child: Container(
                          width: 96,
                          padding: const EdgeInsets.all(7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.10),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'OCTOBER',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 8,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        color: Color(0xFF3B82F6),
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Divider(
                                height: 8,
                                thickness: 0.5,
                                color: Color(0xFFF1F5F9),
                              ),
                              _buildKhataRow('14 Mon', '✓ 1.5L', const Color(0xFF059669)),
                              const SizedBox(height: 3),
                              _buildKhataRow('15 Tue', '✓ 1.5L', const Color(0xFF059669)),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFEF2F2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '16 Wed ',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFFDC2626),
                                        ),
                                      ),
                                      Text(
                                        'PAUSED',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 7.5,
                                          fontWeight: FontWeight.w800,
                                          color: const Color(0xFFDC2626),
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
                      const SizedBox(width: 8),

                      // Premium Milk Bottle
                      Transform.rotate(
                        angle: 0.05,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 22,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE0F2FE),
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(4),
                                    ),
                                    border: Border.all(
                                      color: const Color(0xFF1E293B),
                                      width: 1.5,
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 16,
                                  height: 7,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    border: Border(
                                      left: BorderSide(
                                        color: Color(0xFF1E293B),
                                        width: 1.5,
                                      ),
                                      right: BorderSide(
                                        color: Color(0xFF1E293B),
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 44,
                                  height: 74,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: const Color(0xFF1E293B),
                                      width: 1.5,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(alpha: 0.08),
                                        blurRadius: 6,
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Positioned(
                                        bottom: 0,
                                        left: 0,
                                        right: 0,
                                        height: 48,
                                        child: Container(
                                          decoration: const BoxDecoration(
                                            color: Color(0xFFF0F9FF),
                                            borderRadius: BorderRadius.vertical(
                                              bottom: Radius.circular(12),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Container(
                                        width: 26,
                                        height: 26,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: const Color(0xFFFEF3C7),
                                          border: Border.all(
                                            color: const Color(0xFFFCD34D),
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              'A2',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 7.5,
                                                fontWeight: FontWeight.w900,
                                                color: const Color(0xFFB45309),
                                                height: 1,
                                              ),
                                            ),
                                            Text(
                                              'PURE',
                                              style: GoogleFonts.plusJakartaSans(
                                                fontSize: 5.5,
                                                fontWeight: FontWeight.w800,
                                                color: const Color(0xFFD97706),
                                                height: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Positioned(
                                        bottom: 6,
                                        child: Container(
                                          width: 26,
                                          height: 3,
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF10B981),
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            Positioned(
                              top: -2,
                              right: -4,
                              child: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.15),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.check,
                                  size: 8,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Vacation Pause Toggle Overlay Pill
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(color: const Color(0xFFFFD8BF)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Vacation Pause',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E293B),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 26,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF5416),
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.all(2),
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom Right Badge
          Positioned(
            bottom: 6,
            right: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(9999),
                border: Border.all(color: const Color(0xFFF1F5F9)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 4,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 5,
                    height: 5,
                    decoration: const BoxDecoration(
                      color: Color(0xFF10B981),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '100% TRANSPARENT BILL',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.2,
                      color: const Color(0xFF334155),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKhataRow(String date, String quantity, Color color) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            date,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 7.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF475569),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            quantity,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 7.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3Card() {
    return Container(
      width: 300,
      height: 276,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.90),
          width: 4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF5416).withValues(alpha: 0.28),
            blurRadius: 28,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFF2EA),
              Color(0xFFFCEAE0),
              Color(0xFFE9F3FF),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          children: [
            // Top Left Status Pill: 6:30 AM Delivery
            Positioned(
              top: 10,
              left: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF59E0B),
                  borderRadius: BorderRadius.circular(9999),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFF59E0B).withValues(alpha: 0.30),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_filled_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '6:30 AM Delivery',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Center Scene
            Positioned.fill(
              child: Center(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFDE68A).withValues(alpha: 0.35),
                          width: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFFCD34D).withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                    ),
                    Container(
                      width: 80,
                      height: 80,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: [Color(0xFFFBBF24), Color(0xFFFB923C)],
                        ),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.96),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFFEF3C7)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.08),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _buildCaddyBottle(
                                capColor: const Color(0xFFD97706),
                                label: 'A2',
                                labelColor: const Color(0xFFFF5416),
                                isHero: false,
                              ),
                              const SizedBox(width: 6),
                              _buildCaddyBottle(
                                capColor: const Color(0xFFFF5416),
                                label: 'PURE',
                                labelColor: const Color(0xFF1E293B),
                                isHero: true,
                              ),
                              const SizedBox(width: 6),
                              _buildCaddyBottle(
                                capColor: const Color(0xFF059669),
                                label: 'BUF',
                                labelColor: const Color(0xFF059669),
                                isHero: false,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(9999),
                            border: Border.all(color: const Color(0xFFF1F5F9)),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.04),
                                blurRadius: 4,
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 5,
                                height: 5,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF10B981),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Silent Doorstep Drop Active',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF334155),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Bottom Right Badge: CHILLED AT 3.8°C
            Positioned(
              bottom: 8,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.95),
                  borderRadius: BorderRadius.circular(9999),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 5,
                      height: 5,
                      decoration: const BoxDecoration(
                        color: Color(0xFF3B82F6),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'CHILLED AT 3.8°C',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.2,
                        color: const Color(0xFF334155),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCaddyBottle({
    required Color capColor,
    required String label,
    required Color labelColor,
    required bool isHero,
  }) {
    final width = isHero ? 32.0 : 24.0;
    final height = isHero ? 56.0 : 46.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: isHero ? 16.0 : 12.0,
          height: isHero ? 6.0 : 5.0,
          decoration: BoxDecoration(
            color: capColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(2)),
          ),
        ),
        Container(
          width: isHero ? 18.0 : 14.0,
          height: 6.0,
          color: const Color(0xFFE0F2FE),
        ),
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(8)),
            border: isHero
                ? Border.all(
                    color: const Color(0xFFFF5416).withValues(alpha: 0.35),
                    width: 1.5,
                  )
                : Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (isHero) ...[
                const Icon(
                  Icons.water_drop_rounded,
                  size: 10,
                  color: Color(0xFFFF5416),
                ),
                const SizedBox(height: 2),
              ],
              Text(
                label,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: isHero ? 8.5 : 7.5,
                  fontWeight: FontWeight.w900,
                  color: labelColor,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class FourPointStarPainter extends CustomPainter {
  final Color starColor;
  final Color dotColor;

  FourPointStarPainter({
    this.starColor = Colors.white,
    this.dotColor = const Color(0xFFFF5416),
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final sx = w / 24.0;
    final sy = h / 24.0;

    final starPaint = Paint()
      ..color = starColor
      ..style = PaintingStyle.fill;

    // SVG: M12 2 C12.5 6.8 15.2 9.5 20 10 C15.2 10.5 12.5 13.2 12 18 C11.5 13.2 8.8 10.5 4 10 C8.8 9.5 11.5 6.8 12 2 Z
    final path = Path()
      ..moveTo(12 * sx, 2 * sy)
      ..cubicTo(12.5 * sx, 6.8 * sy, 15.2 * sx, 9.5 * sy, 20 * sx, 10 * sy)
      ..cubicTo(15.2 * sx, 10.5 * sy, 12.5 * sx, 13.2 * sy, 12 * sx, 18 * sy)
      ..cubicTo(11.5 * sx, 13.2 * sy, 8.8 * sx, 10.5 * sy, 4 * sx, 10 * sy)
      ..cubicTo(8.8 * sx, 9.5 * sy, 11.5 * sx, 6.8 * sy, 12 * sx, 2 * sy)
      ..close();

    canvas.drawPath(path, starPaint);

    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(17 * sx, 6 * sy), 1.8 * sx, dotPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class SparklePainter extends CustomPainter {
  final Color color;

  SparklePainter({this.color = Colors.white});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path()
      ..moveTo(cx, 0)
      ..lineTo(cx + w * 0.10, cy - h * 0.10)
      ..lineTo(w, cy)
      ..lineTo(cx + w * 0.10, cy + h * 0.10)
      ..lineTo(cx, h)
      ..lineTo(cx - w * 0.10, cy + h * 0.10)
      ..lineTo(0, cy)
      ..lineTo(cx - w * 0.10, cy - h * 0.10)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class Step1ArtworkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 260.0;
    final sy = size.height / 260.0;

    canvas.save();
    canvas.scale(sx, sy);

    // 1. Sky Gradient
    final skyPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFEADF), Color(0xFFFFF5EE), Color(0xFFE2F1FF)],
        stops: [0.0, 0.6, 1.0],
      ).createShader(const Rect.fromLTWH(0, 0, 260, 260));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 260, 260), skyPaint);

    // 2. Morning Sun
    final sunPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFB300), Color(0xFFFF5416)],
      ).createShader(
        Rect.fromCircle(center: const Offset(130, 98), radius: 46),
      )
      ..color = Colors.white.withValues(alpha: 0.90);
    canvas.drawCircle(const Offset(130, 98), 46, sunPaint);

    // 3. Soft Hills
    final hill1 = Path()
      ..moveTo(-20, 220)
      ..cubicTo(40, 180, 90, 200, 150, 185)
      ..cubicTo(200, 172, 240, 190, 280, 178)
      ..lineTo(280, 260)
      ..lineTo(-20, 260)
      ..close();
    canvas.drawPath(
      hill1,
      Paint()..color = const Color(0xFF60A5FA).withValues(alpha: 0.18),
    );

    final hill2 = Path()
      ..moveTo(-10, 215)
      ..cubicTo(60, 195, 120, 205, 180, 190)
      ..cubicTo(220, 180, 250, 198, 280, 192)
      ..lineTo(280, 260)
      ..lineTo(-10, 260)
      ..close();
    canvas.drawPath(
      hill2,
      Paint()..color = const Color(0xFF3B82F6).withValues(alpha: 0.25),
    );

    // 4. Botanical Flourishes
    final flourishPaint = Paint()
      ..color = const Color(0xFFFF5416)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final leftFlourish = Path()
      ..moveTo(42, 90)
      ..cubicTo(32, 108, 30, 135, 48, 152)
      ..moveTo(36, 104)
      ..cubicTo(25, 106, 20, 114, 26, 122)
      ..moveTo(41, 122)
      ..cubicTo(30, 126, 28, 138, 35, 144);
    canvas.drawPath(leftFlourish, flourishPaint);

    final rightFlourish = Path()
      ..moveTo(218, 90)
      ..cubicTo(228, 108, 230, 135, 212, 152)
      ..moveTo(224, 104)
      ..cubicTo(235, 106, 240, 114, 234, 122)
      ..moveTo(219, 122)
      ..cubicTo(230, 126, 232, 138, 225, 144);
    canvas.drawPath(rightFlourish, flourishPaint);

    // 5. Character
    // Head
    canvas.drawCircle(
      const Offset(130, 112),
      18,
      Paint()..color = const Color(0xFFFFC9A5),
    );
    canvas.drawCircle(
      const Offset(130, 112),
      18,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Cap
    final capPath = Path()
      ..moveTo(112, 110)
      ..cubicTo(114, 96, 146, 96, 148, 110)
      ..cubicTo(143, 103, 133, 104, 130, 106)
      ..cubicTo(124, 104, 116, 105, 112, 110)
      ..close();
    canvas.drawPath(capPath, Paint()..color = const Color(0xFF121417));
    canvas.drawLine(
      const Offset(112, 105),
      const Offset(150, 102),
      Paint()
        ..color = const Color(0xFFFF5416)
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round,
    );

    // Eyes
    canvas.drawCircle(
      const Offset(125, 113),
      1.8,
      Paint()..color = const Color(0xFF121417),
    );
    canvas.drawCircle(
      const Offset(135, 113),
      1.8,
      Paint()..color = const Color(0xFF121417),
    );

    // Smile
    final smilePath = Path()
      ..moveTo(127, 120)
      ..cubicTo(129, 123, 132, 123, 134, 120);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // Coral Vest
    final vestPath = Path()
      ..moveTo(110, 130)
      ..cubicTo(115, 125, 145, 125, 150, 130)
      ..lineTo(158, 178)
      ..cubicTo(158, 184, 102, 184, 102, 178)
      ..close();
    canvas.drawPath(vestPath, Paint()..color = const Color(0xFFFF5416));
    canvas.drawPath(
      vestPath,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // 6. Crate & Hands
    final crateRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(94, 172, 72, 15),
      const Radius.circular(4),
    );
    canvas.drawRRect(crateRRect, Paint()..color = const Color(0xFFFFE5D4));
    canvas.drawRRect(
      crateRRect,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    canvas.drawCircle(
      const Offset(105, 166),
      6,
      Paint()..color = const Color(0xFFFFC9A5),
    );
    canvas.drawCircle(
      const Offset(105, 166),
      6,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    canvas.drawCircle(
      const Offset(155, 166),
      6,
      Paint()..color = const Color(0xFFFFC9A5),
    );
    canvas.drawCircle(
      const Offset(155, 166),
      6,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // 7. Fresh Milk Bottle in Center
    final bottleRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(114, 146, 32, 58),
      const Radius.circular(8),
    );
    final bottlePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Color(0xFFF0F7FF)],
      ).createShader(const Rect.fromLTWH(114, 146, 32, 58));
    canvas.drawRRect(bottleRRect, bottlePaint);
    canvas.drawRRect(
      bottleRRect,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Milk wave
    final wavePath = Path()
      ..moveTo(115, 166)
      ..cubicTo(122, 163, 126, 168, 133, 165)
      ..cubicTo(139, 162, 142, 166, 145, 164)
      ..lineTo(145, 198)
      ..cubicTo(145, 201, 143, 203, 140, 203)
      ..lineTo(120, 203)
      ..cubicTo(117, 203, 115, 201, 115, 198)
      ..close();
    canvas.drawPath(
      wavePath,
      Paint()..color = const Color(0xFF4FACFE).withValues(alpha: 0.18),
    );

    // Neck & Cap
    final neckPath = Path()
      ..moveTo(122, 146)
      ..lineTo(122, 138)
      ..cubicTo(122, 136, 124, 134, 126, 134)
      ..lineTo(134, 134)
      ..cubicTo(136, 134, 138, 136, 138, 138)
      ..lineTo(138, 146)
      ..close();
    canvas.drawPath(neckPath, Paint()..color = Colors.white);
    canvas.drawPath(
      neckPath,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final capRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(120, 132, 20, 4.5),
      const Radius.circular(2),
    );
    canvas.drawRRect(capRRect, Paint()..color = const Color(0xFFFF5416));
    canvas.drawRRect(
      capRRect,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Splash drops
    canvas.drawCircle(
      const Offset(106, 144),
      3.5,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(106, 144),
      3.5,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      const Offset(154, 142),
      3,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      const Offset(154, 142),
      3,
      Paint()
        ..color = const Color(0xFF121417)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    canvas.drawCircle(
      const Offset(130, 126),
      2.2,
      Paint()..color = Colors.white,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
