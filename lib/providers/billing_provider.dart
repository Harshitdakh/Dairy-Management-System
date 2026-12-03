import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/collection_entry.dart';
import '../models/customer_bill.dart';
import '../models/milk_delivery.dart';
import '../models/seller.dart';
import '../services/billing_repository.dart';
import '../services/upi_payment_service.dart';
import 'auth_provider.dart';
import 'customer_provider.dart';
import 'seller_provider.dart';

typedef OwnerUpiConfig = ({String vpa, String? qrImageUrl});

const String _defaultOwnerUpiVpa = 'milkhub@upi';

/// Shared dairy owner UPI configuration persisted in SharedPreferences.
final ownerUpiConfigProvider = FutureProvider<OwnerUpiConfig>((ref) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final rawVpa = prefs.getString('owner_upi_vpa')?.trim();
    final vpa = (rawVpa != null &&
            rawVpa.isNotEmpty &&
            UpiPaymentService.isValidUpiId(rawVpa))
        ? rawVpa
        : _defaultOwnerUpiVpa;
    final rawQr = prefs.getString('owner_qr_image_url')?.trim();
    final qrImageUrl = (rawQr != null && rawQr.isNotEmpty) ? rawQr : null;
    return (vpa: vpa, qrImageUrl: qrImageUrl);
  } catch (_) {
    return (vpa: _defaultOwnerUpiVpa, qrImageUrl: null);
  }
});

/// Resolves an effective seller ID for billing/collection writes across
/// solo-owner customers, rider-assigned customers, and monthly bills.
Future<String?> resolveEffectiveSellerId({
  required Future<String?> Function() getOwnerSellerId,
  required Future<List<Seller>> Function() getAllSellers,
  String? billSellerId,
  String? customerSellerId,
}) async {
  if (billSellerId != null && billSellerId.trim().isNotEmpty) {
    return billSellerId.trim();
  }
  if (customerSellerId != null && customerSellerId.trim().isNotEmpty) {
    return customerSellerId.trim();
  }
  try {
    final ownerId = await getOwnerSellerId();
    if (ownerId != null && ownerId.trim().isNotEmpty) {
      return ownerId.trim();
    }
  } catch (_) {}
  try {
    final sellers = await getAllSellers();
    if (sellers.isNotEmpty && sellers.first.id.trim().isNotEmpty) {
      return sellers.first.id.trim();
    }
  } catch (_) {}
  return null;
}

/// Computes monthly billed, paid, and pending totals for a single customer,
/// falling back to delivered sales minus customer collections when no persisted
/// monthly bill row exists yet.
({double totalBilled, double totalPaid, double pendingAmount})
    computeMonthlyKhataTotals({
  required CustomerBill? realBill,
  required double calculatedBilled,
  required List<CollectionEntry> collections,
  required String customerId,
}) {
  if (realBill != null) {
    return (
      totalBilled: realBill.totalAmount.toDouble(),
      totalPaid: realBill.paidAmount.toDouble(),
      pendingAmount: realBill.pendingAmount.toDouble(),
    );
  }
  final customerCollectionsSum = collections
      .where((c) => c.customerId == customerId)
      .fold<double>(0.0, (sum, c) => sum + c.amountPaid.toDouble());
  return (
    totalBilled: calculatedBilled,
    totalPaid: customerCollectionsSum,
    pendingAmount: calculatedBilled - customerCollectionsSum,
  );
}

class BillQuery {
  final DateTime month;
  final String status;

  const BillQuery({required this.month, this.status = 'all'});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillQuery &&
          month.year == other.month.year &&
          month.month == other.month.month &&
          status == other.status;

  @override
  int get hashCode => Object.hash(month.year, month.month, status);
}

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  return BillingRepository(Supabase.instance.client);
});

