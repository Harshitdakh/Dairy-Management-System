import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:milk_hub/core/provision_response_parser.dart';
import 'package:milk_hub/models/customer.dart';
import 'package:milk_hub/models/milk_delivery.dart';
import 'package:milk_hub/models/milk_sale.dart';
import 'package:milk_hub/models/profile.dart';
import 'package:milk_hub/models/seller.dart';
import 'package:milk_hub/providers/auth_provider.dart';
import 'package:milk_hub/providers/seller_provider.dart';

import '../helpers/in_memory_billing_repository.dart';
import '../helpers/in_memory_dairy_data_store.dart';
import '../helpers/in_memory_offline_queue_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase A Data Pipeline Tests', () {
    test('1. InMemoryOfflineDeliveryQueueService surfaces and clears lastSyncError', () async {
      final dataStore = InMemoryDairyDataStore()..seedDefaults();
      final billingRepo = InMemoryBillingRepository(dataStore);
      final queueService = InMemoryOfflineDeliveryQueueService(dataStore, billingRepo);

      expect(queueService.lastSyncError, isNull);

      await queueService.enqueueDelivery(
        customerId: 'cust-1',
        sellerId: '', // invalid empty sellerId triggers sync error
        milkType: 'cow',
        quantityLiters: 1,
        quantityMl: 0,
        deliveryDate: DateTime(2026, 11, 27),
        shift: 'morning',
        status: 'delivered',
      );

      final syncedFail = await queueService.syncQueueToSupabase();
      expect(syncedFail, 0);
      expect(queueService.lastSyncError, isNotNull);
      expect(queueService.lastSyncError, contains('Missing valid seller ID'));
      expect(queueService.pendingCount, 1);

      await queueService.clearQueue();
      expect(queueService.lastSyncError, isNull);
      expect(queueService.pendingCount, 0);

      // Valid sync succeeds and keeps lastSyncError null
      await queueService.enqueueDelivery(
        customerId: 'cust-1',
        sellerId: 'seller-1',
        milkType: 'cow',
        quantityLiters: 0,
        quantityMl: 500,
        deliveryDate: DateTime(2026, 11, 27),
        shift: 'morning',
        status: 'delivered',
      );
      final syncedOk = await queueService.syncQueueToSupabase();
      expect(syncedOk, 1);
      expect(queueService.lastSyncError, isNull);
      expect(queueService.pendingCount, 0);

      queueService.dispose();
    });

    test('2. totalLiters aggregation precision (0 L + 500 ml = 0.5 L) in MilkSale, MilkDelivery, Customer', () {
      final sale = MilkSale(
        id: 'sale-1',
        sellerId: 'seller-1',
        customerId: 'cust-1',
        milkType: 'cow',
        quantityLiters: 0,
        quantityMl: 500,
        totalAmount: 34,
        saleDate: DateTime(2026, 11, 27),
      );
      expect(sale.totalLiters, closeTo(0.5, 1e-6));

      final delivery = MilkDelivery(
        id: 'del-1',
        sellerId: 'seller-1',
        customerId: 'cust-1',
        deliveryDate: DateTime(2026, 11, 27),
        milkType: 'buffalo',
        quantityLiters: 0,
        quantityMl: 500,
        rate: 76,
        amount: 38,
      );
      expect(delivery.totalLiters, closeTo(0.5, 1e-6));

      final customer = Customer.fromJson({
        'id': 'cust-1',
        'user_id': 'u-1',
        'daily_quantity_liters': 0,
        'daily_quantity_ml': 500,
        'sellers': {
          'profiles': {
            'full_name': 'Suresh Rider',
            'phone': '9812345678',
          },
        },
      });
      expect(customer.totalDailyLiters, closeTo(0.5, 1e-6));
      expect(customer.sellerName, 'Suresh Rider');
      expect(customer.sellerPhone, '9812345678');

      final aggregated = [sale].fold(0.0, (sum, s) => sum + s.totalLiters) +
          [delivery].fold(0.0, (sum, d) => sum + d.totalLiters);
      expect(aggregated, closeTo(1.0, 1e-6));
    });

    test('3. admin-provision-user flat JSON parsing helper', () {
      final flatResult = parseProvisionUserResponse({
        'user_id': 'user-123',
        'customer_id': 'cust-456',
        'seller_id': 'seller-789',
      });
      expect(flatResult.userId, 'user-123');
      expect(flatResult.customerId, 'cust-456');
      expect(flatResult.sellerId, 'seller-789');

      final jsonStringResult = parseProvisionUserResponse(jsonEncode({
        'user_id': 'user-abc',
        'seller_id': 'seller-xyz',
      }));
      expect(jsonStringResult.userId, 'user-abc');
      expect(jsonStringResult.sellerId, 'seller-xyz');
      expect(jsonStringResult.customerId, isNull);

      final nestedResult = parseProvisionUserResponse({
        'user': {'id': 'u-nested'},
        'customer': {'id': 'c-nested'},
      });
      expect(nestedResult.userId, 'u-nested');
      expect(nestedResult.customerId, 'c-nested');
    });

    test('4. hiredSellersProvider filters out Owner seller row', () async {
      final ownerProfile = Profile(
        id: 'admin-uid-1',
        fullName: 'Owner Admin',
        role: 'admin',
      );
      final sellersList = [
        Seller(
          id: 'seller-owner',
          userId: 'admin-uid-1',
          routeName: 'Owner Direct',
        ),
        Seller(
          id: 'seller-hired-1',
          userId: 'rider-uid-2',
          routeName: 'North Sector',
          fullName: 'Vikram Singh',
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          profileProvider.overrideWith((ref) async => ownerProfile),
          allSellersProvider.overrideWith((ref) async => sellersList),
        ],
      );
      addTearDown(container.dispose);

      // Wait for async dependencies to resolve
      await container.read(profileProvider.future);
      await container.read(allSellersProvider.future);

      final hiredAsync = container.read(hiredSellersProvider);
      final hired = hiredAsync.valueOrNull ?? [];

      expect(hired.length, 1);
      expect(hired.first.id, 'seller-hired-1');
      expect(hired.any((s) => s.userId == 'admin-uid-1'), isFalse);
    });
  });
}
