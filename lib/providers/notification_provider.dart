import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/notification_model.dart';
import '../services/notification_repository.dart';
import 'auth_provider.dart';
import 'billing_provider.dart';
import 'customer_provider.dart';
import 'milk_provider.dart';
import 'pause_provider.dart';
import 'seller_provider.dart';

/// Repository provider
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  return NotificationRepository(Supabase.instance.client);
});

/// Persisted set of read notification IDs for the current user.
class ReadNotificationIdsNotifier extends StateNotifier<Set<String>> {
  final String _prefsKey;

  ReadNotificationIdsNotifier(this._prefsKey) : super(const <String>{}) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_prefsKey);
      if (mounted && list != null) {
        state = {...list, ...state};
      }
    } catch (_) {}
  }

  Future<void> markRead(String id) async {
    if (state.contains(id)) return;
    final updated = {...state, id};
    state = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, updated.toList());
    } catch (_) {}
  }

  Future<void> markAllRead(Iterable<String> ids) async {
    final updated = {...state, ...ids};
    if (updated.length == state.length) return;
    state = updated;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKey, updated.toList());
    } catch (_) {}
  }
}

final readNotificationIdsProvider =
    StateNotifierProvider<ReadNotificationIdsNotifier, Set<String>>((ref) {
  final userId = ref.watch(profileProvider).valueOrNull?.id;
  final key = (userId != null && userId.isNotEmpty)
      ? 'read_notification_ids_$userId'
      : 'read_notification_ids';
  return ReadNotificationIdsNotifier(key);
});

bool _isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

