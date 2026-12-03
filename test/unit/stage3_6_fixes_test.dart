import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:milk_hub/core/milk_utils.dart';
import 'package:milk_hub/features/customer/customer_analytics_screen.dart';
import 'package:milk_hub/models/collection_entry.dart';
import 'package:milk_hub/models/customer_bill.dart';
import 'package:milk_hub/models/daily_reconciliation.dart';
import 'package:milk_hub/providers/auth_provider.dart';
import 'package:milk_hub/providers/billing_provider.dart';
import 'package:milk_hub/providers/customer_provider.dart';
import 'package:milk_hub/providers/milk_provider.dart';
import 'package:milk_hub/providers/notification_provider.dart';
import 'package:milk_hub/providers/pause_provider.dart';
import 'package:milk_hub/providers/route_provider.dart';
import 'package:milk_hub/providers/seller_provider.dart';

void main() {
  group('MilkUtils.fromDecimal precision', () {
    test('handles exact fractional liters without truncating ml', () {
      expect(MilkUtils.fromDecimal(1.25), (liters: 1, ml: 250));
      expect(MilkUtils.fromDecimal(1.5), (liters: 1, ml: 500));
      expect(MilkUtils.fromDecimal(1.75), (liters: 1, ml: 750));
      expect(MilkUtils.fromDecimal(0.3), (liters: 0, ml: 300));
      expect(MilkUtils.fromDecimal(2.0), (liters: 2, ml: 0));
    });

    test('rounds floating point edge values without returning ml == 1000', () {
      expect(MilkUtils.fromDecimal(0.9999), (liters: 1, ml: 0));
      expect(MilkUtils.fromDecimal(1.9996), (liters: 2, ml: 0));
      expect(MilkUtils.fromDecimal(0.1 + 0.2), (liters: 0, ml: 300));
    });
  });

  group('formatKhataDueBadge', () {
    test('returns All Clear when there are no dues', () {
      expect(
        formatKhataDueBadge(
          selectedMonth: DateTime(2026, 11),
          hasDues: false,
          now: DateTime(2026, 12, 10),
        ),
        'All Clear ✓',
      );
    });

    test('returns Due by dd MMM before or on the 5th of next month', () {
      expect(
        formatKhataDueBadge(
          selectedMonth: DateTime(2026, 11),
          hasDues: true,
          now: DateTime(2026, 11, 28),
        ),
        'Due by 05 Dec',
      );
      expect(
        formatKhataDueBadge(
          selectedMonth: DateTime(2026, 11),
          hasDues: true,
          now: DateTime(2026, 12, 5, 23, 59),
        ),
        'Due by 05 Dec',
      );
    });

    test('returns Overdue X Days after the 5th of next month', () {
      expect(
        formatKhataDueBadge(
          selectedMonth: DateTime(2026, 11),
          hasDues: true,
          now: DateTime(2026, 12, 9),
        ),
        'Overdue 4 Days',
      );
    });
  });

  group('computeMonthlyKhataTotals', () {
    final month = DateTime(2026, 11);

    test('uses realBill totals when persisted bill exists', () {
      final realBill = CustomerBill(
        id: 'bill-1',
        customerId: 'cust-1',
        sellerId: 'seller-1',
        billMonth: month,
        totalQuantityLiters: 30,
        totalAmount: 2040,
        paidAmount: 1000,
        pendingAmount: 1040,
        status: 'partial',
      );

      final result = computeMonthlyKhataTotals(
        realBill: realBill,
        calculatedBilled: 1900,
        collections: [
          CollectionEntry(
            id: 'col-1',
            customerId: 'cust-1',
            sellerId: 'seller-1',
            billMonth: month,
            paidOn: DateTime(2026, 11, 15),
            amountPaid: 500,
            paymentMode: 'upi',
          ),
        ],
        customerId: 'cust-1',
      );

      expect(result.totalBilled, 2040.0);
      expect(result.totalPaid, 1000.0);
      expect(result.pendingAmount, 1040.0);
    });

    test('computes billed, customer-filtered paid, and pending when realBill is null', () {
      final collections = [
        CollectionEntry(
          id: 'col-1',
          customerId: 'cust-1',
          sellerId: 'seller-1',
          billMonth: month,
          paidOn: DateTime(2026, 11, 10),
          amountPaid: 400,
          paymentMode: 'cash',
        ),
        CollectionEntry(
          id: 'col-2',
          customerId: 'cust-2',
          sellerId: 'seller-1',
          billMonth: month,
          paidOn: DateTime(2026, 11, 11),
          amountPaid: 999,
          paymentMode: 'upi',
        ),
        CollectionEntry(
          id: 'col-3',
          customerId: 'cust-1',
          sellerId: 'seller-1',
          billMonth: month,
          paidOn: DateTime(2026, 11, 18),
          amountPaid: 250,
          paymentMode: 'upi',
        ),
      ];

      final result = computeMonthlyKhataTotals(
        realBill: null,
        calculatedBilled: 1360.0,
        collections: collections,
        customerId: 'cust-1',
      );

      expect(result.totalBilled, 1360.0);
      expect(result.totalPaid, 650.0);
      expect(result.pendingAmount, 710.0);
    });
  });

  group('Session-scoped providers default cleanly when signed out', () {
    test('return empty/zero typed defaults when profileProvider is null', () async {
      final container = ProviderContainer(
        overrides: [
          profileProvider.overrideWith((ref) async => null),
        ],
      );
      addTearDown(container.dispose);

      await container.read(profileProvider.future);

      expect(await container.read(allSellersProvider.future), isEmpty);
      expect(await container.read(currentSellerProvider.future), isNull);
      expect(await container.read(sellerCountProvider.future), 0);
      expect(await container.read(allCustomersProvider.future), isEmpty);
      expect(await container.read(currentCustomerProvider.future), isNull);
      expect(await container.read(customerCountProvider.future), 0);
      expect(await container.read(allRoutesProvider.future), isEmpty);
      expect(await container.read(allPendingPausesProvider.future), isEmpty);
      expect(await container.read(allSalesProvider.future), isEmpty);
      expect(await container.read(todayVolumeProvider.future), 0.0);
      expect(await container.read(todayRevenueProvider.future), 0.0);
      expect(await container.read(todayIntakeProvider.future), 0.0);
      expect(await container.read(todayDeliveredProvider.future), 0.0);
      expect(
        await container.read(dailyReconciliationProvider.future),
        isA<DailyReconciliation>()
            .having((r) => r.intakeVolume, 'intakeVolume', 0.0)
            .having((r) => r.deliveredVolume, 'deliveredVolume', 0.0),
      );
      expect(await container.read(todayAssignmentsProvider.future), isEmpty);
      expect(await container.read(notificationsProvider.future), isEmpty);
    });
  });
}
