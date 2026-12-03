import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_provider.dart';
import 'billing_provider.dart';
import 'customer_provider.dart';
import 'milk_provider.dart';
import 'notification_provider.dart';
import 'pause_provider.dart';
import 'route_provider.dart';
import 'seller_provider.dart';

/// Resets route/shift selections and invalidates all session-scoped caches
/// on login, logout, or persona switching.
void invalidateSessionCaches(WidgetRef ref) {
  ref.invalidate(selectedSellerRouteIdProvider);
  ref.invalidate(selectedDeliveryShiftProvider);

  ref.invalidate(profileProvider);

  ref.invalidate(allSellersProvider);
  ref.invalidate(hiredSellersProvider);
  ref.invalidate(ownerSellerIdProvider);
  ref.invalidate(sellerByIdProvider);
  ref.invalidate(currentSellerProvider);
  ref.invalidate(sellerCountProvider);

  ref.invalidate(allCustomersProvider);
  ref.invalidate(customerByIdProvider);
  ref.invalidate(customersBySellerProvider);
  ref.invalidate(customersByRouteProvider);
  ref.invalidate(currentCustomerProvider);
  ref.invalidate(customerCountProvider);

  ref.invalidate(allRoutesProvider);
  ref.invalidate(routesBySellerProvider);
  ref.invalidate(routeByIdProvider);

  ref.invalidate(allPendingPausesProvider);
  ref.invalidate(pendingPausesForSellerProvider);
  ref.invalidate(customerPausesProvider);

  ref.invalidate(todayVolumeProvider);
  ref.invalidate(todayRevenueProvider);
  ref.invalidate(todayIntakeProvider);
  ref.invalidate(todayDeliveredProvider);
  ref.invalidate(dailyReconciliationProvider);
  ref.invalidate(sellerIntakeProvider);
  ref.invalidate(sellerDeliveredProvider);
  ref.invalidate(sellerDailyReconciliationProvider);
  ref.invalidate(allSalesProvider);
  ref.invalidate(salesBySellerProvider);
  ref.invalidate(salesByCustomerProvider);
  ref.invalidate(assignmentsBySellerProvider);
  ref.invalidate(todayAssignmentsProvider);
  ref.invalidate(sellerTodaySoldProvider);

  ref.invalidate(monthlyBillsProvider);
  ref.invalidate(collectionSummaryProvider);
  ref.invalidate(collectionsProvider);
  ref.invalidate(sellerBillsProvider);
  ref.invalidate(sellerCollectionsProvider);
  ref.invalidate(customerBillsProvider);
  ref.invalidate(customerCollectionsProvider);
  ref.invalidate(customerDeliveriesProvider);

  ref.invalidate(readNotificationIdsProvider);
  ref.invalidate(notificationsProvider);
  ref.invalidate(unreadNotificationsCountProvider);
}
