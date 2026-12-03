import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_reconciliation.dart';
import '../models/milk_assignment.dart';
import '../models/milk_sale.dart';
import '../services/milk_repository.dart';
import 'auth_provider.dart';

/// Repository provider
final milkRepositoryProvider = Provider<MilkRepository>((ref) {
  return MilkRepository(Supabase.instance.client);
});

/// Today's total volume (admin)
final todayVolumeProvider = FutureProvider<double>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return 0.0;
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayTotalVolume();
});

/// Today's total revenue (admin)
final todayRevenueProvider = FutureProvider<double>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return 0.0;
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayRevenue();
});

/// Today's total intake volume (admin)
final todayIntakeProvider = FutureProvider<double>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return 0.0;
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayIntakeVolume();
});

/// Alias for todayIntakeProvider
final todayIntakeVolumeProvider = todayIntakeProvider;

/// Today's total delivered volume (admin)
final todayDeliveredProvider = FutureProvider<double>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return 0.0;
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayDeliveredVolume();
});

/// Alias for todayDeliveredProvider
final todayDeliveredVolumeProvider = todayDeliveredProvider;

/// Today's daily reconciliation (admin)
final dailyReconciliationProvider =
    FutureProvider<DailyReconciliation>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) {
    return DailyReconciliation.calculate(intakeVolume: 0, deliveredVolume: 0);
  }
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getDailyReconciliation();
});

/// Intake volume by seller
final sellerIntakeProvider =
    FutureProvider.family<double, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayIntakeVolume(sellerId: sellerId);
});

/// Delivered volume by seller
final sellerDeliveredProvider =
    FutureProvider.family<double, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getTodayDeliveredVolume(sellerId: sellerId);
});

/// Daily reconciliation by seller
final sellerDailyReconciliationProvider =
    FutureProvider.family<DailyReconciliation, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getDailyReconciliation(sellerId: sellerId);
});

/// All sales (admin)
final allSalesProvider = FutureProvider<List<MilkSale>>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return [];
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getAllSales();
});

/// Sales by seller
final salesBySellerProvider =
    FutureProvider.family<List<MilkSale>, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getSalesBySeller(sellerId);
});

/// Sales by customer
final salesByCustomerProvider =
    FutureProvider.family<List<MilkSale>, String>((ref, customerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getSalesByCustomer(customerId);
});

/// Assignments by seller
final assignmentsBySellerProvider =
    FutureProvider.family<List<MilkAssignment>, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getAssignmentsBySeller(sellerId);
});

/// Today's milk assignments (admin)
final todayAssignmentsProvider =
    FutureProvider<List<MilkAssignment>>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return [];
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getAllAssignments(date: DateTime.now());
});

/// Seller today sold volume
final sellerTodaySoldProvider =
    FutureProvider.family<double, String>((ref, sellerId) async {
  final repo = ref.read(milkRepositoryProvider);
  return await repo.getSellerTodaySold(sellerId);
});
