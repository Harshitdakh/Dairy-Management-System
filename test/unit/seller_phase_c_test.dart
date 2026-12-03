import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milk_hub/features/seller/record_sale_screen.dart';
import 'package:milk_hub/features/seller/seller_analytics_screen.dart';
import 'package:milk_hub/features/seller/seller_home_screen.dart';
import 'package:milk_hub/features/seller/seller_profile_screen.dart';
import 'package:milk_hub/features/seller/seller_shell.dart';
import 'package:milk_hub/l10n/app_localizations.dart';
import 'package:milk_hub/models/collection_entry.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/customer_bill.dart';
import 'package:milk_hub/models/daily_reconciliation.dart';
import 'package:milk_hub/models/delivery_pause.dart';
import 'package:milk_hub/models/milk_sale.dart';
import 'package:milk_hub/models/notification_model.dart';
import 'package:milk_hub/models/profile.dart';
import 'package:milk_hub/models/seller.dart';
import 'package:milk_hub/providers/auth_provider.dart';
import 'package:milk_hub/providers/billing_provider.dart';
import 'package:milk_hub/providers/customer_provider.dart';
import 'package:milk_hub/providers/milk_provider.dart';
import 'package:milk_hub/providers/notification_provider.dart';
import 'package:milk_hub/providers/pause_provider.dart';
import 'package:milk_hub/providers/route_provider.dart';
import 'package:milk_hub/providers/seller_provider.dart';
import 'package:milk_hub/services/auth_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/dairy_test_fixtures.dart';
import '../helpers/in_memory_billing_repository.dart';
import '../helpers/in_memory_dairy_data_store.dart';
import '../helpers/in_memory_milk_repository.dart';

final _noTimerClient = SupabaseClient(
  'https://placeholder.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.dummy',
  authOptions: const AuthClientOptions(autoRefreshToken: false),
);

class _FakeAuthRepository implements AuthRepository {
  bool signedOut = false;

  @override
  User? get currentUser => null;

  @override
  Future<void> signOut() async {
    signedOut = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void setMobileViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  List<FlutterErrorDetails> captureOverflowErrors() {
    final errors = <FlutterErrorDetails>[];
    final previousOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      final msg = details.exceptionAsString();
      if (msg.contains('RenderFlex overflowed') ||
          msg.contains('overflowed by')) {
        errors.add(details);
      }
      previousOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = previousOnError);
    return errors;
  }

  Seller createTestSeller() => Seller(
        id: DairyTestFixtures.seller1Id,
        userId: 'user-s1',
        routeName: 'Ward 3 Morning',
        location: 'Sector 14',
        assignedMilkLiters: 24,
        assignedMilkMl: 500,
        status: 'active',
        fullName: DairyTestFixtures.seller1Name,
        phone: DairyTestFixtures.seller1Phone,
      );

  Profile createSellerProfile({String fullName = DairyTestFixtures.seller1Name}) =>
      Profile(
        id: 'user-s1',
        role: 'seller',
        fullName: fullName,
        phone: DairyTestFixtures.seller1Phone,
      );

