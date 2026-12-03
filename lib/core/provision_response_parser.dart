import 'dart:convert';

class ProvisionedUserResult {
  final String? userId;
  final String? customerId;
  final String? sellerId;

  const ProvisionedUserResult({
    this.userId,
    this.customerId,
    this.sellerId,
  });
}

/// Parses the JSON payload returned by the `admin-provision-user` edge function.
/// Supports both flat (`user_id`, `customer_id`, `seller_id`) and nested maps,
/// as well as raw JSON string responses.
ProvisionedUserResult parseProvisionUserResponse(dynamic rawData) {
  if (rawData == null) return const ProvisionedUserResult();
  final dynamic decoded = rawData is String ? jsonDecode(rawData) : rawData;
  if (decoded is! Map) return const ProvisionedUserResult();

  final userMap = decoded['user'] is Map ? decoded['user'] as Map : null;
  final custMap = decoded['customer'] is Map ? decoded['customer'] as Map : null;
  final sellerMap = decoded['seller'] is Map ? decoded['seller'] as Map : null;

  final userId =
      (decoded['user_id'] as String?) ?? (userMap?['id'] as String?);
  final customerId =
      (decoded['customer_id'] as String?) ?? (custMap?['id'] as String?);
  final sellerId =
      (decoded['seller_id'] as String?) ?? (sellerMap?['id'] as String?);

  return ProvisionedUserResult(
    userId: userId,
    customerId: customerId,
    sellerId: sellerId,
  );
}
