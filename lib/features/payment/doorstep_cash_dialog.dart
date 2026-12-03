import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../providers/billing_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/seller_provider.dart';
import '../../services/upi_payment_service.dart';
import '../../services/whatsapp_share_service.dart';

/// Modal dialog for recording doorstep cash payment ("नकद मिला") directly from
/// route delivery sheets, Collections Hub, and customer billing cards.
class DoorstepCashDialog extends ConsumerStatefulWidget {
  final CustomerBill bill;
  final Customer customer;
  final VoidCallback? onCollectionRecorded;

  const DoorstepCashDialog({
    super.key,
    required this.bill,
    required this.customer,
    this.onCollectionRecorded,
  });

  /// Helper static method to show the dialog
  static Future<bool?> show({
    required BuildContext context,
    required CustomerBill bill,
    required Customer customer,
    VoidCallback? onCollectionRecorded,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (context) => DoorstepCashDialog(
        bill: bill,
        customer: customer,
        onCollectionRecorded: onCollectionRecorded,
      ),
    );
  }

  @override
  ConsumerState<DoorstepCashDialog> createState() => _DoorstepCashDialogState();
}

class _DoorstepCashDialogState extends ConsumerState<DoorstepCashDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  bool _isLoading = false;
  bool _sendWhatsappReceipt = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Pre-fill with pending balance formatted to 2 decimals
    final pending = widget.bill.pendingAmount.toDouble();
    _amountController = TextEditingController(
      text: pending > 0 ? pending.toStringAsFixed(2) : '0.00',
    );
    _amountController.addListener(_onAmountChanged);
    _notesController = TextEditingController(
      text: 'Doorstep cash collected (नकद मिला)',
    );
  }

  void _onAmountChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _amountController.removeListener(_onAmountChanged);
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _setAmount(double value) {
    final safe = value < 0 ? 0.0 : value;
    setState(() {
      _amountController.text = safe.toStringAsFixed(2);
    });
  }

  void _adjustAmount(double delta) {
    final current = double.tryParse(_amountController.text.trim()) ?? 0.0;
    _setAmount((current + delta).clamp(0.0, 9999999.0));
  }

  Future<void> _handleConfirm() async {
    if (!_formKey.currentState!.validate()) return;

    final parsedAmount = double.tryParse(_amountController.text.trim());
    if (parsedAmount == null || parsedAmount <= 0) {
      setState(() {
        _errorMessage = 'कृपया वैध राशि दर्ज करें (Enter valid positive amount)';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(billingRepositoryProvider);
      final sellerId = await resolveEffectiveSellerId(
        billSellerId: widget.bill.sellerId,
        customerSellerId: widget.customer.sellerId,
        getOwnerSellerId: () => ref.read(ownerSellerIdProvider.future),
        getAllSellers: () => ref.read(allSellersProvider.future),
      );

      if (sellerId == null || sellerId.isEmpty) {
        throw StateError('Seller ID not found for this collection');
      }

      await repo.recordCollection(
        customerId: widget.customer.id,
        sellerId: sellerId,
        amountPaid: parsedAmount,
        billMonth: widget.bill.billMonth,
        paymentMode: 'cash',
        notes: _notesController.text.trim().isEmpty
            ? 'Doorstep cash collected (नकद मिला)'
            : _notesController.text.trim(),
      );

      // Invalidate all relevant billing/ledger providers
      ref.invalidate(monthlyBillsProvider);
      ref.invalidate(collectionSummaryProvider);
      ref.invalidate(collectionsProvider);
      ref.invalidate(customerBillsProvider(widget.customer.id));
      ref.invalidate(customerCollectionsProvider(widget.customer.id));
      ref.invalidate(sellerBillsProvider(sellerId));
      ref.invalidate(sellerCollectionsProvider(sellerId));

      if (_sendWhatsappReceipt &&
          widget.customer.phone != null &&
          widget.customer.phone!.trim().isNotEmpty) {
        try {
          final upiConfig = await ref.read(ownerUpiConfigProvider.future);
          final isHindi = ref.read(localeProvider).languageCode == 'hi';
          final newPaid =
              (widget.bill.paidAmount.toDouble() + parsedAmount)
                  .clamp(0.0, widget.bill.totalAmount.toDouble());
          final newPending =
              (widget.bill.totalAmount.toDouble() - newPaid)
                  .clamp(0.0, double.infinity);
          final invoiceText = WhatsappShareService.formatDairyInvoice(
            dairyName: widget.bill.sellerName ??
                widget.customer.sellerName ??
                'Milk HUB Dairy',
            customerName: widget.customer.fullName ??
                widget.bill.customerName ??
                'Customer',
            monthYear: DateFormat('MMMM yyyy').format(widget.bill.billMonth),
            totalLiters: widget.bill.totalQuantityLiters.toDouble(),
            milkType: widget.customer.milkType,
            totalAmount: widget.bill.totalAmount.toDouble(),
            paidAmount: newPaid,
            pendingAmount: newPending,
            upiId: upiConfig.vpa,
            isHindi: isHindi,
          );
          await WhatsappShareService.shareInvoiceOnWhatsapp(
            phone: widget.customer.phone!,
            invoiceText: invoiceText,
          );
        } catch (_) {
          // Receipt sharing failure must not block recorded cash settlement
        }
      }

      widget.onCollectionRecorded?.call();

      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        if (Navigator.canPop(context)) {
          Navigator.of(context).pop(true);
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            content: Text(
              '₹${UpiPaymentService.formatAmount(parsedAmount)} नकद दर्ज किया गया (Cash recorded)',
              style: GoogleFonts.workSans(color: Colors.white),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildSettlementBanner(double pending) {
    final entered = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (entered <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.skippedBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline, size: 16, color: AppTheme.error),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Enter amount > ₹0',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.error,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if ((entered - pending).abs() < 0.01) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.deliveredBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle,
                    size: 16, color: AppTheme.delivered),
                const SizedBox(width: 6),
                Text(
                  'Exact Settlement',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.delivered,
                  ),
                ),
              ],
            ),
            Text(
              'Remaining: ₹0.00',
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.delivered,
              ),
            ),
          ],
        ),
      );
    }

    if (entered > pending) {
      final excess = entered - pending;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.cowMilkBg,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(Icons.info_outline,
                    size: 16, color: AppTheme.amber),
                const SizedBox(width: 6),
                Text(
                  'Excess Capped to Bill Total',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.amber,
                  ),
                ),
              ],
            ),
            Text(
              'Change: ₹${excess.toStringAsFixed(0)}',
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppTheme.amber,
              ),
            ),
          ],
        ),
      );
    }

    final remaining = pending - entered;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.skippedBg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Icon(Icons.schedule, size: 16, color: AppTheme.error),
              const SizedBox(width: 6),
              Text(
                'Partial Collection',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.error,
                ),
              ),
            ],
          ),
          Text(
            'Balance: ₹${remaining.toStringAsFixed(2)}',
            style: GoogleFonts.workSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppTheme.error,
            ),
          ),
        ],
      ),
    );
  }

  List<(String, double)> _buildPresetOptions(double pending) {
    final options = <(String, double)>[];
    if (pending <= 0) return options;
    options.add(('Full ₹${pending.toStringAsFixed(0)}', pending));
    if (pending > 100) {
      final half = pending / 2;
      options.add(('Half ₹${half.toStringAsFixed(0)}', half));
    }
    for (final denom in [500.0, 1000.0]) {
      final alreadyPresent =
          options.any((opt) => (opt.$2 - denom).abs() < 0.01);
      if (!alreadyPresent && denom > 0) {
        options.add(('₹${denom.toStringAsFixed(0)}', denom));
      }
    }
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final customerName =
        widget.customer.fullName ?? widget.bill.customerName ?? 'Customer';
    final subDetails = [
      if (widget.customer.location != null &&
          widget.customer.location!.trim().isNotEmpty)
        widget.customer.location!.trim(),
      if (widget.customer.phone != null &&
          widget.customer.phone!.trim().isNotEmpty)
        widget.customer.phone!.trim(),
    ].join(' • ');

    final monthStr = DateFormat('MMMM yyyy').format(widget.bill.billMonth);
    final pending = widget.bill.pendingAmount.toDouble();
    final total = widget.bill.totalAmount.toDouble();
    final paid = widget.bill.paidAmount.toDouble();
    final presets = _buildPresetOptions(pending);
    final hasPhone = widget.customer.phone != null &&
        widget.customer.phone!.trim().isNotEmpty;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: AppTheme.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
              // Bilingual Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.deliveredBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.payments_rounded,
                      color: AppTheme.delivered,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Doorstep Cash Collection',
                              style: GoogleFonts.workSans(
                                fontSize: 16,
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
                                'नकद भुगतान',
                                style: GoogleFonts.workSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subDetails.isEmpty
                              ? customerName
                              : '$customerName • $subDetails',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Outstanding Bill Bento Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Total Due (कुल बकाया बिल)',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.cowMilkBg,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            monthStr,
                            style: GoogleFonts.workSans(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '₹${pending.toStringAsFixed(2)}',
                      style: GoogleFonts.workSans(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: pending > 0 ? AppTheme.primary : AppTheme.success,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        'Delivered: ${widget.bill.totalQuantityLiters.toStringAsFixed(1)} L | Total: ₹${total.toStringAsFixed(0)} | Paid: ₹${paid.toStringAsFixed(0)}',
                        style: GoogleFonts.workSans(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Quick Denomination Preset Chips
              if (presets.isNotEmpty) ...[
                Text(
                  'Quick Cash Received (त्वरित विकल्प):',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: presets.asMap().entries.map((entry) {
                    final isPrimary = entry.key == 0;
                    final label = entry.value.$1;
                    final val = entry.value.$2;
                    return ActionChip(
                      label: Text(label),
                      backgroundColor: isPrimary
                          ? AppTheme.primaryLight
                          : AppTheme.surface,
                      side: BorderSide(
                        color: isPrimary
                            ? AppTheme.primary.withValues(alpha: 0.3)
                            : AppTheme.border,
                      ),
                      labelStyle: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isPrimary
                            ? AppTheme.primary
                            : AppTheme.textPrimary,
                      ),
                      onPressed: () => _setAmount(val),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
              ],

              // Amount Input Card with -100 / +100 steppers & Live Settlement Banner
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'प्राप्त नकद राशि (Amount Received ₹):',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _amountController,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            style: GoogleFonts.workSans(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.textPrimary,
                            ),
                            decoration: InputDecoration(
                              prefixText: '₹ ',
                              prefixStyle: GoogleFonts.workSans(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.primary,
                              ),
                              hintText: '0.00',
                              filled: true,
                              fillColor: AppTheme.background,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide:
                                    const BorderSide(color: AppTheme.border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                    color: AppTheme.primary, width: 2),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                            ),
                            validator: (val) {
                              if (val == null || val.trim().isEmpty) {
                                return 'राशि दर्ज करें (Enter amount)';
                              }
                              final n = double.tryParse(val.trim());
                              if (n == null) {
                                return 'संख्या दर्ज करें (Enter valid number)';
                              }
                              if (n <= 0) {
                                return 'राशि 0 से अधिक होनी चाहिए (Amount must be > 0)';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          children: [
                            _stepButton('-100', () => _adjustAmount(-100)),
                            const SizedBox(height: 4),
                            _stepButton('+100', () => _adjustAmount(100)),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    _buildSettlementBanner(pending),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Notes Input Field
              Text(
                'विवरण / नोट (Notes):',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _notesController,
                style: GoogleFonts.workSans(fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'टिप्पणी दर्ज करें...',
                  filled: true,
                  fillColor: AppTheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: AppTheme.border),
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
              ),

              if (hasPhone) ...[
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: SwitchListTile(
                    dense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                    activeThumbColor: AppTheme.delivered,
                    secondary: const Icon(Icons.chat_outlined,
                        color: AppTheme.delivered, size: 20),
                    title: Text(
                      'Send WhatsApp Receipt',
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      widget.customer.phone!,
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    value: _sendWhatsappReceipt,
                    onChanged: (v) =>
                        setState(() => _sendWhatsappReceipt = v),
                  ),
                ),
              ],

              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.red.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          size: 18, color: Colors.red),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            color: Colors.red.shade900,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      // Pinned Actions Footer (always visible & tappable in compact viewports)
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _isLoading
                    ? null
                    : () => Navigator.of(context).maybePop(),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  'रद्द करें (Cancel)',
                  style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                onPressed: _isLoading ? null : _handleConfirm,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green.shade700,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'नकद मिला',
                        style: GoogleFonts.workSans(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    ],
  ),
  ),
    );
  }

  Widget _stepButton(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }
}
