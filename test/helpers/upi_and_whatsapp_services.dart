export 'package:milk_hub/services/upi_payment_service.dart';
export 'package:milk_hub/services/whatsapp_share_service.dart';

import 'package:milk_hub/services/upi_payment_service.dart';

/// Extended NPCI UPI URI builder with transaction reference ('tr') support
/// conforming to NPCI UPI specification and PROJECT.md contract.
Uri buildUpiUriWithTr({
  required String upiId,
  required String payeeName,
  required double amount,
  required String transactionNote,
  String? transactionRef,
}) {
  if (upiId.trim().isEmpty) {
    throw ArgumentError('UPI ID cannot be empty');
  }
  if (!UpiPaymentService.isValidUpiId(upiId)) {
    throw ArgumentError('Invalid UPI ID format: $upiId');
  }
  if (!amount.isFinite) {
    throw ArgumentError('Amount must be a finite number');
  }
  if (amount < 0 || amount.isNegative) {
    throw ArgumentError('Amount cannot be negative');
  }

  final queryParams = <String, String>{
    'pa': upiId.trim(),
    'pn': payeeName,
    'am': UpiPaymentService.formatAmount(amount),
    'cu': 'INR',
    'tn': transactionNote,
  };

  if (transactionRef != null && transactionRef.trim().isNotEmpty) {
    queryParams['tr'] = transactionRef.trim();
  }

  return Uri(
    scheme: 'upi',
    host: 'pay',
    queryParameters: queryParams,
  );
}
