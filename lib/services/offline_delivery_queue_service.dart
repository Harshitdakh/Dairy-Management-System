import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import '../models/queued_delivery.dart';
import '../providers/auth_provider.dart';
import '../providers/pause_provider.dart';
import 'pause_repository.dart';
import 'seller_repository.dart';

export '../models/queued_delivery.dart';

abstract class OfflineDeliveryQueueService {
  Future<void> enqueueDelivery({
    required String customerId,
    required String sellerId,
    required String milkType,
    required double quantityLiters,
    required int quantityMl,
    required DateTime deliveryDate,
    required String shift, // 'morning' | 'evening'
    required String status, // 'delivered' | 'skipped'
    String? notes,
    double? rate,
  });

  List<QueuedDelivery> getUnsyncedDeliveries();
  Future<int> syncQueueToSupabase();
  Stream<int> get pendingCountStream;
  int get pendingCount;
  String? get lastSyncError;
  Future<void> restoreFromPrefs();
  Future<void> clearQueue();
  void dispose();
}

class SupabaseOfflineDeliveryQueueService implements OfflineDeliveryQueueService {
  static const String prefKey = 'offline_delivery_queue_v1';
  final SupabaseClient _client;
  final PauseRepository? _pauseRepo;

  final List<QueuedDelivery> _queue = [];
  final StreamController<int> _pendingCountController =
      StreamController<int>.broadcast();
  String? _lastSyncError;

  SupabaseOfflineDeliveryQueueService({
    required SupabaseClient client,
    PauseRepository? pauseRepo,
  })  : _client = client,
        _pauseRepo = pauseRepo;

  @override
  Stream<int> get pendingCountStream => _pendingCountController.stream;

  @override
  int get pendingCount => _queue.length;

  @override
  String? get lastSyncError => _lastSyncError;

  @override
  List<QueuedDelivery> getUnsyncedDeliveries() {
    return List.unmodifiable(_queue);
  }

  @override
  Future<void> enqueueDelivery({
    required String customerId,
    required String sellerId,
    required String milkType,
    required double quantityLiters,
    required int quantityMl,
    required DateTime deliveryDate,
    required String shift,
    required String status,
    String? notes,
    double? rate,
  }) async {
    if (quantityLiters < 0 || quantityMl < 0) {
      throw ArgumentError('Volume cannot be negative');
    }
    if (status == 'delivered' && quantityLiters == 0 && quantityMl == 0) {
      throw ArgumentError('Quantity must be greater than 0 for delivered status');
    }

    // Vacation Guardrail check
    if (status == 'delivered' && _pauseRepo != null) {
      final isPaused = await _pauseRepo.isCustomerPausedOnDate(customerId, deliveryDate);
      if (isPaused) {
        throw StateError('Customer delivery is paused on this date due to approved vacation');
      }
    }

    final queued = QueuedDelivery(
      id: 'queued-${DateTime.now().microsecondsSinceEpoch}',
      customerId: customerId,
      sellerId: sellerId,
      milkType: milkType,
      quantityLiters: quantityLiters,
      quantityMl: quantityMl,
      deliveryDate: deliveryDate,
      shift: shift,
      status: status,
      notes: notes,
      timestamp: DateTime.now(),
      rate: rate,
    );

    // Debounce / deduplicate in local queue for same customer, date, and shift
    final existingIdx = _queue.indexWhere((item) =>
        item.customerId == customerId &&
        _isSameDay(item.deliveryDate, deliveryDate) &&
        item.shift == shift);

    if (existingIdx >= 0) {
      _queue[existingIdx] = queued;
    } else {
      _queue.add(queued);
    }

    await _persistToPrefs();
    if (!_pendingCountController.isClosed) {
      _pendingCountController.add(_queue.length);
    }
  }