final _liveNotificationsProvider =
    FutureProvider<List<NotificationModel>>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return [];
  final role = ref.watch(userRoleProvider);
  if (role == null) return [];

  final now = DateTime.now();
  final currentMonth = DateTime(now.year, now.month);
  final yyyyMM = DateFormat('yyyyMM').format(currentMonth);
  final items = <NotificationModel>[];

  if (role == 'admin') {
    // 1. Pending vacation pause approvals
    try {
      final pauses = await ref.watch(allPendingPausesProvider.future);
      for (final p in pauses) {
        final range =
            '${DateFormat('dd MMM').format(p.startDate)} - ${DateFormat('dd MMM').format(p.endDate)}';
        items.add(NotificationModel(
          id: 'pause_${p.id}',
          title: 'Vacation Pause Request',
          message:
              '${p.customerName ?? 'Customer'} requested pause ($range)',
          targetRole: 'admin',
          type: 'pause',
          createdAt: p.createdAt ?? p.startDate,
          route: '/admin',
        ));
      }
    } catch (_) {}

    // 2. Pending customer monthly dues
    try {
      final bills = await ref
          .watch(monthlyBillsProvider(BillQuery(month: currentMonth)).future);
      final pendingBills = bills.where((b) => b.pendingAmount > 0).toList();
      if (pendingBills.isNotEmpty) {
        final totalDue = pendingBills.fold<double>(
          0.0,
          (sum, b) => sum + b.pendingAmount.toDouble(),
        );
        items.add(NotificationModel(
          id: 'admin_dues_${yyyyMM}_${pendingBills.length}',
          title: 'Pending Monthly Dues (${pendingBills.length})',
          message:
              '₹${totalDue.toStringAsFixed(0)} due across ${pendingBills.length} customer bills for ${DateFormat('MMMM yyyy').format(currentMonth)}',
          targetRole: 'admin',
          type: 'payment',
          createdAt: now,
          route: '/reports/collections',
        ));
      }
    } catch (_) {}

    // 3. Unassigned customers needing route
    try {
      final customers = await ref.watch(allCustomersProvider.future);
      final unassigned = customers
          .where((c) => c.routeId == null || c.routeId!.isEmpty)
          .toList();
      if (unassigned.isNotEmpty) {
        final previewNames = unassigned
            .map((c) => c.fullName ?? 'Customer')
            .take(3)
            .join(', ');
        final suffix = unassigned.length > 3 ? ' & more' : '';
        items.add(NotificationModel(
          id: 'unassigned_${unassigned.length}',
          title:
              '${unassigned.length} Unassigned Customer${unassigned.length == 1 ? '' : 's'}',
          message: 'Assign $previewNames$suffix to a delivery route',
          targetRole: 'admin',
          type: 'route',
          createdAt: now,
          route: '/admin/routes',
        ));
      }
    } catch (_) {}

    // 4. Recent extra milk requests / today's sales
    try {
      final sales = await ref.watch(allSalesProvider.future);
      final relevant = sales
          .where((s) =>
              _isSameDay(s.saleDate, now) ||
              (s.notes?.contains('Extra Milk Request') ?? false))
          .take(10);
      for (final s in relevant) {
        final isExtra = s.notes?.contains('Extra Milk Request') ?? false;
        items.add(NotificationModel(
          id: 'sale_${s.id}',
          title: isExtra ? 'Extra Milk Request' : "Today's Delivery Logged",
          message:
              '${s.customerName ?? 'Customer'} • ${s.totalLiters.toStringAsFixed(1)} L ${s.milkType} (₹${s.totalAmount})',
          targetRole: 'admin',
          type: 'sale',
          createdAt: s.createdAt ?? s.saleDate,
          route: '/reports',
        ));
      }
    } catch (_) {}
  } else if (role == 'seller') {
    String? sellerId;
    try {
      sellerId = (await ref.watch(currentSellerProvider.future))?.id;
    } catch (_) {}

    if (sellerId != null) {
      // 1. Pending pauses for seller
      try {
        final pauses =
            await ref.watch(pendingPausesForSellerProvider(sellerId).future);
        for (final p in pauses) {
          final range =
              '${DateFormat('dd MMM').format(p.startDate)} - ${DateFormat('dd MMM').format(p.endDate)}';
          items.add(NotificationModel(
            id: 'pause_${p.id}',
            title: 'Vacation Pause Request',
            message:
                '${p.customerName ?? 'Customer'} requested pause ($range)',
            targetRole: 'seller',
            type: 'pause',
            createdAt: p.createdAt ?? p.startDate,
            route: '/seller',
          ));
        }
      } catch (_) {}

      // 2. Pending dues for seller's customers
      try {
        final bills = await ref
            .watch(monthlyBillsProvider(BillQuery(month: currentMonth)).future);
        final pendingBills = bills.where((b) => b.pendingAmount > 0).toList();
        if (pendingBills.isNotEmpty) {
          final totalDue = pendingBills.fold<double>(
            0.0,
            (sum, b) => sum + b.pendingAmount.toDouble(),
          );
          items.add(NotificationModel(
            id: 'seller_dues_${yyyyMM}_${pendingBills.length}',
            title: 'Pending Customer Dues (${pendingBills.length})',
            message:
                '₹${totalDue.toStringAsFixed(0)} due across ${pendingBills.length} customers',
            targetRole: 'seller',
            type: 'payment',
            createdAt: now,
            route: '/reports/collections',
          ));
        }
      } catch (_) {}

      // 3. Today's deliveries / extra milk requests
      try {
        final sales = await ref.watch(salesBySellerProvider(sellerId).future);
        final relevant = sales
            .where((s) =>
                _isSameDay(s.saleDate, now) ||
                (s.notes?.contains('Extra Milk Request') ?? false))
            .take(10);
        for (final s in relevant) {
          final isExtra = s.notes?.contains('Extra Milk Request') ?? false;
          items.add(NotificationModel(
            id: 'sale_${s.id}',
            title: isExtra ? 'Extra Milk Request' : "Today's Delivery",
            message:
                '${s.customerName ?? 'Customer'} • ${s.totalLiters.toStringAsFixed(1)} L ${s.milkType} (₹${s.totalAmount})',
            targetRole: 'seller',
            type: 'sale',
            createdAt: s.createdAt ?? s.saleDate,
            route: '/seller/customers',
          ));
        }
      } catch (_) {}
    }
  } else if (role == 'customer') {
    String? customerId;
    try {
      customerId = (await ref.watch(currentCustomerProvider.future))?.id;
    } catch (_) {}

    if (customerId != null) {
      // 1. Own pause request statuses
      try {
        final pauses =
            await ref.watch(customerPausesProvider(customerId).future);
        for (final p in pauses.take(5)) {
          final range =
              '${DateFormat('dd MMM').format(p.startDate)} - ${DateFormat('dd MMM').format(p.endDate)}';
          final String title;
          final String type;
          if (p.isApproved) {
            title = 'Vacation Pause Approved';
            type = 'success';
          } else if (p.isRejected) {
            title = 'Vacation Pause Declined';
            type = 'warning';
          } else if (p.isCancelled) {
            title = 'Vacation Pause Cancelled';
            type = 'pause';
          } else {
            title = 'Vacation Pause Pending';
            type = 'pause';
          }
          items.add(NotificationModel(
            id: 'cust_pause_${p.id}_${p.status}',
            title: title,
            message:
                '$range${p.reason != null && p.reason!.isNotEmpty ? ' • ${p.reason}' : ''}',
            targetRole: 'customer',
            type: type,
            createdAt: p.reviewedAt ?? p.createdAt ?? p.startDate,
            route: '/customer',
          ));
        }
      } catch (_) {}

      // 2. Current month pending bill
      try {
        final bills = await ref
            .watch(monthlyBillsProvider(BillQuery(month: currentMonth)).future);
        for (final b in bills.where((b) => b.pendingAmount > 0)) {
          items.add(NotificationModel(
            id: 'cust_bill_${b.id}',
            title: 'Monthly Milk Bill Due',
            message:
                '₹${b.pendingAmount.toStringAsFixed(0)} due for ${DateFormat('MMMM yyyy').format(b.billMonth)} (${b.totalQuantityLiters.toStringAsFixed(1)} L)',
            targetRole: 'customer',
            type: 'payment',
            createdAt: b.updatedAt ?? b.billMonth,
            route: '/customer/analytics',
          ));
        }
      } catch (_) {}

      // 3. Extra requests / recent deliveries
      try {
        final sales =
            await ref.watch(salesByCustomerProvider(customerId).future);
        final relevant = sales
            .where((s) =>
                _isSameDay(s.saleDate, now) ||
                (s.notes?.contains('Extra Milk Request') ?? false))
            .take(10);
        for (final s in relevant) {
          final isExtra = s.notes?.contains('Extra Milk Request') ?? false;
          items.add(NotificationModel(
            id: 'sale_${s.id}',
            title: isExtra ? 'Extra Milk Request' : 'Milk Delivered',
            message:
                '${s.totalLiters.toStringAsFixed(1)} L ${s.milkType} • ₹${s.totalAmount}',
            targetRole: 'customer',
            type: 'sale',
            createdAt: s.createdAt ?? s.saleDate,
            route: '/customer/history',
          ));
        }
      } catch (_) {}
    }
  }

  // Merge recent DB notifications (on or after 2026-11-01T00:00:00Z),
  // filtering out stale March/April seed rows.
  final cutoff = DateTime.utc(2026, 11, 1);
  try {
    final repo = ref.read(notificationRepositoryProvider);
    final dbNotifs = role == 'admin'
        ? await repo.getAllNotifications()
        : await repo.getNotifications(role);
    for (final n in dbNotifs) {
      final createdAtUtc = n.createdAt?.toUtc();
      if (createdAtUtc != null && !createdAtUtc.isBefore(cutoff)) {
        items.add(n);
      }
    }
  } catch (_) {}

  // Deduplicate by ID and sort newest-first
  final deduped = <String, NotificationModel>{};
  for (final item in items) {
    deduped.putIfAbsent(item.id, () => item);
  }
  final result = deduped.values.toList()
    ..sort((a, b) => (b.createdAt ?? DateTime(2000))
        .compareTo(a.createdAt ?? DateTime(2000)));
  return result;
});

/// Notifications for current user's role with persisted read state applied.
final notificationsProvider =
    FutureProvider<List<NotificationModel>>((ref) async {
  final userId = ref.watch(profileProvider.select((p) => p.valueOrNull?.id));
  if (userId == null) return [];
  final list = await ref.watch(_liveNotificationsProvider.future);
  final readIds = ref.watch(readNotificationIdsProvider);
  return list
      .map((n) => n.copyWith(isRead: n.isRead || readIds.contains(n.id)))
      .toList();
});

/// Count of unread notifications for current user's role
final unreadNotificationsCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationsProvider).valueOrNull ?? [];
  final readIds = ref.watch(readNotificationIdsProvider);
  return notifs.where((n) => !n.isRead && !readIds.contains(n.id)).length;
});
