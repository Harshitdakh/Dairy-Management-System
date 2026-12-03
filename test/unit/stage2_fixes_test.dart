import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:milk_hub/config/theme.dart';
import 'package:milk_hub/features/admin/admin_analytics_screen.dart';
import 'package:milk_hub/features/admin/admin_dashboard_screen.dart';
import 'package:milk_hub/features/admin/assign_milk_screen.dart';
import 'package:milk_hub/features/admin/customer_management_screen.dart';
import 'package:milk_hub/features/common/notifications_screen.dart';
import 'package:milk_hub/l10n/app_localizations.dart';
import 'package:milk_hub/models/collection_entry.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/delivery_pause.dart';
import 'package:milk_hub/models/delivery_route.dart';
import 'package:milk_hub/models/milk_assignment.dart';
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
import 'package:milk_hub/widgets/qr_image_display.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Stage 2 Fixes Verification', () {
    testWidgets(
        'AppTheme floatingActionButtonTheme does not force CircleBorder',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {},
              icon: const Icon(Icons.add),
              label: const Text('New Route'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(AppTheme.lightTheme.floatingActionButtonTheme.shape, isNull);
    });

    test('NotificationModel supports route and copyWith', () {
      final n = NotificationModel(
        id: 'n-1',
        title: 'Pending Dues',
        message: 'Collect dues',
        targetRole: 'admin',
        type: 'payment',
        route: '/reports/collections',
      );
      expect(n.route, '/reports/collections');
      expect(n.isRead, isFalse);

      final updated = n.copyWith(isRead: true, route: '/admin');
      expect(updated.isRead, isTrue);
      expect(updated.route, '/admin');
      expect(updated.toJson()['route'], '/admin');

      final parsed = NotificationModel.fromJson({
        'id': 'n-2',
        'title': 'Test',
        'message': 'Body',
        'target_role': 'seller',
      });
      expect(parsed.route, isNull);
      expect(parsed.isRead, isFalse);
    });

    test('readNotificationIdsProvider persists markRead and markAllRead',
        () async {
      final container = ProviderContainer(
        overrides: [
          profileProvider.overrideWith(
            (ref) async => Profile(
              id: 'user-admin-1',
              role: 'admin',
              fullName: 'Admin',
            ),
          ),
          notificationsProvider.overrideWith(
            (ref) async => [
              NotificationModel(
                id: 'a1',
                title: 'A1',
                message: 'M1',
                targetRole: 'admin',
              ),
              NotificationModel(
                id: 'a2',
                title: 'A2',
                message: 'M2',
                targetRole: 'admin',
              ),
            ],
          ),
        ],
      );
      addTearDown(container.dispose);

      // Wait for async providers
      await container.read(profileProvider.future);
      await container.read(notificationsProvider.future);
      expect(container.read(unreadNotificationsCountProvider), 2);

      await container.read(readNotificationIdsProvider.notifier).markRead('a1');
      expect(container.read(unreadNotificationsCountProvider), 1);

      await container
          .read(readNotificationIdsProvider.notifier)
          .markAllRead(['a1', 'a2']);
      expect(container.read(unreadNotificationsCountProvider), 0);

      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('read_notification_ids_user-admin-1'),
        containsAll(['a1', 'a2']),
      );
    });

    testWidgets(
        'QrImageDisplay falls back to QrImageView for null/missing local path',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                QrImageDisplay(
                  upiData: 'upi://pay?pa=milkhub@upi&pn=MilkHub&cu=INR',
                  customImageUrl: null,
                  size: 150,
                ),
                QrImageDisplay(
                  upiData: 'upi://pay?pa=milkhub@upi&pn=MilkHub&cu=INR',
                  customImageUrl: '/non/existent/qr_missing_12345.png',
                  size: 150,
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(QrImageView), findsNWidgets(2));
    });

    testWidgets(
        'NotificationsScreen renders Mark All Read and navigates on card tap',
        (tester) async {
      String? pushedRoute;
      final router = GoRouter(
        initialLocation: '/notifications',
        routes: [
          GoRoute(
            path: '/notifications',
            builder: (_, __) => const NotificationsScreen(),
          ),
          GoRoute(
            path: '/reports/collections',
            builder: (_, __) {
              pushedRoute = '/reports/collections';
              return const Scaffold(body: Text('Collections Route'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileProvider.overrideWith(
              (ref) async => Profile(
                id: 'u1',
                role: 'admin',
                fullName: 'Owner',
              ),
            ),
            notificationsProvider.overrideWith(
              (ref) async => [
                NotificationModel(
                  id: 'due-1',
                  title: 'Pending Monthly Dues (2)',
                  message: '₹1200 due',
                  targetRole: 'admin',
                  type: 'payment',
                  route: '/reports/collections',
                  createdAt: DateTime(2026, 11, 28, 9, 0),
                ),
              ],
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

      expect(find.text('Mark All Read'), findsOneWidget);
      await tester.tap(find.text('Pending Monthly Dues (2)'));
      await tester.pumpAndSettle();

      expect(pushedRoute, '/reports/collections');
      expect(find.text('Collections Route'), findsOneWidget);
    });

    testWidgets(
        'AdminDashboardScreen shows operational pills and 3 shift pills without overflow on 360dp',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final overflows = <FlutterErrorDetails>[];
      final oldOnError = FlutterError.onError;
      FlutterError.onError = (details) {
        if (details.exceptionAsString().contains('RenderFlex overflowed')) {
          overflows.add(details);
        }
        oldOnError?.call(details);
      };
      addTearDown(() => FlutterError.onError = oldOnError);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileProvider.overrideWith(
              (ref) async => Profile(
                id: 'admin-1',
                role: 'admin',
                fullName: 'Ramesh',
              ),
            ),
            customerCountProvider.overrideWith((ref) async => 2),
            allCustomersProvider.overrideWith((ref) async => []),
            allSalesProvider.overrideWith((ref) async => <MilkSale>[]),
            todayVolumeProvider.overrideWith((ref) async => 0.0),
            todayRevenueProvider.overrideWith((ref) async => 0.0),
            collectionSummaryProvider.overrideWith(
              (ref, m) async => {'total': 0.0, 'paid': 0.0, 'pending': 0.0},
            ),
            allPendingPausesProvider
                .overrideWith((ref) async => <DeliveryPause>[]),
            notificationsProvider
                .overrideWith((ref) async => <NotificationModel>[]),
            allRoutesProvider.overrideWith(
              (ref) async => [
                DeliveryRoute(
                  id: 'r1',
                  name: 'Morning East',
                  shift: 'morning',
                  customerCount: 4,
                ),
              ],
            ),
            hiredSellersProvider.overrideWithValue(const AsyncData(<Seller>[])),
          ],
          child: MaterialApp(
            home: const AdminDashboardScreen(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(overflows, isEmpty);
      expect(find.text('Collect Dues / बकाया वसूली'), findsOneWidget);
      expect(find.text('Assign Stock / स्टॉक बाँटें'), findsOneWidget);
      expect(find.text('Morning AM / सुबह'), findsOneWidget);
      expect(find.text('Evening PM / शाम'), findsOneWidget);
      expect(find.text('All Shifts / दोनों'), findsOneWidget);
      expect(find.text('Collection Reminder'), findsNothing);
      expect(find.text('Stock Refill'), findsNothing);
    });

    testWidgets(
        'CustomerManagementScreen search filters by name, phone, location, and route',
        (tester) async {
      final customers = [
        Customer(
          id: 'c1',
          userId: 'u1',
          fullName: 'Suresh Verma',
          phone: '9876543210',
          location: 'Sector 14',
          routeName: 'North Route',
          milkType: 'cow',
          ratePerLiter: 65,
          dailyQuantityLiters: 2,
        ),
        Customer(
          id: 'c2',
          userId: 'u2',
          fullName: 'Anita Sharma',
          phone: '9123456789',
          location: 'Gandhi Nagar',
          routeName: 'South Route',
          milkType: 'buffalo',
          ratePerLiter: 75,
          dailyQuantityLiters: 1,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allCustomersProvider.overrideWith((ref) async => customers),
            allRoutesProvider.overrideWith((ref) async => <DeliveryRoute>[]),
            allPendingPausesProvider
                .overrideWith((ref) async => <DeliveryPause>[]),
          ],
          child: MaterialApp(
            home: const CustomerManagementScreen(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suresh Verma'), findsOneWidget);
      expect(find.text('Anita Sharma'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Gandhi');
      await tester.pumpAndSettle();

      expect(find.text('Suresh Verma'), findsNothing);
      expect(find.text('Anita Sharma'), findsOneWidget);
    });

    testWidgets(
        'AssignMilkScreen +2.0L Buffer pre-fills 2 L and 0 ml in bottom sheet',
        (tester) async {
      final seller = Seller(
        id: 's1',
        userId: 'su1',
        routeName: 'East Route',
        fullName: 'Mohan',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            allSellersProvider.overrideWith((ref) async => [seller]),
            todayIntakeProvider.overrideWith((ref) async => 10.0),
            todayAssignmentsProvider
                .overrideWith((ref) async => <MilkAssignment>[]),
          ],
          child: MaterialApp(
            home: const AssignMilkScreen(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('+2.0L Buffer'));
      await tester.pumpAndSettle();

      expect(find.text('Assign Milk Stock'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets(
        'AdminAnalyticsScreen persists verified cash handover and shows badge',
        (tester) async {
      final seller = Seller(
        id: 's-partner-1',
        userId: 'u-partner-1',
        routeName: 'West Route',
        fullName: 'Vikram Rider',
      );
      final collection = CollectionEntry(
        id: 'col-1',
        customerId: 'c1',
        sellerId: 's-partner-1',
        billMonth: DateTime(DateTime.now().year, DateTime.now().month),
        paidOn: DateTime.now(),
        amountPaid: 500,
        paymentMode: 'cash',
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            profileProvider.overrideWith(
              (ref) async => Profile(
                id: 'u-admin',
                role: 'admin',
                fullName: 'Owner',
              ),
            ),
            allSalesProvider.overrideWith((ref) async => <MilkSale>[]),
            allSellersProvider.overrideWith((ref) async => [seller]),
            collectionSummaryProvider.overrideWith(
              (ref, m) async => {'total': 500.0, 'paid': 500.0, 'pending': 0.0},
            ),
            collectionsProvider.overrideWith((ref, m) async => [collection]),
          ],
          child: MaterialApp(
            home: const AdminAnalyticsScreen(),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final btnFinder = find.text('Verify Cash Handover / रोकड़ मिलान');
      expect(btnFinder, findsOneWidget);
      await tester.ensureVisible(btnFinder);
      await tester.tap(btnFinder);
      await tester.pumpAndSettle();

      expect(find.textContaining('Handover Verified ✓'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      expect(
        prefs.getDouble('cash_handover_verified_s-partner-1_$todayStr'),
        500.0,
      );
    });
  });
}