  group('Phase C: Seller / Delivery Partner Screens (360x780)', () {
    testWidgets(
      'SellerShell renders elevated FAB, 5 nav slots, dot indicator, and routes cleanly at 360x780',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        String? lastPushed;

        final router = GoRouter(
          initialLocation: '/seller',
          routes: [
            ShellRoute(
              builder: (context, state, child) => SellerShell(child: child),
              routes: [
                GoRoute(
                  path: '/seller',
                  builder: (_, __) => const Center(child: Text('Home Body')),
                ),
                GoRoute(
                  path: '/seller/customers',
                  builder: (_, __) => const Center(child: Text('Route Body')),
                ),
                GoRoute(
                  path: '/seller/analytics',
                  builder: (_, __) => const Center(child: Text('Stats Body')),
                ),
                GoRoute(
                  path: '/seller/profile',
                  builder: (_, __) => const Center(child: Text('Profile Body')),
                ),
              ],
            ),
            GoRoute(
              path: '/seller/record-sale',
              builder: (_, __) {
                lastPushed = '/seller/record-sale';
                return const Scaffold(body: Center(child: Text('Record Sale')));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(find.text('Home'), findsOneWidget);
        expect(find.text('Route'), findsOneWidget);
        expect(find.text('Stats'), findsOneWidget);
        expect(find.text('Profile'), findsOneWidget);
        expect(find.byIcon(Icons.add_rounded), findsOneWidget);

        // Verify elevated Transform.translate(-10) on center FAB
        final translate = tester.widget<Transform>(
          find.ancestor(
            of: find.byIcon(Icons.add_rounded),
            matching: find.byType(Transform),
          ),
        );
        expect(translate.transform.getTranslation().y, equals(-10.0));

        // Navigate across tabs via nav bar
        await tester.tap(find.text('Stats'));
        await tester.pumpAndSettle();
        expect(find.text('Stats Body'), findsOneWidget);

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Profile Body'), findsOneWidget);

        await tester.tap(find.text('Route'));
        await tester.pumpAndSettle();
        expect(find.text('Route Body'), findsOneWidget);

        // Tap center + FAB
        await tester.tap(find.byIcon(Icons.add_rounded));
        await tester.pumpAndSettle();
        expect(lastPushed, equals('/seller/record-sale'));
        expect(find.text('Record Sale'), findsOneWidget);
      },
    );

    testWidgets(
      'SellerHomeScreen displays real inventory, Cow/Buffalo split, collection snapshot, and Start Delivery Run without overflow',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final dataStore = InMemoryDairyDataStore()..seedDefaults();
        final seller = createTestSeller();
        final now = DateTime.now();

        final todaySales = [
          MilkSale(
            id: 's1',
            sellerId: seller.id,
            customerId: 'cust-101',
            milkType: 'cow',
            quantityLiters: 2,
            quantityMl: 500,
            totalAmount: 150,
            saleDate: now,
            customerName: 'Sharma Ji',
          ),
          MilkSale(
            id: 's2',
            sellerId: seller.id,
            customerId: 'cust-102',
            milkType: 'buffalo',
            quantityLiters: 3,
            quantityMl: 0,
            totalAmount: 240,
            saleDate: now,
            customerName: 'Verma Ji',
          ),
        ];

        String? navigatedLocation;
        final router = GoRouter(
          initialLocation: '/seller',
          routes: [
            GoRoute(
              path: '/seller',
              builder: (_, __) => const SellerHomeScreen(),
            ),
            GoRoute(
              path: '/seller/customers',
              builder: (_, state) {
                navigatedLocation = state.uri.toString();
                return const Scaffold(body: Text('Route Customers'));
              },
            ),
            GoRoute(
              path: '/reports/collections',
              builder: (_, __) => const Scaffold(body: Text('Collections')),
            ),
            GoRoute(
              path: '/notifications',
              builder: (_, __) => const Scaffold(body: Text('Notifications')),
            ),
            GoRoute(
              path: '/calendar',
              builder: (_, __) => const Scaffold(body: Text('Calendar')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              profileProvider.overrideWith((ref) async => createSellerProfile()),
              currentSellerProvider.overrideWith((ref) async => seller),
              notificationsProvider.overrideWith((ref) async => <NotificationModel>[]),
              sellerTodaySoldProvider.overrideWith((ref, id) async => 5.5),
              salesBySellerProvider.overrideWith((ref, id) async => todaySales),
              sellerDailyReconciliationProvider.overrideWith(
                (ref, id) async => DailyReconciliation.calculate(
                  intakeVolume: 30,
                  deliveredVolume: 5.5,
                ),
              ),
              routesBySellerProvider.overrideWith(
                (ref, id) async =>
                    dataStore.routes.values.where((r) => r.sellerId == id).toList(),
              ),
              collectionSummaryProvider.overrideWith(
                (ref, month) async => {
                  'total': 5000.0,
                  'paid': 3200.0,
                  'pending': 1800.0,
                },
              ),
              pendingPausesForSellerProvider.overrideWith(
                (ref, id) async => <DeliveryPause>[],
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              locale: const Locale('en'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(find.text('24 L 500 ml'), findsOneWidget);
        expect(find.text('Cow: 2.5 L'), findsOneWidget);
        expect(find.text('Buffalo: 3.0 L'), findsOneWidget);
        expect(find.text('₹5,000'), findsOneWidget);
        expect(find.text('₹3,200'), findsOneWidget);
        expect(find.text('₹1,800'), findsOneWidget);
        expect(find.text('Start Delivery Run'), findsNWidgets(2));
        expect(find.text('Collect Dues'), findsOneWidget);

        final routeLaunchBtn = find.text('Start Delivery Run').last;
        await tester.ensureVisible(routeLaunchBtn);
        await tester.tap(routeLaunchBtn);
        await tester.pumpAndSettle();

        expect(navigatedLocation, isNotNull);
        expect(navigatedLocation, contains('/seller/customers'));
        expect(navigatedLocation, contains('routeId='));
        expect(navigatedLocation, contains('shift='));
      },
    );

    testWidgets(
      'RecordSaleScreen handles empty customerId buyer dropdown, Cash spot payment, and zero overflow on 360x780',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final dataStore = InMemoryDairyDataStore()..seedDefaults();
        final milkRepo = InMemoryMilkRepository(dataStore, _noTimerClient);
        final billingRepo = InMemoryBillingRepository(dataStore, _noTimerClient);
        final seller = createTestSeller();

        final cust = dataStore.customers.values.first;

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              milkRepositoryProvider.overrideWithValue(milkRepo),
              billingRepositoryProvider.overrideWithValue(billingRepo),
              profileProvider.overrideWith((ref) async => createSellerProfile()),
              currentSellerProvider.overrideWith((ref) async => seller),
              sellerTodaySoldProvider.overrideWith((ref, id) async => 4.0),
              customersBySellerProvider.overrideWith(
                (ref, id) async => [cust],
              ),
              allCustomersProvider.overrideWith((ref) async => [cust]),
            ],
            child: const MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: RecordSaleScreen(
                customerId: '',
                customerName: '',
                milkType: 'cow',
                ratePerLiter: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);

        // Select buyer from dropdown
        await tester.tap(find.byType(DropdownButtonFormField<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.textContaining(cust.fullName!).last);
        await tester.pumpAndSettle();

        // Tap 1.5 L preset chip
        await tester.ensureVisible(find.text('1.5 L'));
        await tester.tap(find.text('1.5 L'));
        await tester.pumpAndSettle();

        // Select Cash payment mode
        await tester.ensureVisible(find.text('Cash'));
        await tester.tap(find.text('Cash'));
        await tester.pumpAndSettle();

        // Expected amount = 1.5 * cust.ratePerLiter
        final expectedAmount = 1.5 * cust.ratePerLiter.toDouble();
        expect(
          find.text('₹${expectedAmount.toStringAsFixed(2)}'),
          findsOneWidget,
        );

        // Confirm Delivery
        await tester.ensureVisible(find.text('Confirm Delivery (सुरक्षित करें)'));
        await tester.tap(find.text('Confirm Delivery (सुरक्षित करें)'));
        await tester.pumpAndSettle();

        expect(dataStore.sales.length, equals(1));
        expect(dataStore.sales.first.customerId, equals(cust.id));
        expect(dataStore.sales.first.totalLiters, closeTo(1.5, 0.001));
        expect(dataStore.sales.first.totalAmount, equals(expectedAmount));
        expect(dataStore.collections.length, equals(1));
        expect(dataStore.collections.first.paymentMode, equals('cash'));
        expect(dataStore.collections.first.amountPaid, equals(expectedAmount));
      },
    );

    testWidgets(
      'RecordSaleScreen shows empty notice and disables submit when no customers exist',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final seller = createTestSeller();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              profileProvider.overrideWith((ref) async => createSellerProfile()),
              currentSellerProvider.overrideWith((ref) async => seller),
              sellerTodaySoldProvider.overrideWith((ref, id) async => 0.0),
              customersBySellerProvider.overrideWith(
                (ref, id) async => const <Customer>[],
              ),
              allCustomersProvider.overrideWith(
                (ref) async => const <Customer>[],
              ),
            ],
            child: const MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: RecordSaleScreen(
                customerId: '',
                customerName: '',
                milkType: 'cow',
                ratePerLiter: 0,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(
          find.textContaining('No customers available for sale entry'),
          findsOneWidget,
        );
        final submitBtn = tester.widget<ElevatedButton>(
          find.byType(ElevatedButton),
        );
        expect(submitBtn.onPressed, isNull);
      },
    );

    testWidgets(
      'SellerAnalyticsScreen aggregates using .totalLiters, renders BarChart, and switches periods without overflow',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final seller = createTestSeller();
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month, 1);

        final sales = [
          MilkSale(
            id: 'sale-1',
            sellerId: seller.id,
            customerId: 'c1',
            milkType: 'cow',
            quantityLiters: 1,
            quantityMl: 500, // 1.5 L
            totalAmount: 90,
            saleDate: now,
            shift: 'morning',
            customerName: 'Ramesh',
          ),
          MilkSale(
            id: 'sale-2',
            sellerId: seller.id,
            customerId: 'c2',
            milkType: 'buffalo',
            quantityLiters: 2,
            quantityMl: 250, // 2.25 L -> total = 3.75 L -> 3.8 L
            totalAmount: 180,
            saleDate: now,
            shift: 'evening',
            customerName: 'Suresh',
          ),
        ];

        final bills = [
          CustomerBill(
            id: 'b1',
            customerId: 'c1',
            sellerId: seller.id,
            billMonth: monthStart,
            totalQuantityLiters: 30,
            totalAmount: 2000,
            paidAmount: 1500,
            pendingAmount: 500,
            status: 'partial',
          ),
        ];

        final collections = [
          CollectionEntry(
            id: 'col-1',
            customerId: 'c1',
            sellerId: seller.id,
            billMonth: monthStart,
            amountPaid: 1000,
            paidOn: now,
            paymentMode: 'cash',
          ),
          CollectionEntry(
            id: 'col-2',
            customerId: 'c2',
            sellerId: seller.id,
            billMonth: monthStart,
            amountPaid: 500,
            paidOn: now,
            paymentMode: 'upi',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              currentSellerProvider.overrideWith((ref) async => seller),
              salesBySellerProvider.overrideWith((ref, id) async => sales),
              sellerBillsProvider.overrideWith((ref, id) async => bills),
              sellerCollectionsProvider.overrideWith(
                (ref, id) async => collections,
              ),
            ],
            child: const MaterialApp(
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              home: SellerAnalyticsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(find.text('Earnings & Analytics'), findsOneWidget);
        expect(find.text('₹270'), findsOneWidget);
        // 1.5 + 2.25 = 3.75 -> toStringAsFixed(1) = "3.8 L"
        expect(find.text('3.8 L'), findsWidgets);
        expect(find.text('1.5 L'), findsOneWidget);
        expect(find.text('2.3 L'), findsOneWidget);
        expect(find.textContaining('Cash 67%'), findsOneWidget);
        expect(find.textContaining('UPI 33%'), findsOneWidget);
        expect(find.byType(BarChart), findsOneWidget);
        expect(find.text('Ramesh'), findsOneWidget);
        expect(find.text('Suresh'), findsOneWidget);

        // Switch to Today tab
        await tester.tap(find.text('Today').first);
        await tester.pumpAndSettle();
        expect(find.text('TODAY REVENUE'), findsOneWidget);
      },
    );

    testWidgets(
      'SellerProfileScreen handles empty fullName safely, toggles language, and confirms logout at 360x780',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final fakeAuthRepo = _FakeAuthRepository();
        final seller = createTestSeller();
        String? routedTo;

        final router = GoRouter(
          initialLocation: '/seller/profile',
          routes: [
            GoRoute(
              path: '/seller/profile',
              builder: (_, __) => const SellerProfileScreen(),
            ),
            GoRoute(
              path: '/login',
              builder: (_, __) {
                routedTo = '/login';
                return const Scaffold(body: Text('Login Page'));
              },
            ),
            GoRoute(
              path: '/notifications',
              builder: (_, __) => const Scaffold(body: Text('Notifications')),
            ),
            GoRoute(
              path: '/explore-products',
              builder: (_, __) => const Scaffold(body: Text('Products')),
            ),
            GoRoute(
              path: '/calendar',
              builder: (_, __) => const Scaffold(body: Text('Calendar')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authRepositoryProvider.overrideWithValue(fakeAuthRepo),
              profileProvider.overrideWith(
                (ref) async => createSellerProfile(fullName: '   '),
              ),
              currentSellerProvider.overrideWith(
                (ref) async => Seller(
                  id: seller.id,
                  userId: seller.userId,
                  routeName: seller.routeName,
                  status: 'active',
                  fullName: '',
                ),
              ),
              notificationsProvider.overrideWith(
                (ref) async => <NotificationModel>[],
              ),
            ],
            child: MaterialApp.router(
              routerConfig: router,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
        expect(find.text('S'), findsOneWidget);
        expect(find.text('DELIVERY PARTNER'), findsOneWidget);
        expect(find.text('ACTIVE'), findsOneWidget);
        expect(find.text(seller.routeName), findsOneWidget);

        // Toggle language to Hindi
        await tester.tap(find.text('हि'));
        await tester.pumpAndSettle();
        expect(find.text('वर्तमान: हिन्दी (Hindi)'), findsOneWidget);

        // Tap Log Out and confirm dialog
        await tester.ensureVisible(find.text('Log Out / लॉग आउट'));
        await tester.tap(find.text('Log Out / लॉग आउट'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(find.widgetWithText(FilledButton, 'Log Out'));
        await tester.pumpAndSettle();

        expect(fakeAuthRepo.signedOut, isTrue);
        expect(routedTo, equals('/login'));
      },
    );
  });
}
