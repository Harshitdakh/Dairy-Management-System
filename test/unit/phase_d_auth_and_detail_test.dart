import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milk_hub/features/admin/customer_detail_screen.dart';
import 'package:milk_hub/features/admin/edit_customer_screen.dart';
import 'package:milk_hub/features/admin/edit_seller_screen.dart';
import 'package:milk_hub/features/admin/seller_detail_screen.dart';
import 'package:milk_hub/features/auth/login_screen.dart';
import 'package:milk_hub/features/auth/signup_screen.dart';
import 'package:milk_hub/features/common/explore_products_screen.dart';
import 'package:milk_hub/models/collection_entry.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/customer_bill.dart';
import 'package:milk_hub/models/delivery_route.dart';
import 'package:milk_hub/models/seller.dart';
import 'package:milk_hub/providers/billing_provider.dart';
import 'package:milk_hub/providers/customer_provider.dart';
import 'package:milk_hub/providers/locale_provider.dart';
import 'package:milk_hub/providers/milk_provider.dart';
import 'package:milk_hub/providers/route_provider.dart';
import 'package:milk_hub/providers/seller_provider.dart';
import 'package:milk_hub/services/customer_repository.dart';
import 'package:milk_hub/services/seller_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCustomerRepository implements CustomerRepository {
  Map<String, dynamic>? lastProfileAndDetailsCall;
  Map<String, dynamic>? lastUpdateCustomerUpdates;
  String? lastUpdatedCustomerId;

  @override
  Future<void> updateCustomerProfileAndDetails({
    required String customerId,
    required String profileId,
    required String fullName,
    required String phone,
    String? sellerId,
    String? routeId,
    String? routeName,
    int? deliverySequence,
    String? deliveryShift,
    String? location,
    required String milkType,
    required num ratePerLiter,
    required num dailyQuantityLiters,
    required num dailyQuantityMl,
    required String status,
  }) async {
    lastProfileAndDetailsCall = {
      'customerId': customerId,
      'profileId': profileId,
      'fullName': fullName,
      'phone': phone,
      'sellerId': sellerId,
      'routeId': routeId,
      'routeName': routeName,
      'deliverySequence': deliverySequence,
      'deliveryShift': deliveryShift,
      'location': location,
      'milkType': milkType,
      'ratePerLiter': ratePerLiter,
      'dailyQuantityLiters': dailyQuantityLiters,
      'dailyQuantityMl': dailyQuantityMl,
      'status': status,
    };
  }

  @override
  Future<void> updateCustomer(String id, Map<String, dynamic> updates) async {
    lastUpdatedCustomerId = id;
    lastUpdateCustomerUpdates = updates;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSellerRepository implements SellerRepository {
  Map<String, dynamic>? lastSellerUpdateCall;

  @override
  Future<void> updateSellerProfileAndDetails({
    required String sellerId,
    required String profileId,
    required String fullName,
    required String phone,
    required String routeName,
    String? location,
    required String status,
  }) async {
    lastSellerUpdateCall = {
      'sellerId': sellerId,
      'profileId': profileId,
      'fullName': fullName,
      'phone': phone,
      'routeName': routeName,
      'location': location,
      'status': status,
    };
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

  Widget wrapWithRouter({
    required Widget home,
    List<Override> overrides = const [],
    double textScale = 1.0,
    List<GoRoute> extraRoutes = const [],
  }) {
    final router = GoRouter(
      initialLocation: '/test',
      routes: [
        GoRoute(
          path: '/test',
          builder: (_, __) => home,
        ),
        ...extraRoutes,
      ],
    );

    return ProviderScope(
      overrides: overrides,
      child: MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
      ),
    );
  }

  group('Phase D: Auth, Admin Detail/Edit & Explore Products (360x780)', () {
    testWidgets(
      'LoginScreen renders Stitch Bento UI without demo credentials/OTP fallback and zero overflows',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();

        await tester.pumpWidget(
          wrapWithRouter(
            home: const LoginScreen(),
            overrides: [
              localeProvider.overrideWith((_) => LocaleNotifier(const Locale('en'))),
            ],
            extraRoutes: [
              GoRoute(
                path: '/signup',
                builder: (_, __) => const Scaffold(body: Text('Signup Route')),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('MH'), findsOneWidget);
        expect(find.text('Welcome Back'), findsOneWidget);
        expect(find.text('Mobile OTP'), findsOneWidget);
        expect(find.text('Email & Password'), findsOneWidget);
        expect(find.text('Get OTP'), findsOneWidget);

        // No hardcoded demo chips or fake OTP hints
        expect(find.textContaining('Quick Demo Fill'), findsNothing);
        expect(find.textContaining('123456'), findsNothing);
        expect(find.textContaining('ramesh@milkhub.in'), findsNothing);
        expect(find.textContaining('Seller (Ramesh)'), findsNothing);

        // Toggle to Email & Password tab
        await tester.tap(find.text('Email & Password'));
        await tester.pumpAndSettle();

        expect(find.text('Sign In'), findsOneWidget);
        expect(find.text('Forgot Password?'), findsOneWidget);
        expect(find.text('Remember me'), findsOneWidget);
        expect(find.textContaining('Quick Demo Fill'), findsNothing);

        // Toggle bilingual switch to Hindi
        await tester.tap(find.text('हिं'));
        await tester.pumpAndSettle();
        expect(find.text('नमस्ते! लॉगिन करें'), findsOneWidget);
        expect(find.text('साइन इन करें'), findsOneWidget);

        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'SignupScreen renders 3 role Bento cards, clean name hint, and Wrap footer with zero overflows',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();

        await tester.pumpWidget(
          wrapWithRouter(
            home: const SignupScreen(),
            overrides: [
              localeProvider.overrideWith((_) => LocaleNotifier(const Locale('en'))),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Join MilkHub Network'), findsOneWidget);
        expect(find.text('Customer'), findsOneWidget);
        expect(find.text('Delivery'), findsOneWidget);
        expect(find.text('Admin'), findsOneWidget);
        expect(find.text('Enter your full name'), findsOneWidget);
        expect(find.textContaining('Ramesh Sharma'), findsNothing);
        expect(find.text('Complete Registration'), findsOneWidget);

        await tester.tap(find.text('Delivery'));
        await tester.pumpAndSettle();

        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'EditCustomerScreen supports paused status, route matching, shift pills, sequence stepper, and save',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final fakeRepo = _FakeCustomerRepository();

        final customer = Customer(
          id: 'cust-1',
          userId: 'user-c1',
          sellerId: 'seller-1',
          routeId: null,
          routeName: 'Ward 5 Morning',
          deliverySequence: 1,
          deliveryShift: 'morning',
          location: 'Flat 101',
          milkType: 'cow',
          ratePerLiter: 65,
          dailyQuantityLiters: 1,
          dailyQuantityMl: 500,
          status: 'paused',
          fullName: 'Ananya Verma',
          phone: '9876543210',
        );

        final sellers = [
          Seller(
            id: 'seller-1',
            userId: 'user-s1',
            routeName: 'Ward 5 Morning',
            fullName: 'Vikram Singh',
            phone: '9988776655',
          ),
        ];

        final routes = [
          DeliveryRoute(
            id: 'route-1',
            name: 'Ward 5 Morning',
            shift: 'morning',
          ),
          DeliveryRoute(
            id: 'route-2',
            name: 'Sector 9 Evening',
            shift: 'evening',
          ),
        ];

        await tester.pumpWidget(
          wrapWithRouter(
            home: const EditCustomerScreen(customerId: 'cust-1'),
            overrides: [
              customerRepositoryProvider.overrideWithValue(fakeRepo),
              customerByIdProvider('cust-1').overrideWith((_) async => customer),
              allSellersProvider.overrideWith((_) async => sellers),
              allRoutesProvider.overrideWith((_) async => routes),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Edit Customer'), findsOneWidget);
        expect(find.text('Ananya Verma'), findsWidgets);
        expect(find.text('PAUSED'), findsOneWidget);
        expect(find.text('Paused'), findsOneWidget);
        expect(find.text('#1'), findsOneWidget);

        // Tap Evening shift pill
        await tester.ensureVisible(find.text('Evening'));
        await tester.tap(find.text('Evening'));
        await tester.pumpAndSettle();

        // Increment sequence stepper twice -> #3
        await tester.ensureVisible(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_circle_outline_rounded));
        await tester.pumpAndSettle();
        expect(find.text('#3'), findsOneWidget);

        // Scroll to Save Changes and tap
        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastProfileAndDetailsCall, isNotNull);
        expect(fakeRepo.lastProfileAndDetailsCall!['status'], 'paused');
        expect(fakeRepo.lastProfileAndDetailsCall!['deliveryShift'], 'evening');
        expect(fakeRepo.lastProfileAndDetailsCall!['deliverySequence'], 3);
        expect(fakeRepo.lastProfileAndDetailsCall!['routeId'], 'route-1');
        expect(fakeRepo.lastProfileAndDetailsCall!['routeName'], 'Ward 5 Morning');
        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'EditSellerScreen renders allRoutesProvider dropdown with legacy fallback and saves cleanly',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();
        final fakeRepo = _FakeSellerRepository();

        final seller = Seller(
          id: 'seller-1',
          userId: 'user-s1',
          routeName: 'Legacy Ward 2',
          location: 'North Gate',
          status: 'active',
          fullName: 'Suresh Yadav',
          phone: '9876501234',
        );

        final routes = [
          DeliveryRoute(id: 'r1', name: 'Ward 5 Morning', shift: 'morning'),
          DeliveryRoute(id: 'r2', name: 'Sector 9 Evening', shift: 'evening'),
        ];

        await tester.pumpWidget(
          wrapWithRouter(
            home: const EditSellerScreen(sellerId: 'seller-1'),
            overrides: [
              sellerRepositoryProvider.overrideWithValue(fakeRepo),
              sellerByIdProvider('seller-1').overrideWith((_) async => seller),
              allRoutesProvider.overrideWith((_) async => routes),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Edit Seller'), findsOneWidget);
        expect(find.text('Suresh Yadav'), findsWidgets);
        expect(find.text('Legacy Ward 2 (Legacy)'), findsOneWidget);

        await tester.ensureVisible(find.text('Save Changes'));
        await tester.tap(find.text('Save Changes'));
        await tester.pumpAndSettle();

        expect(fakeRepo.lastSellerUpdateCall, isNotNull);
        expect(fakeRepo.lastSellerUpdateCall!['routeName'], 'Legacy Ward 2');
        expect(fakeRepo.lastSellerUpdateCall!['status'], 'active');
        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'CustomerDetailScreen renders Bento cards, Quick Actions, Billing & Payment History with zero overflows',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();

        final customer = Customer(
          id: 'cust-1',
          userId: 'user-c1',
          sellerId: 'seller-1',
          sellerName: 'Vikram Singh',
          routeName: 'Ward 5 Morning',
          deliverySequence: 4,
          deliveryShift: 'morning',
          location: 'House 22, Green Park',
          milkType: 'buffalo',
          ratePerLiter: 72,
          dailyQuantityLiters: 2,
          dailyQuantityMl: 500,
          status: 'active',
          fullName: 'Meera Kapoor',
          phone: '9876543210',
          createdAt: DateTime(2026, 1, 15),
        );

        final bills = [
          CustomerBill(
            id: 'bill-1',
            customerId: 'cust-1',
            sellerId: 'seller-1',
            billMonth: DateTime(2026, 10, 1),
            totalQuantityLiters: 75,
            totalAmount: 5400,
            paidAmount: 4000,
            pendingAmount: 1400,
            status: 'partial',
          ),
        ];

        final payments = [
          CollectionEntry(
            id: 'col-1',
            customerId: 'cust-1',
            sellerId: 'seller-1',
            billMonth: DateTime(2026, 10, 1),
            amountPaid: 4000,
            paidOn: DateTime(2026, 10, 20),
            paymentMode: 'upi',
          ),
        ];

        await tester.pumpWidget(
          wrapWithRouter(
            home: const CustomerDetailScreen(customerId: 'cust-1'),
            overrides: [
              customerByIdProvider('cust-1').overrideWith((_) async => customer),
              customerBillsProvider('cust-1').overrideWith((_) async => bills),
              customerCollectionsProvider('cust-1')
                  .overrideWith((_) async => payments),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Customer Details'), findsOneWidget);
        expect(find.text('Meera Kapoor'), findsOneWidget);
        expect(find.textContaining('2 L 500 ml'), findsOneWidget);
        expect(find.text('₹72/L'), findsOneWidget);
        expect(find.text('View Monthly Calendar'), findsOneWidget);
        expect(find.text('Collect Payment'), findsOneWidget);
        expect(find.text('Record Sale'), findsOneWidget);
        expect(find.text('₹4000.00'), findsOneWidget);
        expect(find.textContaining('UPI'), findsOneWidget);
        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'SellerDetailScreen renders stock progress, 2x2 bills summary, customers, and collections with zero overflows',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();

        final seller = Seller(
          id: 'seller-1',
          userId: 'user-s1',
          routeName: 'Ward 5 Morning',
          location: 'Sector 14',
          assignedMilkLiters: 25,
          assignedMilkMl: 500,
          status: 'active',
          fullName: 'Vikram Singh',
          phone: '9876543210',
          createdAt: DateTime(2026, 2, 1),
        );

        final customers = [
          Customer(
            id: 'cust-1',
            userId: 'user-c1',
            sellerId: 'seller-1',
            deliverySequence: 2,
            milkType: 'cow',
            ratePerLiter: 60,
            dailyQuantityLiters: 1,
            dailyQuantityMl: 500,
            fullName: 'Meera Kapoor',
          ),
        ];

        final bills = [
          CustomerBill(
            id: 'b1',
            customerId: 'cust-1',
            sellerId: 'seller-1',
            billMonth: DateTime(2026, 10, 1),
            totalAmount: 2700,
            paidAmount: 2000,
            pendingAmount: 700,
            status: 'partial',
          ),
        ];

        final collections = [
          CollectionEntry(
            id: 'c1',
            customerId: 'cust-1',
            sellerId: 'seller-1',
            billMonth: DateTime(2026, 10, 1),
            amountPaid: 2000,
            paidOn: DateTime(2026, 10, 22),
            paymentMode: 'cash',
            customerName: 'Meera Kapoor',
          ),
        ];

        await tester.pumpWidget(
          wrapWithRouter(
            home: const SellerDetailScreen(sellerId: 'seller-1'),
            overrides: [
              sellerByIdProvider('seller-1').overrideWith((_) async => seller),
              sellerTodaySoldProvider('seller-1').overrideWith((_) async => 15.0),
              customersBySellerProvider('seller-1')
                  .overrideWith((_) async => customers),
              sellerBillsProvider('seller-1').overrideWith((_) async => bills),
              sellerCollectionsProvider('seller-1')
                  .overrideWith((_) async => collections),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Seller Details'), findsOneWidget);
        expect(find.text('Vikram Singh'), findsOneWidget);
        expect(find.text('25 L 500 ml'), findsOneWidget);
        expect(find.text('15.0 L'), findsOneWidget);
        expect(find.text('#2'), findsOneWidget);
        expect(find.text('1 L 500 ml'), findsOneWidget);
        expect(find.text('₹2000.00'), findsOneWidget);
        expect(overflows, isEmpty);
      },
    );

    testWidgets(
      'ExploreProductsScreen renders Bento product grid cleanly at 360x780 with 1.2x text scale',
      (tester) async {
        setMobileViewport(tester);
        final overflows = captureOverflowErrors();

        await tester.pumpWidget(
          wrapWithRouter(
            home: const ExploreProductsScreen(),
            textScale: 1.2,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Explore Products'), findsOneWidget);
        expect(find.text('Fresh Cow Milk'), findsOneWidget);
        expect(find.text('Buffalo Milk'), findsOneWidget);
        expect(find.text('Mixed Milk'), findsOneWidget);
        expect(find.text('Paneer'), findsOneWidget);
        expect(find.text('Curd'), findsOneWidget);
        expect(find.text('Desi Ghee'), findsOneWidget);
        expect(overflows, isEmpty);
      },
    );
  });
}
