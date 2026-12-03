import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/seller.dart';
import '../services/seller_repository.dart';
import 'auth_provider.dart';

/// Repository provider
final sellerRepositoryProvider = Provider<SellerRepository>((ref) {
  return SellerRepository(Supabase.instance.client);
});

/// All sellers (admin view)
final allSellersProvider = FutureProvider<List<Seller>>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return [];
  final repo = ref.read(sellerRepositoryProvider);
  return await repo.getAllSellers();
});

/// Hired delivery partners (excludes the logged-in admin/owner's own seller row)
final hiredSellersProvider = Provider<AsyncValue<List<Seller>>>((ref) {
  final sellersAsync = ref.watch(allSellersProvider);
  final adminId = ref.watch(profileProvider).valueOrNull?.id;
  return sellersAsync.whenData((sellers) {
    if (adminId == null) return sellers;
    return sellers.where((s) => s.userId != adminId).toList();
  });
});

/// Resolves the seller_id for the current admin/owner (creating an Owner Direct row if needed)
/// or current seller. Returns null for unauthenticated or customer users.
final ownerSellerIdProvider = FutureProvider<String?>((ref) async {
  final profile = await ref.watch(profileProvider.future);
  if (profile == null) return null;
  if (profile.isSeller) {
    return (await ref.watch(currentSellerProvider.future))?.id;
  }
  if (!profile.isAdmin) return null;
  return await ref
      .read(sellerRepositoryProvider)
      .ensureOwnerSellerProfile(userId: profile.id);
});

final sellerByIdProvider = FutureProvider.family<Seller?, String>((ref, sellerId) async {
  final repo = ref.read(sellerRepositoryProvider);
  return await repo.getSellerById(sellerId);
});

/// Current seller (for logged-in seller user)
final currentSellerProvider = FutureProvider<Seller?>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return null;
  final repo = ref.read(sellerRepositoryProvider);
  return await repo.getSellerByUserId(userId);
});

/// Seller count
final sellerCountProvider = FutureProvider<int>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return 0;
  final repo = ref.read(sellerRepositoryProvider);
  return await repo.getSellerCount();
});
