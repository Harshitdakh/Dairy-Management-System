// test/unit/milk_reconciliation_test.dart
// Unit tests for Daily Milk Intake vs Delivered Volume Reconciliation Logic (PROJECT.md R1 / M1)

import 'package:flutter_test/flutter_test.dart';
import 'package:milk_hub/models/milk_delivery.dart';

import '../helpers/dairy_test_fixtures.dart';
import '../helpers/in_memory_dairy_data_store.dart';
import '../helpers/in_memory_milk_repository.dart';

void main() {
  late InMemoryDairyDataStore dataStore;
  late InMemoryMilkRepository milkRepo;

  setUp(() {
    dataStore = InMemoryDairyDataStore();
    dataStore.seedDefaults();
    milkRepo = InMemoryMilkRepository(dataStore);
  });

  group('Daily Milk Intake & Delivery Volume Calculation', () {
    test('Calculates total intake volume for today across multiple assignments', () async {
      final today = DateTime.now();

      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 20,
        quantityMl: 500,
        rate: 55,
        date: today,
      );

      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'buffalo',
        quantityLiters: 15,
        quantityMl: 250,
        rate: 70,
        date: today,
      );

      final totalIntake = await milkRepo.getTodayIntakeVolume(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      // 20.5 + 15.25 = 35.75 Liters
      expect(totalIntake, equals(35.75));
    });

    test('Calculates total delivered volume for delivered status deliveries only', () async {
      final today = DateTime.now();

      // Delivered entry
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-1',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 2,
          quantityMl: 500,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      // Another delivered entry
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-2',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-102',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 1,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      // Skipped entry — must NOT be counted in delivered volume
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-3',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-103',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 2,
          quantityMl: 0,
          status: 'skipped',
          shift: 'morning',
        ),
      );

      final delivered = await milkRepo.getTodayDeliveredVolume(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      // 2.5 + 1.0 = 3.5 Liters (skipped is excluded)
      expect(delivered, equals(3.5));
    });
  });

  group('Daily Reconciliation Balance States (Balanced, Surplus, Deficit)', () {
    test('State: BALANCED when intake exactly equals delivered volume', () async {
      final today = DateTime.now();

      // Intake: 10 Liters
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 10,
        quantityMl: 0,
        rate: 55,
        date: today,
      );

      // Deliveries: 4 + 6 = 10 Liters
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-1',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 4,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-2',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-102',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 6,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      final recon = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      expect(recon.intakeVolume, equals(10.0));
      expect(recon.deliveredVolume, equals(10.0));
      expect(recon.variance, equals(0.0));
      expect(recon.status, equals('balanced'));
      expect(recon.isBalanced, isTrue);
      expect(recon.hasSurplus, isFalse);
      expect(recon.hasShortage, isFalse);
    });

    test('State: SURPLUS when intake exceeds delivered volume (remaining inventory)', () async {
      final today = DateTime.now();

      // Intake: 50 Liters
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 50,
        quantityMl: 0,
        rate: 55,
        date: today,
      );

      // Deliveries: 42.5 Liters
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-1',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 42,
          quantityMl: 500,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      final recon = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      expect(recon.intakeVolume, equals(50.0));
      expect(recon.deliveredVolume, equals(42.5));
      expect(recon.variance, equals(7.5));
      expect(recon.status, equals('surplus'));
      expect(recon.isBalanced, isFalse);
      expect(recon.hasSurplus, isTrue);
      expect(recon.hasShortage, isFalse);
    });

    test('State: SHORTAGE / DEFICIT when deliveries exceed assigned intake volume', () async {
      final today = DateTime.now();

      // Intake: 25 Liters
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'buffalo',
        quantityLiters: 25,
        quantityMl: 0,
        rate: 70,
        date: today,
      );

      // Deliveries: 28.5 Liters
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-1',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'buffalo',
          quantityLiters: 28,
          quantityMl: 500,
          status: 'delivered',
          shift: 'evening',
        ),
      );

      final recon = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      expect(recon.intakeVolume, equals(25.0));
      expect(recon.deliveredVolume, equals(28.5));
      expect(recon.variance, equals(-3.5));
      expect(recon.status, equals('shortage'));
      expect(recon.isBalanced, isFalse);
      expect(recon.hasSurplus, isFalse);
      expect(recon.hasShortage, isTrue);
    });
  });

  group('Multi-Seller and Date Isolation', () {
    test('Seller 1 and Seller 2 intake & deliveries are strictly segregated', () async {
      final today = DateTime.now();

      // Seller 1 Intake: 30L
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 30,
        quantityMl: 0,
        rate: 55,
        date: today,
      );

      // Seller 2 Intake: 45L
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller2Id,
        milkType: 'buffalo',
        quantityLiters: 45,
        quantityMl: 0,
        rate: 70,
        date: today,
      );

      // Seller 1 Delivery: 30L
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-s1',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 30,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      // Seller 2 Delivery: 40L
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-s2',
          sellerId: DairyTestFixtures.seller2Id,
          customerId: 'cust-201',
          deliveryDate: today,
          milkType: 'buffalo',
          quantityLiters: 40,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      final recon1 = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );
      final recon2 = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller2Id,
        date: today,
      );

      // Seller 1: 30 in, 30 out -> Balanced
      expect(recon1.intakeVolume, equals(30.0));
      expect(recon1.deliveredVolume, equals(30.0));
      expect(recon1.status, equals('balanced'));

      // Seller 2: 45 in, 40 out -> Surplus (+5L)
      expect(recon2.intakeVolume, equals(45.0));
      expect(recon2.deliveredVolume, equals(40.0));
      expect(recon2.variance, equals(5.0));
      expect(recon2.status, equals('surplus'));
    });

    test('Date filtering excludes previous days from today reconciliation', () async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));

      // Yesterday's intake: 100L
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 100,
        quantityMl: 0,
        rate: 55,
        date: yesterday,
      );

      // Today's intake: 20L
      await milkRepo.createAssignment(
        sellerId: DairyTestFixtures.seller1Id,
        milkType: 'cow',
        quantityLiters: 20,
        quantityMl: 0,
        rate: 55,
        date: today,
      );

      // Today's delivery: 20L
      dataStore.deliveries.add(
        MilkDelivery(
          id: 'del-today',
          sellerId: DairyTestFixtures.seller1Id,
          customerId: 'cust-101',
          deliveryDate: today,
          milkType: 'cow',
          quantityLiters: 20,
          quantityMl: 0,
          status: 'delivered',
          shift: 'morning',
        ),
      );

      final reconToday = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: today,
      );

      // Today should only see 20L in, 20L out, NOT the 100L from yesterday
      expect(reconToday.intakeVolume, equals(20.0));
      expect(reconToday.deliveredVolume, equals(20.0));
      expect(reconToday.isBalanced, isTrue);
    });

    test('Boundary: Empty day with zero intake and zero deliveries reports balanced with 0 volume', () async {
      final tomorrow = DateTime.now().add(const Duration(days: 1));

      final recon = await milkRepo.getDailyReconciliation(
        sellerId: DairyTestFixtures.seller1Id,
        date: tomorrow,
      );

      expect(recon.intakeVolume, equals(0.0));
      expect(recon.deliveredVolume, equals(0.0));
      expect(recon.variance, equals(0.0));
      expect(recon.status, equals('balanced'));
      expect(recon.isBalanced, isTrue);
    });
  });
}
