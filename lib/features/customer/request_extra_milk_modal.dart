import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../l10n/app_localizations.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/notification_provider.dart';
import '../payment/upi_qr_dialog.dart';

class RequestExtraMilkModal extends ConsumerStatefulWidget {
  final Customer? customer;

  const RequestExtraMilkModal({super.key, this.customer});

  @override
  ConsumerState<RequestExtraMilkModal> createState() =>
      _RequestExtraMilkModalState();
}

class _RequestExtraMilkModalState extends ConsumerState<RequestExtraMilkModal> {
  static const double _defaultCowRate = 68.0;
  static const double _defaultBuffaloRate = 76.0;

  String _milkType = 'cow';
  bool _didInitMilkType = false;
  double _quantity = 1.0;
  int _dayOffset = 1; // 1 = tomorrow, 2 = day after
  String _shift = 'morning';
  String _paymentMode = 'khata'; // 'khata' or 'upi'
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _seedMilkTypeIfNeeded(widget.customer);
  }

  void _seedMilkTypeIfNeeded(Customer? customer) {
    if (_didInitMilkType || customer == null) return;
    final normalized = customer.milkType.trim().toLowerCase();
    if (normalized == 'cow' || normalized == 'buffalo') {
      _milkType = normalized;
    }
    _didInitMilkType = true;
  }

  double _rateForType(String type, Customer? customer) {
    if (customer != null &&
        customer.ratePerLiter > 0 &&
        type == customer.milkType.trim().toLowerCase()) {
      return customer.ratePerLiter.toDouble();
    }
    return type == 'buffalo' ? _defaultBuffaloRate : _defaultCowRate;
  }

  Future<void> _handleSubmit(Customer customer) async {
    setState(() => _isSubmitting = true);
    final rootNav = Navigator.of(context, rootNavigator: true);
    final upiConfig = ref.read(ownerUpiConfigProvider).valueOrNull ??
        (vpa: 'milkhub@upi', qrImageUrl: null);
    final currentRate = _rateForType(_milkType, customer);
    final totalPrice = _quantity * currentRate;

    try {
      final repo = ref.read(milkRepositoryProvider);
      final deliveryDate = DateTime.now().add(Duration(days: _dayOffset));
      final tuple = MilkUtils.fromDecimal(_quantity);

      final createdSale = await repo.requestExtraMilk(
        milkType: _milkType,
        quantityLiters: tuple.liters,
        quantityMl: tuple.ml,
        saleDate: deliveryDate,
        shift: _shift,
        notes: 'Extra Milk Request via Mobile App ($_paymentMode)',
      );

      ref.invalidate(salesByCustomerProvider(customer.id));
      ref.invalidate(customerBillsProvider(customer.id));
      ref.invalidate(monthlyBillsProvider);
      ref.invalidate(collectionSummaryProvider);
      ref.invalidate(collectionsProvider);
      ref.invalidate(allSalesProvider);
      ref.invalidate(todayVolumeProvider);
      ref.invalidate(todayRevenueProvider);
      ref.invalidate(notificationsProvider);
      if (createdSale.sellerId.trim().isNotEmpty) {
        ref.invalidate(salesBySellerProvider(createdSale.sellerId));
      }

      CustomerBill? upiBill;
      if (_paymentMode == 'upi') {
        final billMonth = DateTime(deliveryDate.year, deliveryDate.month);
        try {
          final bills = await ref
              .read(billingRepositoryProvider)
              .getBills(customerId: customer.id, month: billMonth);
          upiBill = bills.where((b) => b.customerId == customer.id).firstOrNull;
        } catch (_) {}
        upiBill ??= CustomerBill(
          id: 'extra-${customer.id}-${billMonth.year}${billMonth.month}',
          customerId: customer.id,
          sellerId: createdSale.sellerId,
          billMonth: billMonth,
          totalQuantityLiters: _quantity,
          totalAmount: totalPrice,
          paidAmount: 0,
          pendingAmount: totalPrice,
          status: 'pending',
          customerName: customer.fullName,
          sellerName: customer.sellerName,
        );
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }

      if (rootNav.mounted) {
        ScaffoldMessenger.maybeOf(rootNav.context)?.showSnackBar(
          SnackBar(
            content: Text(
              'अतिरिक्त दूध अनुरोध दर्ज: ${_quantity.toStringAsFixed(1)}L ${_milkType == "cow" ? "गाय" : "भैंस"} (₹${totalPrice.toStringAsFixed(0)})',
              style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );

        if (_paymentMode == 'upi' && upiBill != null) {
          await UpiQrDialog.show(
            context: rootNav.context,
            bill: upiBill,
            sellerUpiId: upiConfig.vpa,
            customQrImageUrl: upiConfig.qrImageUrl,
            sellerName:
                upiBill.sellerName ?? customer.sellerName ?? 'Milk HUB Dairy',
            customerName: upiBill.customerName ?? customer.fullName,
            ratePerLiter: currentRate,
            onConfirmUpiReceived: null,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('अनुरोध विफल: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final customerAsync = ref.watch(currentCustomerProvider);
    ref.watch(ownerUpiConfigProvider);
    final effectiveCustomer =
        widget.customer ?? customerAsync.asData?.value;
    _seedMilkTypeIfNeeded(effectiveCustomer);

    final cowRate = _rateForType('cow', effectiveCustomer);
    final buffaloRate = _rateForType('buffalo', effectiveCustomer);
    final currentRate = _rateForType(_milkType, effectiveCustomer);
    final totalPrice = _quantity * currentRate;

    final quickPills = [0.5, 1.0, 1.5, 2.0];

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SafeArea(
        top: false,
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

              // Title Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Text(
                          loc.requestExtraMilk,
                          style: GoogleFonts.workSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryLight,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            loc.extraMilkBadge,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 20),
                    color: AppTheme.textSecondary,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                loc.oneTimeExtraDesc,
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Variety Selection Cards
              Text(
                loc.selectMilkVariety,
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  // Cow Milk Card
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _milkType = 'cow'),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _milkType == 'cow'
                              ? const Color(0xFFFFFBEB)
                              : AppTheme.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _milkType == 'cow'
                                ? AppTheme.amber
                                : AppTheme.border,
                            width: _milkType == 'cow' ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'गाय का दूध',
                                  style: GoogleFonts.workSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.cowMilkBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'A2 Gir',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.cowMilk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              loc.freshCowMilkSub,
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '₹${cowRate.toStringAsFixed(0)} / L',
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Buffalo Milk Card
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _milkType = 'buffalo'),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _milkType == 'buffalo'
                              ? const Color(0xFFECFEFF)
                              : AppTheme.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _milkType == 'buffalo'
                                ? AppTheme.cyan
                                : AppTheme.border,
                            width: _milkType == 'buffalo' ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'भैंस का दूध',
                                  style: GoogleFonts.workSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.buffaloMilkBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'Murrah',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.buffaloMilk,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              loc.thickBuffaloMilkSub,
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '₹${buffaloRate.toStringAsFixed(0)} / L',
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Quantity Stepper Chips
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'अतिरिक्त मात्रा चुनें',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    '+${_quantity.toStringAsFixed(1)} L',
                    style: GoogleFonts.workSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: quickPills.map((p) {
                  final isSelected = (_quantity - p).abs() < 0.05;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: InkWell(
                        onTap: () => setState(() => _quantity = p),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryLight
                                : AppTheme.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.border,
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Text(
                            '+${p.toStringAsFixed(1)}L',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isSelected
                                  ? AppTheme.primary
                                  : AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              // Delivery Day & Shift Selection
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.chooseDeliveryDay,
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: Text(loc.tomorrow),
                                selected: _dayOffset == 1,
                                onSelected: (_) =>
                                    setState(() => _dayOffset = 1),
                                selectedColor: AppTheme.primaryLight,
                                labelStyle: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: _dayOffset == 1
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _dayOffset == 1
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary,
                                ),
                                showCheckmark: false,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ChoiceChip(
                                label: Text(loc.dayAfter),
                                selected: _dayOffset == 2,
                                onSelected: (_) =>
                                    setState(() => _dayOffset = 2),
                                selectedColor: AppTheme.primaryLight,
                                labelStyle: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: _dayOffset == 2
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _dayOffset == 2
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary,
                                ),
                                showCheckmark: false,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loc.deliveryShift,
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: ChoiceChip(
                                label: const Text('सुबह'),
                                selected: _shift == 'morning',
                                onSelected: (_) =>
                                    setState(() => _shift = 'morning'),
                                selectedColor: AppTheme.primaryLight,
                                labelStyle: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: _shift == 'morning'
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _shift == 'morning'
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary,
                                ),
                                showCheckmark: false,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: ChoiceChip(
                                label: const Text('शाम'),
                                selected: _shift == 'evening',
                                onSelected: (_) =>
                                    setState(() => _shift = 'evening'),
                                selectedColor: AppTheme.primaryLight,
                                labelStyle: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: _shift == 'evening'
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: _shift == 'evening'
                                      ? AppTheme.primary
                                      : AppTheme.textPrimary,
                                ),
                                showCheckmark: false,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Stock Guaranteed Notice
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.deliveredBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.verified, size: 16, color: AppTheme.delivered),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        loc.stockGuaranteedNotice,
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

              // Price Breakdown & Total
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'अतिरिक्त ${_quantity.toStringAsFixed(1)}L ${_milkType == "cow" ? "गाय" : "भैंस"}',
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          '₹${totalPrice.toStringAsFixed(2)}',
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          loc.deliverySurcharge,
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          loc.free,
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.delivered,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppTheme.divider),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'कुल अतिरिक्त देय',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          '₹${totalPrice.toStringAsFixed(2)}',
                          style: GoogleFonts.workSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment Choice (Pills)
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _paymentMode = 'khata'),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _paymentMode == 'khata'
                              ? AppTheme.primaryLight
                              : AppTheme.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _paymentMode == 'khata'
                                ? AppTheme.primary
                                : AppTheme.border,
                            width: _paymentMode == 'khata' ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'मासिक खाता',
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _paymentMode == 'khata'
                                    ? AppTheme.primary
                                    : AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              'बिल में जोड़ें',
                              style: GoogleFonts.workSans(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: InkWell(
                      onTap: () => setState(() => _paymentMode = 'upi'),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _paymentMode == 'upi'
                              ? AppTheme.primaryLight
                              : AppTheme.background,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _paymentMode == 'upi'
                                ? AppTheme.primary
                                : AppTheme.border,
                            width: _paymentMode == 'upi' ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'UPI भुगतान',
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: _paymentMode == 'upi'
                                    ? AppTheme.primary
                                    : AppTheme.textPrimary,
                              ),
                            ),
                            Text(
                              '⚡ तुरंत भुगतान',
                              style: GoogleFonts.workSans(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Submit Action
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSubmitting || effectiveCustomer == null
                      ? null
                      : () => _handleSubmit(effectiveCustomer),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          loc.confirmExtraMilkRequest(
                              totalPrice.toStringAsFixed(0)),
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppTheme.textSecondary,
                ),
                child: Text(
                  'डिलीवरी सामान्य रखें • रद्द करें',
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