final monthlyBillsProvider =
    FutureProvider.family<List<CustomerBill>, BillQuery>((ref, query) async {
  final repo = ref.read(billingRepositoryProvider);
  final profile = ref.watch(profileProvider).valueOrNull;

  if (profile == null) return [];

  if (profile.isAdmin) {
    return repo.getBills(month: query.month, status: query.status);
  }

  if (profile.isSeller) {
    final seller = ref.watch(currentSellerProvider).valueOrNull;
    if (seller == null) return [];
    return repo.getBills(
      sellerId: seller.id,
      month: query.month,
      status: query.status,
    );
  }

  final customer = ref.watch(currentCustomerProvider).valueOrNull;
  if (customer == null) return [];
  return repo.getBills(
    customerId: customer.id,
    month: query.month,
    status: query.status,
  );
});

final collectionSummaryProvider =
    FutureProvider.family<Map<String, double>, DateTime>((ref, month) async {
  final repo = ref.read(billingRepositoryProvider);
  final profile = ref.watch(profileProvider).valueOrNull;

  if (profile == null) {
    return {'total': 0, 'paid': 0, 'pending': 0};
  }

  if (profile.isAdmin) {
    return repo.getCollectionSummary(month: month);
  }

  if (profile.isSeller) {
    final seller = ref.watch(currentSellerProvider).valueOrNull;
    if (seller == null) return {'total': 0, 'paid': 0, 'pending': 0};
    return repo.getCollectionSummary(sellerId: seller.id, month: month);
  }

  final customer = ref.watch(currentCustomerProvider).valueOrNull;
  if (customer == null) return {'total': 0, 'paid': 0, 'pending': 0};
  return repo.getCollectionSummary(customerId: customer.id, month: month);
});

final collectionsProvider =
    FutureProvider.family<List<CollectionEntry>, DateTime>((ref, month) async {
  final repo = ref.read(billingRepositoryProvider);
  final profile = ref.watch(profileProvider).valueOrNull;

  if (profile == null) return [];

  if (profile.isAdmin) {
    return repo.getCollections(month: month);
  }

  if (profile.isSeller) {
    final seller = ref.watch(currentSellerProvider).valueOrNull;
    if (seller == null) return [];
    return repo.getCollections(sellerId: seller.id, month: month);
  }

  final customer = ref.watch(currentCustomerProvider).valueOrNull;
  if (customer == null) return [];
  return repo.getCollections(customerId: customer.id, month: month);
});

// Bills for a specific seller's customers
final sellerBillsProvider = FutureProvider.family.autoDispose<List<CustomerBill>, String>((ref, sellerId) async {
  final repo = ref.read(billingRepositoryProvider);
  return repo.getBills(sellerId: sellerId);
});

// Collections for a specific seller
final sellerCollectionsProvider = FutureProvider.family.autoDispose<List<CollectionEntry>, String>((ref, sellerId) async {
  final repo = ref.read(billingRepositoryProvider);
  return repo.getCollections(sellerId: sellerId);
});

// Bills for a specific customer
final customerBillsProvider = FutureProvider.family.autoDispose<List<CustomerBill>, String>((ref, customerId) async {
  final repo = ref.read(billingRepositoryProvider);
  return repo.getBills(customerId: customerId);
});

// Collections for a specific customer
final customerCollectionsProvider = FutureProvider.family.autoDispose<List<CollectionEntry>, String>((ref, customerId) async {
  final repo = ref.read(billingRepositoryProvider);
  return repo.getCollections(customerId: customerId);
});

// Deliveries reactive provider
final customerDeliveriesProvider = FutureProvider<List<MilkDelivery>>((ref) async {
  final repo = ref.read(billingRepositoryProvider);
  final profile = ref.watch(profileProvider).valueOrNull;

  if (profile == null) return [];

  if (profile.isAdmin) {
    return repo.getDeliveries();
  }

  if (profile.isSeller) {
    final seller = ref.watch(currentSellerProvider).valueOrNull;
    if (seller == null) return [];
    return repo.getDeliveries(sellerId: seller.id);
  }

  final customer = ref.watch(currentCustomerProvider).valueOrNull;
  if (customer == null) return [];
  return repo.getDeliveries(customerId: customer.id);
});
