import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:milk_hub/features/common/collections_screen.dart';
import 'package:milk_hub/features/common/monthly_income_report_screen.dart';
import 'package:milk_hub/features/payment/doorstep_cash_dialog.dart';
import 'package:milk_hub/features/payment/upi_qr_dialog.dart';
import 'package:milk_hub/models/collection_entry.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/customer_bill.dart';
import 'package:milk_hub/models/profile.dart';
import 'package:milk_hub/models/seller.dart';
import 'package:milk_hub/providers/auth_provider.dart';
import 'package:milk_hub/providers/billing_provider.dart';
import 'package:milk_hub/providers/customer_provider.dart';
import 'package:milk_hub/providers/seller_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../helpers/dairy_test_fixtures.dart';
import '../helpers/in_memory_billing_repository.dart';
import '../helpers/in_memory_dairy_data_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Phase B: Collections & Payment Hub Tests', () {
    late InMemoryDairyDataStore dataStore;
    late InMemoryBillingRepository billingRepo;

    setUp(() {
      dataStore = InMemoryDairyDataStore();
      dataStore.seedDefaults();
      billingRepo = InMemoryBillingRepository(dataStore);
    });

    testWidgets(
      'DoorstepCashDialog falls back to ownerSellerIdProvider when bill.sellerId is empty and customer.sellerId is null',
      (tester) async {
        final month = DateTime(DateTime.now().year, DateTime.now().month, 1);
        final unmappedCustomer = Customer(
          id: 'cust-solo-1',
          userId: 'u-solo-1',
          sellerId: null,
          milkType: 'cow',
          ratePerLiter: 60,
          dailyQuantityLiters: 2,
          fullName: 'Solo Owner Customer',
          phone: '9876543210',
          location: 'Sector 12',
        );
        final billWithEmptySeller = CustomerBill(
          id: 'bill-solo-1',
          customerId: unmappedCustomer.id,
          sellerId: '',
          billMonth: month,
          totalQuantityLiters: 20,
          totalAmount: 1200,
          paidAmount: 200,
          pendingAmount: 1000,
          status: 'partial',
          customerName: unmappedCustomer.fullName,
        );
        dataStore.customers[unmappedCustomer.id] = unmappedCustomer;
        dataStore.upsertBill(billWithEmptySeller);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              billingRepositoryProvider.overrideWithValue(billingRepo),
              ownerSellerIdProvider.overrideWith(
                (ref) async => DairyTestFixtures.adminOwnerId,
              ),
              allSellersProvider.overrideWith((ref) async => const <Seller>[]),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: DoorstepCashDialog(
                  bill: billWithEmptySeller,
                  customer: unmappedCustomer,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('1000.00'), findsOneWidget);
        final submitBtn = find.widgetWithText(FilledButton, 'नकद मिला');
        expect(submitBtn, findsOneWidget);

        await tester.tap(submitBtn);
        await tester.pumpAndSettle();

        final collections = await billingRepo.getCollections(
          customerId: unmappedCustomer.id,
        );
        expect(collections.length, equals(1));
        expect(collections.first.sellerId, equals(DairyTestFixtures.adminOwnerId));
        expect(collections.first.amountPaid, equals(1000.0));
        expect(collections.first.paymentMode, equals('cash'));

        final updatedBill =
            (await billingRepo.getBills(customerId: unmappedCustomer.id)).first;
        expect(updatedBill.status, equals('paid'));
        expect(updatedBill.pendingAmount, equals(0));
      },
    );

    testWidgets(
      'UpiQrDialog displays real 0.0 L and computed rate (never fake 42.5 or ₹65 / L), plus confirm callback',
      (tester) async {
        final zeroLitersBill = CustomerBill(
          id: 'bill-real-1',
          customerId: 'cust-101',
          sellerId: DairyTestFixtures.seller1Id,
          billMonth: DateTime(2026, 11, 1),
          totalQuantityLiters: 0.0,
          totalAmount: 500.0,
          paidAmount: 0.0,
          pendingAmount: 500.0,
          status: 'pending',
          customerName: 'Amit Sharma',
          sellerName: 'Shree Krishna Dairy',
        );

        String? confirmedUtr;

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UpiQrDialog(
                bill: zeroLitersBill,
                sellerUpiId: 'shreedairy@oksbi',
                sellerName: 'Shree Krishna Dairy',
                customerName: 'Amit Sharma',
                onConfirmUpiReceived: (utr) async {
                  confirmedUtr = utr ?? 'NONE';
                },
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0.0 L'), findsOneWidget);
        expect(find.textContaining('42.5'), findsNothing);
        expect(find.textContaining('₹65 / L'), findsNothing);
        expect(find.byType(QrImageView), findsOneWidget);

        final confirmBtn = find.text('Confirm UPI Received (UPI मिला)');
        expect(confirmBtn, findsOneWidget);
        await tester.ensureVisible(confirmBtn);
        await tester.tap(confirmBtn);
        await tester.pumpAndSettle();
        expect(confirmedUtr, equals('NONE'));

        // Also verify computed rate when liters > 0 and customQrImageUrl fallback
        final meteredBill = CustomerBill(
          id: 'bill-real-2',
          customerId: 'cust-101',
          sellerId: DairyTestFixtures.seller1Id,
          billMonth: DateTime(2026, 11, 1),
          totalQuantityLiters: 10.0,
          totalAmount: 700.0,
          paidAmount: 0.0,
          pendingAmount: 700.0,
          status: 'pending',
          customerName: 'Amit Sharma',
          sellerName: 'Shree Krishna Dairy',
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: UpiQrDialog(
                bill: meteredBill,
                sellerUpiId: 'shreedairy@oksbi',
                customQrImageUrl: 'https://invalid.example.test/qr.png',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('10.0 L'), findsOneWidget);
        expect(find.text('₹70 / L'), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
      },
    );

    testWidgets(
      'CollectionsScreen and MonthlyIncomeReportScreen render cleanly on 360x780 viewport with zero RenderFlex overflow',
      (tester) async {
        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
          prevOnError?.call(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final nowMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
        final sampleBill = DairyTestFixtures.createBill(
          customerId: 'cust-101',
          billMonth: nowMonth,
          totalQuantityLiters: 30,
          totalAmount: 1800,
          paidAmount: 600,
          pendingAmount: 1200,
          status: 'partial',
        );
        final sampleCollection = CollectionEntry(
          id: 'coll-1',
          customerId: 'cust-101',
          sellerId: DairyTestFixtures.seller1Id,
          billMonth: nowMonth,
          amountPaid: 600,
          paidOn: DateTime.now(),
          paymentMode: 'upi',
          notes: 'UPI settled',
          customerName: 'Amit Sharma',
        );

        final adminProfile = Profile(
          id: 'admin-1',
          fullName: 'Suresh Owner',
          role: 'admin',
        );

        final baseOverrides = [
          profileProvider.overrideWith((ref) async => adminProfile),
          allCustomersProvider.overrideWith(
            (ref) async => [DairyTestFixtures.createCustomer1()],
          ),
          allSellersProvider.overrideWith((ref) async => const <Seller>[]),
          ownerSellerIdProvider.overrideWith(
            (ref) async => DairyTestFixtures.adminOwnerId,
          ),
          ownerUpiConfigProvider.overrideWith(
            (ref) async => (vpa: 'suresh@oksbi', qrImageUrl: null),
          ),
          collectionSummaryProvider.overrideWith(
            (ref, month) async => {
              'total': 1800.0,
              'paid': 600.0,
              'pending': 1200.0,
            },
          ),
          monthlyBillsProvider.overrideWith(
            (ref, query) async => [sampleBill],
          ),
          collectionsProvider.overrideWith(
            (ref, month) async => [sampleCollection],
          ),
        ];

        // 1. CollectionsScreen on 360x780
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('collections-scope'),
            overrides: baseOverrides,
            child: const MaterialApp(
              home: CollectionsScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment & Collections'), findsOneWidget);
        expect(find.text('Amit Sharma'), findsWidgets);
        expect(find.text('Collect Cash'), findsOneWidget);
        expect(find.text('UPI QR'), findsOneWidget);
        expect(find.text('WhatsApp Bill'), findsOneWidget);

        // 2. MonthlyIncomeReportScreen on 360x780 (Customer view with Pay Now & UPI QR)
        final customerProfile = Profile(
          id: 'user-c101',
          fullName: 'Amit Sharma',
          role: 'customer',
        );
        await tester.pumpWidget(
          ProviderScope(
            key: const ValueKey('invoices-scope'),
            overrides: [
              ...baseOverrides,
              profileProvider.overrideWith((ref) async => customerProfile),
              currentCustomerProvider.overrideWith(
                (ref) async => DairyTestFixtures.createCustomer1(),
              ),
            ],
            child: const MaterialApp(
              home: MonthlyIncomeReportScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Invoices & Billing'), findsOneWidget);
        expect(find.text('UPI QR'), findsOneWidget);
        expect(find.textContaining('Pay Now'), findsOneWidget);

        final overflowErrors = errors
            .where((e) => e.exceptionAsString().contains('RenderFlex overflowed'))
            .toList();
        expect(overflowErrors, isEmpty,
            reason: 'Expected zero RenderFlex overflow errors on 360x780');
      },
    );
  });
}
