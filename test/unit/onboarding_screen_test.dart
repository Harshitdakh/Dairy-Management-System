import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milk_hub/features/auth/onboarding_screen.dart';
import 'package:milk_hub/l10n/app_localizations.dart';
import 'package:milk_hub/providers/locale_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildTestableOnboarding({
    Locale initialLocale = const Locale('en'),
    GoRouter? router,
  }) {
    final testRouter = router ??
        GoRouter(
          initialLocation: '/onboarding',
          routes: [
            GoRoute(
              path: '/onboarding',
              builder: (context, state) => const OnboardingScreen(),
            ),
            GoRoute(
              path: '/login',
              builder: (context, state) =>
                  const Scaffold(body: Text('Login Screen')),
            ),
          ],
        );

    return ProviderScope(
      overrides: [
        localeProvider.overrideWith(
          (ref) => LocaleNotifier(initialLocale),
        ),
      ],
      child: Consumer(
        builder: (context, ref, _) {
          final locale = ref.watch(localeProvider);
          return MaterialApp.router(
            routerConfig: testRouter,
            locale: locale,
            supportedLocales: const [
              Locale('en'),
              Locale('hi'),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
          );
        },
      ),
    );
  }

  group('OnboardingScreen 3-Step Carousel Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('Step 01 renders correctly with all Stitch UI tokens',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableOnboarding());
      await tester.pumpAndSettle();

      // Top bar controls
      expect(find.text('SKIP'), findsOneWidget);
      expect(find.byIcon(Icons.language_rounded), findsOneWidget);
      expect(find.text('EN'), findsOneWidget);
      expect(find.text('हि'), findsOneWidget);

      // Step 01 Content
      expect(find.text('STEP 01'), findsOneWidget);
      expect(find.text('Your Fresh Morning\nBegins Here'), findsOneWidget);
      expect(find.text('100% PURE'), findsOneWidget);

      // Circular Blue Action Button
      expect(find.byIcon(Icons.arrow_forward_rounded), findsOneWidget);
    });

    testWidgets('Language toggle switches between English and Hindi',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableOnboarding());
      await tester.pumpAndSettle();

      expect(find.text('Your Fresh Morning\nBegins Here'), findsOneWidget);

      // Tap language toggle
      await tester.tap(find.byIcon(Icons.language_rounded));
      await tester.pumpAndSettle();

      // Hindi headline and skip label
      expect(find.text('ताज़ा दूध, हर सुबह\nयहाँ से शुरू'), findsOneWidget);
      expect(find.text('छोड़ें'), findsOneWidget);

      // Toggle back to English
      await tester.tap(find.byIcon(Icons.language_rounded));
      await tester.pumpAndSettle();

      expect(find.text('Your Fresh Morning\nBegins Here'), findsOneWidget);
      expect(find.text('SKIP'), findsOneWidget);
    });

    testWidgets('Navigation through Step 01 -> Step 02 -> Step 03',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableOnboarding());
      await tester.pumpAndSettle();

      // Step 01
      expect(find.text('STEP 01'), findsOneWidget);
      expect(find.text('Your Fresh Morning\nBegins Here'), findsOneWidget);

      // Tap next to go to Step 02
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();

      // Step 02
      expect(find.text('STEP 02'), findsOneWidget);
      expect(find.text('Flexible Daily Khata &\n1-Tap Pause'), findsOneWidget);
      expect(find.text('DAILY DELIVERIES'), findsOneWidget);
      expect(find.text('दूध बंद • 1-TAP'), findsOneWidget);
      expect(find.text('Vacation Pause'), findsOneWidget);
      expect(find.text('100% TRANSPARENT BILL'), findsOneWidget);

      // Tap next to go to Step 03
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();

      // Step 03
      expect(find.text('STEP 03'), findsOneWidget);
      expect(find.text('Fresh Milk Delivered\nBy 6:30 AM'), findsOneWidget);
      expect(find.text('6:30 AM Delivery'), findsOneWidget);
      expect(find.text('Silent Doorstep Drop Active'), findsOneWidget);
      expect(find.text('CHILLED AT 3.8°C'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
      expect(find.textContaining('Already a subscriber?'), findsOneWidget);
    });

    testWidgets('Get Started completes onboarding and navigates to /login',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableOnboarding());
      await tester.pumpAndSettle();

      // Navigate to Step 03
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.arrow_forward_rounded));
      await tester.pumpAndSettle();

      // Tap Get Started
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();

      // Verify routed to /login
      expect(find.text('Login Screen'), findsOneWidget);

      // Verify SharedPreferences set
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('onboarding_done'), isTrue);
    });

    testWidgets('Skip button completes onboarding and routes to /login directly',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 850));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(buildTestableOnboarding());
      await tester.pumpAndSettle();

      // Tap SKIP
      await tester.tap(find.text('SKIP'));
      await tester.pumpAndSettle();

      expect(find.text('Login Screen'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('onboarding_done'), isTrue);
    });
  });
}