  @override
  Future<int> syncQueueToSupabase() async {
    _lastSyncError = null;
    if (_queue.isEmpty) return 0;

    int syncedCount = 0;
    final snapshot = List<QueuedDelivery>.from(_queue);

    for (final item in snapshot) {
      try {
        var effectiveItem = item;
        final currentUserId = _client.auth.currentUser?.id;

        // Heal legacy/empty or user_id-instead-of-seller_id queue entries
        if (effectiveItem.sellerId.trim().isEmpty ||
            (currentUserId != null && effectiveItem.sellerId == currentUserId)) {
          String resolvedId = '';
          if (currentUserId != null && currentUserId.isNotEmpty) {
            final profileRow = await _client
                .from('profiles')
                .select('role')
                .eq('id', currentUserId)
                .maybeSingle();
            final role = profileRow?['role'] as String?;
            final sellerRepo = SellerRepository(_client);
            if (role == 'admin') {
              resolvedId = await sellerRepo.ensureOwnerSellerProfile(
                    userId: currentUserId,
                  ) ??
                  '';
            } else {
              resolvedId =
                  (await sellerRepo.getSellerByUserId(currentUserId))?.id ?? '';
            }
          }
          if (resolvedId.isEmpty) {
            _lastSyncError = 'Missing valid seller ID for delivery sync.';
            if (!_pendingCountController.isClosed) {
              _pendingCountController.add(_queue.length);
            }
            break;
          }
          effectiveItem = item.copyWith(sellerId: resolvedId);
          final idx = _queue.indexWhere((q) => q.id == item.id);
          if (idx >= 0) {
            _queue[idx] = effectiveItem;
          }
          await _persistToPrefs();
        }

        final dateStr =
            effectiveItem.deliveryDate.toIso8601String().split('T')[0];

        // 1. Check for remote deduplication
        final existingDelivery = await _client
            .from('milk_deliveries')
            .select('id, status')
            .eq('customer_id', effectiveItem.customerId)
            .eq('delivery_date', dateStr)
            .eq('shift', effectiveItem.shift)
            .maybeSingle();

        final existingStatus = existingDelivery?['status'] as String?;
        final alreadyDelivered = existingDelivery != null &&
            existingStatus == 'delivered' &&
            effectiveItem.status == 'delivered';
        final alreadySkipped = existingDelivery != null &&
            existingStatus == 'skipped' &&
            effectiveItem.status == 'skipped';

        if (!alreadyDelivered && !alreadySkipped) {
          if (existingDelivery != null &&
              existingStatus == 'skipped' &&
              effectiveItem.status == 'delivered') {
            try {
              await _client
                  .from('milk_deliveries')
                  .delete()
                  .eq('id', existingDelivery['id']);
            } catch (_) {}
          }

          if (effectiveItem.status == 'delivered') {
            // Determine rate
            double rate = effectiveItem.rate ?? 0.0;
            if (rate <= 0) {
              final custRes = await _client
                  .from('customers')
                  .select('rate_per_liter')
                  .eq('id', effectiveItem.customerId)
                  .maybeSingle();
              rate = (custRes?['rate_per_liter'] as num?)?.toDouble() ?? 60.0;
            }

            final totalLiters =
                effectiveItem.quantityLiters + (effectiveItem.quantityMl / 1000.0);
            final totalAmount = totalLiters * rate;

            // Inserting into milk_sales triggers apply_sale_to_inventory_and_bill()
            // which creates milk_deliveries record and updates customer_bills atomically
            await _client.from('milk_sales').insert({
              'seller_id': effectiveItem.sellerId,
              'customer_id': effectiveItem.customerId,
              'milk_type': effectiveItem.milkType,
              'quantity_liters': effectiveItem.quantityLiters,
              'quantity_ml': effectiveItem.quantityMl,
              'total_amount': totalAmount,
              'sale_date': dateStr,
              'shift': effectiveItem.shift,
              if (effectiveItem.notes != null) 'notes': effectiveItem.notes,
            });
          } else if (existingDelivery == null) {
            // Skipped delivery: insert directly into milk_deliveries
            await _client.from('milk_deliveries').insert({
              'seller_id': effectiveItem.sellerId,
              'customer_id': effectiveItem.customerId,
              'delivery_date': dateStr,
              'milk_type': effectiveItem.milkType,
              'quantity_liters': 0,
              'quantity_ml': 0,
              'rate': 0,
              'amount': 0,
              'status': 'skipped',
              'shift': effectiveItem.shift,
              if (effectiveItem.notes != null) 'notes': effectiveItem.notes,
            });
          }
        }

        // Successfully processed: remove from queue immediately for partial sync resilience
        _queue.remove(effectiveItem);
        syncedCount++;
        await _persistToPrefs();
        if (!_pendingCountController.isClosed) {
          _pendingCountController.add(_queue.length);
        }
      } catch (e) {
        _lastSyncError = e is PostgrestException
            ? '${e.message} (${e.code})'
            : e.toString();
        debugPrint('OfflineDeliveryQueueService sync failed: $_lastSyncError');
        if (!_pendingCountController.isClosed) {
          _pendingCountController.add(_queue.length);
        }
        // Halt batch on network/server error; keep remaining queue intact for future retry
        break;
      }
    }

    return syncedCount;
  }

  @override
  Future<void> restoreFromPrefs() async {
    final tempList = <QueuedDelivery>[];
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonStr = prefs.getString(prefKey);
      if (jsonStr != null && jsonStr.isNotEmpty) {
        final decoded = jsonDecode(jsonStr);
        if (decoded is List) {
          for (final item in decoded) {
            try {
              if (item is Map<String, dynamic>) {
                tempList.add(QueuedDelivery.fromJson(item));
              } else if (item is Map) {
                tempList.add(
                    QueuedDelivery.fromJson(Map<String, dynamic>.from(item)));
              }
            } catch (_) {
              // Gracefully skip corrupted individual entry
            }
          }
        }
      }
      _queue.clear();
      _queue.addAll(tempList);
    } catch (_) {
      // In-memory fallback if preferences fail
    }
    if (!_pendingCountController.isClosed) {
      _pendingCountController.add(_queue.length);
    }
    try {
      if (_client.auth.currentUser != null && _queue.isNotEmpty) {
        unawaited(syncQueueToSupabase());
      }
    } catch (_) {}
  }

  @override
  Future<void> clearQueue() async {
    _lastSyncError = null;
    _queue.clear();
    await _persistToPrefs();
    if (!_pendingCountController.isClosed) {
      _pendingCountController.add(0);
    }
  }

  Future<void> _persistToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = _queue.map((e) => e.toJson()).toList();
      await prefs.setString(prefKey, jsonEncode(jsonList));
    } catch (_) {}
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  void dispose() {
    _pendingCountController.close();
  }
}

// ── Riverpod Providers ──

final offlineDeliveryQueueServiceProvider =
    Provider<OfflineDeliveryQueueService>((ref) {
  final client = Supabase.instance.client;
  final pauseRepo = ref.watch(pauseRepositoryProvider);
  final service = SupabaseOfflineDeliveryQueueService(
    client: client,
    pauseRepo: pauseRepo,
  );
  service.restoreFromPrefs();
  ref.listen<AsyncValue<Profile?>>(profileProvider, (_, next) {
    final profile = next.valueOrNull;
    if (profile != null &&
        (profile.isAdmin || profile.isSeller) &&
        service.pendingCount > 0) {
      unawaited(service.syncQueueToSupabase());
    }
  });
  ref.onDispose(() => service.dispose());
  return service;
});

final pendingDeliveryCountProvider = StreamProvider<int>((ref) {
  final service = ref.watch(offlineDeliveryQueueServiceProvider);
  return service.pendingCountStream;
});
