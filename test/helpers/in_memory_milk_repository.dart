import 'package:milk_hub/models/daily_reconciliation.dart';
import 'package:milk_hub/models/milk_assignment.dart';
import 'package:milk_hub/models/milk_sale.dart';
import 'package:milk_hub/services/milk_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'in_memory_dairy_data_store.dart';

final _dummyClient = SupabaseClient(
  'https://placeholder.supabase.co',
  'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.dummy',
);

/// Zero-network in-memory test double for MilkRepository.
class InMemoryMilkRepository extends MilkRepository {
  final InMemoryDairyDataStore dataStore;

  InMemoryMilkRepository(this.dataStore, [SupabaseClient? client])
      : super(client ?? _dummyClient);

  // ── Assignments ──

  @override
  Future<List<MilkAssignment>> getAllAssignments({DateTime? date}) async {
    final targetDate = date != null
        ? DateTime(date.year, date.month, date.day)
        : null;

    return dataStore.assignments.where((a) {
      if (targetDate == null) return true;
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      return aDate.isAtSameMomentAs(targetDate);
    }).toList();
  }

  @override
  Future<List<MilkAssignment>> getAssignmentsBySeller(
    String sellerId, {
    DateTime? date,
  }) async {
    final targetDate = date != null
        ? DateTime(date.year, date.month, date.day)
        : null;

    return dataStore.assignments.where((a) {
      if (a.sellerId != sellerId) return false;
      if (targetDate == null) return true;
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      return aDate.isAtSameMomentAs(targetDate);
    }).toList();
  }

  @override
  Future<MilkAssignment> createAssignment({
    required String sellerId,
    required String milkType,
    required num quantityLiters,
    required num quantityMl,
    required num rate,
    required DateTime date,
  }) async {
    final newId = 'assign-${DateTime.now().microsecondsSinceEpoch}';
    final assignment = MilkAssignment(
      id: newId,
      sellerId: sellerId,
      milkType: milkType,
      quantityLiters: quantityLiters,
      quantityMl: quantityMl,
      rate: rate,
      date: date,
      createdAt: DateTime.now(),
    );

    dataStore.assignments.add(assignment);
    return assignment;
  }

  // ── Sales ──

  @override
  Future<List<MilkSale>> getAllSales({DateTime? date}) async {
    final targetDate = date != null
        ? DateTime(date.year, date.month, date.day)
        : null;

    return dataStore.sales.where((s) {
      if (targetDate == null) return true;
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      return sDate.isAtSameMomentAs(targetDate);
    }).toList();
  }

  @override
  Future<List<MilkSale>> getSalesBySeller(
    String sellerId, {
    DateTime? date,
  }) async {
    final targetDate = date != null
        ? DateTime(date.year, date.month, date.day)
        : null;

    return dataStore.sales.where((s) {
      if (s.sellerId != sellerId) return false;
      if (targetDate == null) return true;
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      return sDate.isAtSameMomentAs(targetDate);
    }).toList();
  }

  @override
  Future<List<MilkSale>> getSalesByCustomer(
    String customerId, {
    DateTime? date,
  }) async {
    final targetDate = date != null
        ? DateTime(date.year, date.month, date.day)
        : null;

    return dataStore.sales.where((s) {
      if (s.customerId != customerId) return false;
      if (targetDate == null) return true;
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      return sDate.isAtSameMomentAs(targetDate);
    }).toList();
  }

  @override
  Future<MilkSale> recordSale({
    required String sellerId,
    required String customerId,
    required String milkType,
    required num quantityLiters,
    required num quantityMl,
    required num totalAmount,
    required DateTime saleDate,
    String shift = 'morning',
    String? notes,
  }) async {
    final newId = 'sale-${DateTime.now().microsecondsSinceEpoch}';
    final cust = dataStore.customers[customerId];
    final sale = MilkSale(
      id: newId,
      sellerId: sellerId,
      customerId: customerId,
      milkType: milkType,
      quantityLiters: quantityLiters,
      quantityMl: quantityMl,
      totalAmount: totalAmount,
      saleDate: saleDate,
      shift: shift,
      notes: notes,
      customerName: cust?.fullName,
      createdAt: DateTime.now(),
    );

    dataStore.sales.add(sale);
    return sale;
  }

  @override
  Future<double> getTodayTotalVolume() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    double total = 0;
    for (final s in dataStore.sales) {
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      if (sDate.isAtSameMomentAs(today)) {
        total += s.totalLiters;
      }
    }
    return total;
  }

  @override
  Future<double> getTodayRevenue() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    double total = 0;
    for (final s in dataStore.sales) {
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      if (sDate.isAtSameMomentAs(today)) {
        total += s.totalAmount.toDouble();
      }
    }
    return total;
  }

  @override
  Future<double> getSellerTodaySold(String sellerId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    double total = 0;
    for (final s in dataStore.sales) {
      if (s.sellerId != sellerId) continue;
      final sDate = DateTime(s.saleDate.year, s.saleDate.month, s.saleDate.day);
      if (sDate.isAtSameMomentAs(today)) {
        total += s.totalLiters;
      }
    }
    return total;
  }

  // ── Intake vs Delivery Reconciliation ──

  @override
  Future<double> getTodayIntakeVolume({String? sellerId, DateTime? date}) async {
    final ref = date ?? DateTime.now();
    final targetDate = DateTime(ref.year, ref.month, ref.day);

    double total = 0;
    for (final a in dataStore.assignments) {
      if (sellerId != null && a.sellerId != sellerId) continue;
      final aDate = DateTime(a.date.year, a.date.month, a.date.day);
      if (aDate.isAtSameMomentAs(targetDate)) {
        total += a.totalLiters;
      }
    }
    return total;
  }

  @override
  Future<double> getTodayDeliveredVolume({String? sellerId, DateTime? date}) async {
    final ref = date ?? DateTime.now();
    final targetDate = DateTime(ref.year, ref.month, ref.day);

    double total = 0;
    for (final d in dataStore.deliveries) {
      if (sellerId != null && d.sellerId != sellerId) continue;
      if (!d.isDelivered) continue;
      final dDate = DateTime(d.deliveryDate.year, d.deliveryDate.month, d.deliveryDate.day);
      if (dDate.isAtSameMomentAs(targetDate)) {
        total += d.totalLiters;
      }
    }
    return total;
  }

  @override
  Future<DailyReconciliation> getDailyReconciliation({
    String? sellerId,
    DateTime? date,
  }) async {
    final targetDate = date ?? DateTime.now();
    final intake = await getTodayIntakeVolume(sellerId: sellerId, date: targetDate);
    final delivered = await getTodayDeliveredVolume(sellerId: sellerId, date: targetDate);

    return DailyReconciliation.calculate(
      intakeVolume: intake,
      deliveredVolume: delivered,
      date: targetDate,
    );
  }
}
