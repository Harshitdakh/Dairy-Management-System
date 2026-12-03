import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milk_hub/features/auth/milk_hub_splash_painter.dart';
import 'package:milk_hub/features/auth/splash_screen.dart';
import 'package:milk_hub/l10n/app_localizations.dart';
import 'package:milk_hub/providers/auth_provider.dart';
import 'package:milk_hub/providers/locale_provider.dart';
import 'package:milk_hub/services/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _DelayedFakeAuthRepository implements AuthRepository {
  _DelayedFakeAuthRepository(this._rememberMeCompleter);

  final Completer<bool> _rememberMeCompleter;

  @override
  User? get currentUser => null;

  @override
  Future<bool> getRememberMe() => _rememberMeCompleter.future;

  @override
  Future<void> signOut() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  Widget buildTestableSplash({
    AuthRepository? authRepositoryOverride,
  }) {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/onboarding',
          builder: (context, state) =>
              const Scaffold(body: Text('Onboarding Screen')),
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
        localeProvider.overrideWith((ref) => LocaleNotifier(const Locale('en'))),
        if (authRepositoryOverride != null)
          authRepositoryProvider.overrideWithValue(authRepositoryOverride),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('en'),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }

  group('MilkHubSplashPainter', () {
    test('paints cleanly across all timeline phases on phone and tablet sizes',
        () {
      const progressSamples = <double>[
        0.0,
        0.01,
        0.05,
        0.15,
        0.30,
        0.40,
        0.55,
        0.65,
        0.85,
        0.93,
        1.0,
      ];
      const sizes = <Size>[
        Size(423, 941),
        Size(800, 1200),
      ];

      for (final size in sizes) {
        for (final p in progressSamples) {
          final recorder = ui.PictureRecorder();
          final canvas = Canvas(recorder);
          final painter = MilkHubSplashPainter(progress: p);
          expect(
            () => painter.paint(canvas, size),
            returnsNormally,
            reason: 'Failed at size=$size progress=$p',
          );
          final picture = recorder.endRecording();
          picture.dispose();
        }
      }

      const p1 = MilkHubSplashPainter(progress: 0.25);
      const p2 = MilkHubSplashPainter(progress: 0.25);
      const p3 = MilkHubSplashPainter(progress: 0.50);
      expect(p1.shouldRepaint(p2), isFalse);
      expect(p1.shouldRepaint(p3), isTrue);
    });
  });

  group('SplashScreen', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({'onboarding_done': false});
    });

    testWidgets(
        'renders MilkHubSplashPainter, logo.png asset, and localized appTagline',
        (tester) async {
      await tester.pumpWidget(buildTestableSplash());
      await tester.pump();

      expect(
        find.byWidgetPredicate(
          (w) => w is CustomPaint && w.painter is MilkHubSplashPainter,
        ),
        findsOneWidget,
      );

      final imageFinder = find.byWidgetPredicate((w) {
        if (w is Image && w.image is AssetImage) {
          return (w.image as AssetImage).assetName == 'assets/images/logo.png';
        }
        return false;
      });
      expect(imageFinder, findsOneWidget);

      final expectedTagline =
          AppLocalizations.of(tester.element(find.byType(SplashScreen)))
              .appTagline;
      expect(expectedTagline, 'Your Fresh Milk, Every Morning ✓');
      expect(find.text(expectedTagline), findsOneWidget);

      // Advance past animation completion so no timers remain pending.
      await tester.pump(const Duration(milliseconds: 3200));
      await tester.pumpAndSettle();
    });

    testWidgets(
        'dual-gate navigation waits until 2971ms animation completes even when SharedPreferences resolves immediately',
        (tester) async {
      await tester.pumpWidget(buildTestableSplash());
      await tester.pump();

      // Advance past 80ms start delay + 1500ms (still mid-animation)
      await tester.pump(const Duration(milliseconds: 1600));
      expect(find.text('Onboarding Screen'), findsNothing);
      expect(find.byType(SplashScreen), findsOneWidget);

      // Advance to ~2900ms total (still before 80ms + 2971ms = 3051ms)
      await tester.pump(const Duration(milliseconds: 1300));
      expect(find.text('Onboarding Screen'), findsNothing);

      // Advance past animation completion (~3100ms total)
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(find.text('Onboarding Screen'), findsOneWidget);
    });

    testWidgets(
        'slow-auth ordering: navigates immediately once bootstrap resolves after animation completes',
        (tester) async {
      SharedPreferences.setMockInitialValues({'onboarding_done': true});
      final rememberMeCompleter = Completer<bool>();
      final fakeAuth = _DelayedFakeAuthRepository(rememberMeCompleter);

      await tester.pumpWidget(
        buildTestableSplash(authRepositoryOverride: fakeAuth),
      );
      await tester.pump();

      // Complete the full 2971ms animation while auth is still pending
      await tester.pump(const Duration(milliseconds: 3200));
      expect(find.text('Login Screen'), findsNothing);
      expect(find.byType(SplashScreen), findsOneWidget);

      // Now resolve auth
      rememberMeCompleter.complete(false);
      await tester.pumpAndSettle();
      expect(find.text('Login Screen'), findsOneWidget);
    });

    testWidgets(
        'disposes cleanly before 80ms start timer fires with zero pending timers',
        (tester) async {
      await tester.pumpWidget(buildTestableSplash());
      await tester.pump(const Duration(milliseconds: 20));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });
}
