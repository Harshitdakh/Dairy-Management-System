import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/customer_bill.dart';
import '../../services/upi_payment_service.dart';
import '../../widgets/qr_image_display.dart';

/// Bottom Sheet modal for settled monthly bills with dynamic NPCI UPI QR,
/// multi-app quick launch (GPay, PhonePe, Paytm, BHIM), external UTR note,
/// and optional admin/seller confirmation callback.
class UpiQrDialog extends StatefulWidget {
  final CustomerBill bill;
  final String sellerUpiId;
  final String? sellerName;
  final String? customerName;
  final String? customQrImageUrl;
  final double? ratePerLiter;
  final Future<void> Function(String? utrRef)? onConfirmUpiReceived;
  final VoidCallback? onDownloadInvoice;

  const UpiQrDialog({
    super.key,
    required this.bill,
    required this.sellerUpiId,
    this.sellerName,
    this.customerName,
    this.customQrImageUrl,
    this.ratePerLiter,
    this.onConfirmUpiReceived,
    this.onDownloadInvoice,
  });

  /// Helper static method to show the sheet
  static Future<void> show({
    required BuildContext context,
    required CustomerBill bill,
    required String sellerUpiId,
    String? sellerName,
    String? customerName,
    String? customQrImageUrl,
    double? ratePerLiter,
    Future<void> Function(String? utrRef)? onConfirmUpiReceived,
    VoidCallback? onDownloadInvoice,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => UpiQrDialog(
        bill: bill,
        sellerUpiId: sellerUpiId,
        sellerName: sellerName,
        customerName: customerName,
        customQrImageUrl: customQrImageUrl,
        ratePerLiter: ratePerLiter,
        onConfirmUpiReceived: onConfirmUpiReceived,
        onDownloadInvoice: onDownloadInvoice,
      ),
    );
  }

  /// Build the NPCI UPI URI representation
  Uri? get upiUri {
    final trimmed = sellerUpiId.trim();
    if (trimmed.isEmpty ||
        !UpiPaymentService.isValidUpiId(trimmed) ||
        bill.pendingAmount <= 0) {
      return null;
    }
    final effectiveDairyName =
        sellerName ?? bill.sellerName ?? 'Milk HUB Dairy';
    final effectiveCustomerName =
        customerName ?? bill.customerName ?? 'Customer';
    final monthStr = DateFormat('MMMM yyyy').format(bill.billMonth);
    return UpiPaymentService.buildUpiUri(
      upiId: trimmed,
      payeeName: effectiveDairyName,
      amount: bill.pendingAmount.toDouble(),
      transactionNote: 'Milk Bill $monthStr - $effectiveCustomerName',
      transactionRef: bill.id,
    );
  }

  @override
  State<UpiQrDialog> createState() => _UpiQrDialogState();
}

class _UpiQrDialogState extends State<UpiQrDialog> {
  final _utrController = TextEditingController();
  bool _isUtrSubmitted = false;
  bool _isUtrExpanded = false;
  bool _isConfirmingReceipt = false;

  @override
  void dispose() {
    _utrController.dispose();
    super.dispose();
  }

