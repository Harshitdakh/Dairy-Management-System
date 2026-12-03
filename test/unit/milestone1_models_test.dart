import 'package:flutter_test/flutter_test.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/daily_reconciliation.dart';
import 'package:milk_hub/models/delivery_pause.dart';
import 'package:milk_hub/models/delivery_route.dart';
import 'package:milk_hub/models/milk_delivery.dart';
import 'package:milk_hub/models/milk_sale.dart';
import 'package:milk_hub/services/pause_repository.dart';
import 'package:milk_hub/services/upi_payment_service.dart';

import '../helpers/in_memory_dairy_data_store.dart';
import '../helpers/in_memory_pause_repository.dart';

void main() {
  group('DeliveryRoute Model', () {
    test('fromJson and toJson serialization', () {
      final json = {
        'id': 'route-123',
        'name': 'Civil Lines Route',
        'seller_id': 'seller-456',
        'created_by': 'user-789',
        'shift': 'morning',
        'status': 'active',
        'description': 'Main morning route',
        'created_at': '2026-11-16T06:00:00.000Z',
        'updated_at': '2026-11-16T06:00:00.000Z',
        'sellers': {
          'profiles': {'full_name': 'Ramesh Kumar'}
        },
        'customers': [{'id': 'c1'}, {'id': 'c2'}]
      };

      final route = DeliveryRoute.fromJson(json);

      expect(route.id, 'route-123');
      expect(route.name, 'Civil Lines Route');
      expect(route.sellerId, 'seller-456');
      expect(route.shift, 'morning');
      expect(route.status, 'active');
      expect(route.sellerName, 'Ramesh Kumar');
      expect(route.customerCount, 2);

      final outJson = route.toJson();
      expect(outJson['name'], 'Civil Lines Route');
      expect(outJson['seller_id'], 'seller-456');
      expect(outJson['shift'], 'morning');
      expect(outJson['status'], 'active');
    });

    test('copyWith updates specified fields', () {
      final route = DeliveryRoute(
        id: 'r1',
        name: 'Old Route',
        shift: 'morning',
      );

      final updated = route.copyWith(
        name: 'New Route',
        shift: 'evening',
        status: 'inactive',
      );

      expect(updated.id, 'r1');
      expect(updated.name, 'New Route');
      expect(updated.shift, 'evening');
      expect(updated.status, 'inactive');
    });
  });

  group('MilkDelivery Model', () {
    test('fromJson, toJson, totalLiters calculation', () {
      final json = {
        'id': 'del-001',
        'seller_id': 'seller-01',
        'customer_id': 'cust-01',
        'sale_id': 'sale-01',
        'delivery_date': '2026-11-16',
        'milk_type': 'cow',
        'quantity_liters': 2,
        'quantity_ml': 500,
        'rate': 60,
        'amount': 150,
        'status': 'delivered',
        'shift': 'evening',
        'notes': 'Delivered early',
      };

      final delivery = MilkDelivery.fromJson(json);

      expect(delivery.id, 'del-001');
      expect(delivery.quantityLiters, 2);
      expect(delivery.quantityMl, 500);
      expect(delivery.totalLiters, 2.5);
      expect(delivery.shift, 'evening');
      expect(delivery.isDelivered, isTrue);
      expect(delivery.isSkipped, isFalse);

      final outJson = delivery.toJson();
      expect(outJson['delivery_date'], '2026-11-16');
      expect(outJson['shift'], 'evening');
      expect(outJson['quantity_liters'], 2);
      expect(outJson['quantity_ml'], 500);
      expect(outJson['amount'], 150);
    });

    test('skipped delivery flags', () {
      final delivery = MilkDelivery(
        id: 'del-002',
        sellerId: 's1',
        customerId: 'c1',
        deliveryDate: DateTime(2026, 11, 16),
        milkType: 'buffalo',
        status: 'skipped',
        shift: 'morning',
      );

      expect(delivery.isSkipped, isTrue);
      expect(delivery.isDelivered, isFalse);
      expect(delivery.totalLiters, 0.0);
    });
  });

  group('DeliveryPause Model', () {
    test('isActiveOn correctly evaluates date boundaries and status', () {
      final pause = DeliveryPause(
        id: 'pause-1',
        customerId: 'cust-1',
        startDate: DateTime(2026, 11, 15),
        endDate: DateTime(2026, 11, 20),
        status: 'approved',
      );

      expect(pause.isApproved, isTrue);
      expect(pause.isPending, isFalse);

      // Boundary tests
      expect(pause.isActiveOn(DateTime(2026, 11, 14)), isFalse);
      expect(pause.isActiveOn(DateTime(2026, 11, 15)), isTrue);
      expect(pause.isActiveOn(DateTime(2026, 11, 18, 14, 30)), isTrue);
      expect(pause.isActiveOn(DateTime(2026, 11, 20)), isTrue);
      expect(pause.isActiveOn(DateTime(2026, 11, 21)), isFalse);
    });

    test('isActiveOn returns false for non-approved pauses', () {
      final pendingPause = DeliveryPause(
        id: 'pause-2',
        customerId: 'cust-1',
        startDate: DateTime(2026, 11, 15),
        endDate: DateTime(2026, 11, 20),
        status: 'pending',
      );

      expect(pendingPause.isPending, isTrue);
      expect(pendingPause.isActiveOn(DateTime(2026, 11, 16)), isFalse);

      final rejectedPause = pendingPause.copyWith(status: 'rejected');
      expect(rejectedPause.isRejected, isTrue);
      expect(rejectedPause.isActiveOn(DateTime(2026, 11, 16)), isFalse);
    });
  });

  group('Customer Model Schema Upgrades', () {
    test('supports routeId, deliverySequence, and deliveryShift', () {
      final json = {
        'id': 'cust-100',
        'user_id': 'usr-100',
        'seller_id': 'seller-100',
        'route_id': 'route-999',
        'delivery_sequence': 5,
        'delivery_shift': 'evening',
        'milk_type': 'cow',
        'rate_per_liter': 55,
        'daily_quantity_liters': 1,
        'daily_quantity_ml': 500,
        'status': 'active',
        'delivery_routes': {'name': 'North Ring Road'},
        'profiles': {'full_name': 'Sunita Sharma', 'phone': '9876543210'}
      };

      final customer = Customer.fromJson(json);

      expect(customer.id, 'cust-100');
      expect(customer.routeId, 'route-999');
      expect(customer.deliverySequence, 5);
      expect(customer.deliveryShift, 'evening');
      expect(customer.routeName, 'North Ring Road');
      expect(customer.fullName, 'Sunita Sharma');
      expect(customer.phone, '9876543210');
      expect(customer.totalDailyLiters, 1.5);

      final outJson = customer.toJson();
      expect(outJson['route_id'], 'route-999');
      expect(outJson['delivery_sequence'], 5);
      expect(outJson['delivery_shift'], 'evening');
    });

    test('copyWith updates delivery sequence and route', () {
      final customer = Customer(
        id: 'cust-1',
        userId: 'usr-1',
        deliverySequence: 1,
        deliveryShift: 'morning',
      );

      final updated = customer.copyWith(
        routeId: 'route-new',
        deliverySequence: 2,
        deliveryShift: 'both',
      );

      expect(updated.routeId, 'route-new');
      expect(updated.deliverySequence, 2);
      expect(updated.deliveryShift, 'both');
    });
  });

  group('MilkSale Model Contract & Serialization', () {
    test('fromJson and totalLiters calculation', () {
      final json = {
        'id': 'sale-101',
        'seller_id': 'seller-01',
        'customer_id': 'cust-101',
        'milk_type': 'cow',
        'quantity_liters': 1,
        'quantity_ml': 500,
        'total_amount': 90,
        'sale_date': '2026-11-16',
        'shift': 'evening',
        'notes': 'Morning delivery completed',
        'created_at': '2026-11-16T06:30:00.000Z',
        'customers': {
          'profiles': {'full_name': 'Amit Sharma'}
        }
      };

      final sale = MilkSale.fromJson(json);

      expect(sale.id, equals('sale-101'));
      expect(sale.sellerId, equals('seller-01'));
      expect(sale.customerId, equals('cust-101'));
      expect(sale.milkType, equals('cow'));
      expect(sale.quantityLiters, equals(1));
      expect(sale.quantityMl, equals(500));
      expect(sale.totalLiters, equals(1.5));
      expect(sale.totalAmount, equals(90));
      expect(sale.shift, equals('evening'));
      expect(sale.rate, equals(60.0)); // 90 / 1.5
      expect(sale.customerName, equals('Amit Sharma'));
      expect(sale.notes, equals('Morning delivery completed'));

      final outJson = sale.toJson();
      expect(outJson['seller_id'], equals('seller-01'));
      expect(outJson['customer_id'], equals('cust-101'));
      expect(outJson['milk_type'], equals('cow'));
      expect(outJson['quantity_liters'], equals(1));
      expect(outJson['quantity_ml'], equals(500));
      expect(outJson['total_amount'], equals(90));
      expect(outJson['sale_date'], equals('2026-11-16'));
      expect(outJson['shift'], equals('evening'));
    });

    test('defaults shift to morning when omitted from json', () {
      final json = {
        'id': 'sale-103',
        'seller_id': 'seller-01',
        'customer_id': 'cust-101',
        'milk_type': 'cow',
        'quantity_liters': 1,
        'quantity_ml': 0,
        'total_amount': 60,
        'sale_date': '2026-11-16',
      };

      final sale = MilkSale.fromJson(json);
      expect(sale.shift, equals('morning'));
      expect(sale.toJson()['shift'], equals('morning'));
    });

    test(
        'MilkSale fractional volume decimal precision and rate calculation',
        () {
      final sale = MilkSale(
        id: 'sale-102',
        sellerId: 's1',
        customerId: 'c1',
        milkType: 'buffalo',
        quantityLiters: 0,
        quantityMl: 250,
        totalAmount: 17.5,
        saleDate: DateTime(2026, 11, 16),
      );

      expect(sale.totalLiters, equals(0.25));
      expect(sale.rate, equals(70.0)); // 17.5 / 0.25
    });

    test('rate returns 0.0 when totalLiters is 0', () {
      final sale = MilkSale(
        id: 'sale-104',
        sellerId: 's1',
        customerId: 'c1',
        milkType: 'cow',
        quantityLiters: 0,
        quantityMl: 0,
        totalAmount: 0,
        saleDate: DateTime(2026, 11, 16),
      );

      expect(sale.totalLiters, equals(0.0));
      expect(sale.rate, equals(0.0));
    });

    test('copyWith creates new instance with overridden fields', () {
      final sale = MilkSale(
        id: 'sale-orig',
        sellerId: 's1',
        customerId: 'c1',
        milkType: 'cow',
        quantityLiters: 1,
        quantityMl: 0,
        totalAmount: 50,
        saleDate: DateTime(2026, 11, 16),
        shift: 'morning',
      );

      final modified = sale.copyWith(
        shift: 'evening',
        quantityLiters: 2,
        totalAmount: 100,
        notes: 'Updated order',
      );

      expect(modified.id, equals('sale-orig'));
      expect(modified.shift, equals('evening'));
      expect(modified.totalLiters, equals(2.0));
      expect(modified.totalAmount, equals(100));
      expect(modified.rate, equals(50.0));
      expect(modified.notes, equals('Updated order'));
      // Original remains unchanged
      expect(sale.shift, equals('morning'));
      expect(sale.totalLiters, equals(1.0));
    });
  });

  group('DailyReconciliation Model', () {
    test('calculate produces balanced status when intake equals delivered', () {
      final recon = DailyReconciliation.calculate(
        intakeVolume: 25.0,
        deliveredVolume: 25.0,
      );

      expect(recon.intakeVolume, equals(25.0));
      expect(recon.deliveredVolume, equals(25.0));
      expect(recon.variance, closeTo(0.0, 0.001));
      expect(recon.status, equals('balanced'));
      expect(recon.isBalanced, isTrue);
      expect(recon.hasSurplus, isFalse);
      expect(recon.hasShortage, isFalse);
    });

    test('calculate produces surplus status when intake exceeds delivered', () {
      final recon = DailyReconciliation.calculate(
        intakeVolume: 30.0,
        deliveredVolume: 28.5,
      );

      expect(recon.variance, closeTo(1.5, 0.001));
      expect(recon.status, equals('surplus'));
      expect(recon.isBalanced, isFalse);
      expect(recon.hasSurplus, isTrue);
      expect(recon.hasShortage, isFalse);
    });

    test('calculate produces shortage status when delivered exceeds intake', () {
      final recon = DailyReconciliation.calculate(
        intakeVolume: 20.0,
        deliveredVolume: 22.0,
      );

      expect(recon.variance, closeTo(-2.0, 0.001));
      expect(recon.status, equals('shortage'));
      expect(recon.isBalanced, isFalse);
      expect(recon.hasSurplus, isFalse);
      expect(recon.hasShortage, isTrue);
    });

    test('toJson and fromJson round-trip', () {
      final original = DailyReconciliation.calculate(
        intakeVolume: 15.0,
        deliveredVolume: 14.0,
        date: DateTime(2026, 11, 16),
      );

      final json = original.toJson();
      expect(json['intake_volume'], equals(15.0));
      expect(json['delivered_volume'], equals(14.0));
      expect(json['variance'], closeTo(1.0, 0.001));
      expect(json['status'], equals('surplus'));
      expect(json['date'], equals('2026-11-16'));

      final parsed = DailyReconciliation.fromJson(json);
      expect(parsed.intakeVolume, equals(15.0));
      expect(parsed.deliveredVolume, equals(14.0));
      expect(parsed.variance, closeTo(1.0, 0.001));
      expect(parsed.status, equals('surplus'));
      expect(parsed.isBalanced, isFalse);
      expect(parsed.hasSurplus, isTrue);
    });
  });

  group('UPI Service Transaction Reference (tr)', () {
    test('buildUpiUri appends tr parameter when provided', () {
      final uri = UpiPaymentService.buildUpiUri(
        upiId: 'dairy@okhdfcbank',
        payeeName: 'Krishna Dairy',
        amount: 850.0,
        transactionNote: 'Milk Bill Nov 2026',
        transactionRef: 'bill-10293',
      );

      expect(uri.queryParameters['tr'], equals('bill-10293'));
      expect(uri.queryParameters['pa'], equals('dairy@okhdfcbank'));
      expect(uri.queryParameters['am'], equals('850.00'));
      expect(uri.toString(), contains('tr=bill-10293'));
    });

    test(
        'buildUpiUri omits tr parameter when transactionRef is null or empty',
        () {
      final uriWithoutRef = UpiPaymentService.buildUpiUri(
        upiId: 'dairy@okhdfcbank',
        payeeName: 'Krishna Dairy',
        amount: 500.0,
        transactionNote: 'Bill Payment',
      );

      expect(uriWithoutRef.queryParameters.containsKey('tr'), isFalse);

      final uriEmptyRef = UpiPaymentService.buildUpiUri(
        upiId: 'dairy@okhdfcbank',
        payeeName: 'Krishna Dairy',
        amount: 500.0,
        transactionNote: 'Bill Payment',
        transactionRef: '   ',
      );

      expect(uriEmptyRef.queryParameters.containsKey('tr'), isFalse);
    });
  });

  group('PauseRepository 04:00 AM Morning Cutoff Enforcement', () {
    test('isPastMorningCutoff boundary check', () {
      expect(PauseRepository.morningCutoffHour, equals(4));

      // 03:59 AM -> not past cutoff
      final beforeCutoff = DateTime(2026, 11, 16, 3, 59, 59);
      expect(PauseRepository.isPastMorningCutoff(beforeCutoff), isFalse);

      // 04:00 AM -> at cutoff (past)
      final atCutoff = DateTime(2026, 11, 16, 4, 0, 0);
      expect(PauseRepository.isPastMorningCutoff(atCutoff), isTrue);

      // 09:30 AM -> past cutoff
      final afternoon = DateTime(2026, 11, 16, 9, 30, 0);
      expect(PauseRepository.isPastMorningCutoff(afternoon), isTrue);
    });

    test(
        'createPauseRequest succeeds for same-day start date before 04:00 AM',
        () async {
      final store = InMemoryDairyDataStore()..seedDefaults();
      final repo = InMemoryPauseRepository(store);

      final today = DateTime(2026, 11, 16);
      final preCutoffTime = DateTime(2026, 11, 16, 3, 30);

      final pause = await repo.createPauseRequest(
        customerId: 'cust-101',
        startDate: today,
        endDate: today.add(const Duration(days: 2)),
        reason: 'Early morning emergency',
        currentTime: preCutoffTime,
      );

      expect(pause.id, isNotEmpty);
      expect(pause.status, equals('pending'));
    });

    test(
        'createPauseRequest throws ArgumentError for same-day start date after 04:00 AM',
        () async {
      final store = InMemoryDairyDataStore()..seedDefaults();
      final repo = InMemoryPauseRepository(store);

      final today = DateTime(2026, 11, 16);
      final postCutoffTime = DateTime(2026, 11, 16, 5, 0);

      expect(
        () => repo.createPauseRequest(
          customerId: 'cust-101',
          startDate: today,
          endDate: today.add(const Duration(days: 2)),
          reason: 'Late pause attempt',
          currentTime: postCutoffTime,
        ),
        throwsA(isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          contains('04:00'),
        )),
      );
    });

    test(
        'createPauseRequest succeeds for future start date even when submitted after 04:00 AM',
        () async {
      final store = InMemoryDairyDataStore()..seedDefaults();
      final repo = InMemoryPauseRepository(store);

      final today = DateTime(2026, 11, 16);
      final tomorrow = today.add(const Duration(days: 1));
      final postCutoffTime = DateTime(2026, 11, 16, 14, 0);

      final pause = await repo.createPauseRequest(
        customerId: 'cust-101',
        startDate: tomorrow,
        endDate: tomorrow.add(const Duration(days: 2)),
        reason: 'Future vacation',
        currentTime: postCutoffTime,
      );

      expect(pause.id, isNotEmpty);
      expect(pause.status, equals('pending'));
    });
  });
}