  void _copyUpiId() {
    final trimmed = widget.sellerUpiId.trim();
    Clipboard.setData(ClipboardData(text: trimmed));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'UPI ID कॉपी हो गया: $trimmed',
          style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
        ),
        backgroundColor: AppTheme.charcoal,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _launchUpi() async {
    final effectiveDairyName =
        widget.sellerName ?? widget.bill.sellerName ?? 'Milk HUB Dairy';
    final effectiveCustomerName =
        widget.customerName ?? widget.bill.customerName ?? 'Customer';
    final monthStr = DateFormat('MMMM yyyy').format(widget.bill.billMonth);
    final pending = widget.bill.pendingAmount.toDouble();

    final launched = await UpiPaymentService.launchUpiPayment(
      upiId: widget.sellerUpiId.trim(),
      payeeName: effectiveDairyName,
      amount: pending,
      transactionNote: 'Milk Bill $monthStr - $effectiveCustomerName',
      transactionRef: widget.bill.id,
    );
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('कोई UPI ऐप नहीं मिला (No UPI app installed)'),
        ),
      );
    }
  }

  Future<void> _handleConfirmReceipt() async {
    final callback = widget.onConfirmUpiReceived;
    if (callback == null || _isConfirmingReceipt) return;
    setState(() => _isConfirmingReceipt = true);
    try {
      final utr = _utrController.text.trim();
      await callback(utr.isEmpty ? null : utr);
      if (mounted) {
        Navigator.of(context).maybePop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to confirm UPI payment: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isConfirmingReceipt = false);
      }
    }
  }

  (String, String) _resolveMiddleMetric() {
    if (widget.ratePerLiter != null && widget.ratePerLiter! > 0) {
      return ('डेयरी दर', '₹${widget.ratePerLiter!.toStringAsFixed(0)} / L');
    }
    if (widget.bill.totalQuantityLiters > 0 && widget.bill.totalAmount > 0) {
      final rate = widget.bill.totalAmount / widget.bill.totalQuantityLiters;
      return ('डेयरी दर', '₹${rate.toStringAsFixed(0)} / L');
    }
    return ('कुल बिल', '₹${widget.bill.totalAmount.toStringAsFixed(0)}');
  }

  Widget _buildQrGraphic(Uri uri) {
    return QrImageDisplay(
      upiData: uri.toString(),
      customImageUrl: widget.customQrImageUrl,
      size: 200,
      borderRadius: 14,
      padding: const EdgeInsets.all(8),
    );
  }

  @override
  Widget build(BuildContext context) {
    final effectiveDairyName =
        widget.sellerName ?? widget.bill.sellerName ?? 'Milk HUB Dairy';
    final effectiveCustomerName =
        widget.customerName ?? widget.bill.customerName ?? 'Customer';
    final monthStr = DateFormat('MMMM yyyy').format(widget.bill.billMonth);
    final dueDate =
        DateTime(widget.bill.billMonth.year, widget.bill.billMonth.month + 1, 5);
    final dueLabel = 'Due by 05 ${DateFormat('MMM').format(dueDate)}';
    final pending = widget.bill.pendingAmount.toDouble();
    final isPaid = pending <= 0;
    final trimmedUpi = widget.sellerUpiId.trim();
    final hasValidUpi =
        trimmedUpi.isNotEmpty && UpiPaymentService.isValidUpiId(trimmedUpi);
    final uri = widget.upiUri;
    final middleMetric = _resolveMiddleMetric();

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewInsetsOf(context).bottom,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Drag Handle
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Sheet Header
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.receipt_long_rounded,
                          color: AppTheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  'Settle Monthly Bill',
                                  style: GoogleFonts.workSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'दूध बिल भुगतान',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$monthStr • $effectiveCustomerName',
                              style: GoogleFonts.workSans(
                                fontSize: 12,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.of(context).maybePop(),
                        color: AppTheme.textSecondary,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Bill Summary Card with 3-column micro breakdown
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.background,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.border),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'कुल देय राशि (Net Due)',
                                    style: GoogleFonts.workSans(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  Text(
                                    '₹${UpiPaymentService.formatAmount(pending > 0 ? pending : 0)}',
                                    style: GoogleFonts.workSans(
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      color: isPaid
                                          ? AppTheme.success
                                          : AppTheme.primary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: isPaid
                                    ? AppTheme.deliveredBg
                                    : const Color(0xFFFEF3C7),
                                borderRadius: BorderRadius.circular(9999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isPaid ? Icons.check_circle : Icons.event,
                                    size: 14,
                                    color: isPaid
                                        ? AppTheme.delivered
                                        : AppTheme.amber,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    isPaid ? 'Paid' : dueLabel,
                                    style: GoogleFonts.workSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: isPaid
                                          ? AppTheme.delivered
                                          : AppTheme.amber,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(height: 20, color: AppTheme.divider),
                        // 3-Column micro metrics (strictly real data)
                        Row(
                          children: [
                            Expanded(
                              child: _metricCol(
                                'कुल मात्रा',
                                '${widget.bill.totalQuantityLiters.toStringAsFixed(1)} L',
                              ),
                            ),
                            Container(
                                width: 1, height: 28, color: AppTheme.divider),
                            Expanded(
                              child: _metricCol(
                                middleMetric.$1,
                                middleMetric.$2,
                              ),
                            ),
                            Container(
                                width: 1, height: 28, color: AppTheme.divider),
                            Expanded(
                              child: _metricCol(
                                'बकाया',
                                '₹${UpiPaymentService.formatAmount(pending > 0 ? pending : 0)}',
                                color: isPaid
                                    ? AppTheme.success
                                    : AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Trust Badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.deliveredBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.verified_user_rounded,
                            size: 16, color: AppTheme.delivered),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Zero convenience fee • 100% direct dairy farm credit',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF065F46),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Main Body: Paid in full / Unconfigured UPI / Live QR Card
                  if (isPaid) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            color: Colors.green,
                            size: 48,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Paid in Full',
                            style: GoogleFonts.workSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.green.shade800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'बिल पूरा चुकता कर दिया गया है',
                            style: GoogleFonts.workSans(
                              fontSize: 14,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (!hasValidUpi) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.amber.shade50,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.amber.shade300),
                      ),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orange,
                            size: 44,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'UPI ID is not configured',
                            style: GoogleFonts.workSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: Colors.orange.shade900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'विक्रेता का UPI ID सेट नहीं है। कृपया नकद भुगतान करें।',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              color: Colors.orange.shade800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ] else if (uri != null) ...[
                    // Dynamic NPCI QR Code Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.border, width: 1.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          _buildQrGraphic(uri),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: Text(
                                  trimmedUpi,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.workSans(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: _copyUpiId,
                                borderRadius: BorderRadius.circular(6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.copy,
                                          size: 12, color: AppTheme.primary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Copy',
                                        style: GoogleFonts.workSans(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            effectiveDairyName,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Fast Pay via UPI Apps Launcher (GPay, PhonePe, Paytm, BHIM)
                    Text(
                      'Fast Pay via UPI Apps',
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _upiAppPill(
                          'GPay',
                          const Color(0xFF4285F4),
                          Icons.account_balance_wallet_outlined,
                          _launchUpi,
                        ),
                        const SizedBox(width: 8),
                        _upiAppPill(
                          'PhonePe',
                          const Color(0xFF5F259F),
                          Icons.phone_android_rounded,
                          _launchUpi,
                        ),
                        const SizedBox(width: 8),
                        _upiAppPill(
                          'Paytm',
                          const Color(0xFF00B9F5),
                          Icons.qr_code_2_rounded,
                          _launchUpi,
                        ),
                        const SizedBox(width: 8),
                        _upiAppPill(
                          'BHIM',
                          const Color(0xFF1E88E5),
                          Icons.bolt_rounded,
                          _launchUpi,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Primary Instant Pay Button
                    SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _launchUpi,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primary,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        icon: const Icon(Icons.bolt, size: 20),
                        label: Text(
                          'Pay ₹${UpiPaymentService.formatAmount(pending)} via Instant UPI',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),

                    if (widget.onConfirmUpiReceived != null) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _isConfirmingReceipt
                              ? null
                              : _handleConfirmReceipt,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.delivered,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: _isConfirmingReceipt
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.check_circle_outline, size: 18),
                          label: Text(
                            'Confirm UPI Received (UPI मिला)',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 14),

                    // External UTR Reference Accordion
                    Container(
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Column(
                        children: [
                          ListTile(
                            dense: true,
                            leading: const Icon(Icons.verified_outlined,
                                size: 18, color: AppTheme.primary),
                            title: Text(
                              'Paid via external app? Enter UTR',
                              style: GoogleFonts.workSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            trailing: Icon(
                              _isUtrExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                            onTap: () => setState(
                                () => _isUtrExpanded = !_isUtrExpanded),
                          ),
                          if (_isUtrExpanded)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  TextField(
                                    controller: _utrController,
                                    keyboardType: TextInputType.number,
                                    maxLength: 12,
                                    decoration: InputDecoration(
                                      hintText: '12-digit UPI Ref / UTR',
                                      hintStyle: GoogleFonts.workSans(
                                        fontSize: 12,
                                        color: AppTheme.textMuted,
                                      ),
                                      counterText: '',
                                      filled: true,
                                      fillColor: Colors.white,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(10),
                                        borderSide: const BorderSide(
                                            color: AppTheme.border),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  ElevatedButton(
                                    onPressed: () {
                                      if (_utrController.text.trim().length >=
                                          8) {
                                        setState(() => _isUtrSubmitted = true);
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.charcoal,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: Text(
                                      'Save UTR Ref',
                                      style: GoogleFonts.workSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (_isUtrSubmitted) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '✓ Ref noted (${_utrController.text.trim()}). Tap Pay or confirm with dairy seller.',
                                      style: GoogleFonts.workSans(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppTheme.delivered,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],

                  if (widget.onDownloadInvoice != null) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: widget.onDownloadInvoice,
                      icon: const Icon(Icons.receipt_outlined, size: 18),
                      label: Text(
                        'View / Share Invoice',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.textPrimary,
                        side: const BorderSide(color: AppTheme.border),
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _metricCol(String title, String value, {Color? color}) {
    return Column(
      children: [
        Text(
          title,
          style: GoogleFonts.workSans(
            fontSize: 11,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.workSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: color ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _upiAppPill(
    String name,
    Color brandColor,
    IconData icon,
    VoidCallback onTap,
  ) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: brandColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: brandColor.withValues(alpha: 0.25)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: brandColor),
              const SizedBox(height: 3),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.workSans(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: brandColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
