import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/seller_provider.dart';

class FakePaymentGateway extends ConsumerStatefulWidget {
  final String customerId;
  final DateTime billMonth;

  const FakePaymentGateway({
    super.key,
    required this.customerId,
    required this.billMonth,
  });

  @override
  ConsumerState<FakePaymentGateway> createState() => _FakePaymentGatewayState();
}

class _FakePaymentGatewayState extends ConsumerState<FakePaymentGateway> {
  final _formKey = GlobalKey<FormState>();
  final _upiRefController = TextEditingController();
  final _cardController = TextEditingController();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  String _paymentMode = 'upi';
  bool _busy = false;
  late final Future<({CustomerBill? bill, Customer? customer})> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _loadBillAndCustomer();
  }

  @override
  void dispose() {
    _upiRefController.dispose();
    _cardController.dispose();
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<({CustomerBill? bill, Customer? customer})> _loadBillAndCustomer() async {
    final repo = ref.read(billingRepositoryProvider);
    final bills = await repo.getBills(
      customerId: widget.customerId,
      month: widget.billMonth,
    );
    Customer? customer;
    try {
      customer = await ref.read(customerByIdProvider(widget.customerId).future);
    } catch (_) {}
    customer ??= await ref.read(currentCustomerProvider.future);

    final bill = bills.isNotEmpty ? bills.first : null;
    if (bill != null) {
      final pending = bill.pendingAmount.toDouble();
      _amountController.text = (pending > 0 ? pending : 0).toStringAsFixed(2);
    }
    return (bill: bill, customer: customer);
  }

  Future<void> _pay(CustomerBill bill, Customer? customer) async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid amount greater than ₹0')),
      );
      return;
    }

    setState(() => _busy = true);

    try {
      final repo = ref.read(billingRepositoryProvider);
      final sellerId = await resolveEffectiveSellerId(
        billSellerId: bill.sellerId,
        customerSellerId: customer?.sellerId,
        getOwnerSellerId: () => ref.read(ownerSellerIdProvider.future),
        getAllSellers: () => ref.read(allSellersProvider.future),
      );
      if (sellerId == null || sellerId.isEmpty) {
        throw Exception('Seller mapping not found for this customer');
      }

      final now = DateTime.now();
      final refId = _upiRefController.text.trim().isNotEmpty
          ? _upiRefController.text.trim()
          : 'MH-${now.millisecondsSinceEpoch.toString().substring(6)}';

      final modeLabel =
          _paymentMode == 'upi' ? 'UPI Instant' : 'Card Settlement';

      await repo.recordCollection(
        customerId: widget.customerId,
        sellerId: sellerId,
        amountPaid: amount,
        billMonth: widget.billMonth,
        paymentMode: _paymentMode,
        notes: '$modeLabel • Ref: $refId',
      );

      ref.invalidate(monthlyBillsProvider);
      ref.invalidate(collectionSummaryProvider);
      ref.invalidate(collectionsProvider);
      ref.invalidate(customerBillsProvider(widget.customerId));
      ref.invalidate(customerCollectionsProvider(widget.customerId));

      final upiConfig = await ref.read(ownerUpiConfigProvider.future);

      if (!mounted) return;
      final remainingBalance =
          (bill.pendingAmount.toDouble() - amount).clamp(0.0, double.infinity);

      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        isDismissible: false,
        enableDrag: false,
        backgroundColor: Colors.transparent,
        builder: (sheetContext) => PaymentSuccessSheet(
          amount: amount,
          paymentMode: modeLabel,
          refId: refId,
          paidAt: now,
          bill: bill,
          remainingBalance: remainingBalance,
          beneficiaryVpa: upiConfig.vpa,
          onDone: () {
            Navigator.of(sheetContext).pop();
            if (mounted) {
              Navigator.of(context).pop(true);
            }
          },
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final monthLabel = DateFormat('MMMM yyyy').format(widget.billMonth);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Bill Payment',
          style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
      ),
      backgroundColor: AppTheme.background,
      body: FutureBuilder<({CustomerBill? bill, Customer? customer})>(
        future: _loadFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            );
          }

          final bill = snapshot.data?.bill;
          final customer = snapshot.data?.customer;

          if (bill == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.receipt_long_outlined,
                          size: 48, color: AppTheme.textMuted),
                      const SizedBox(height: 12),
                      Text(
                        'No bill found for $monthLabel',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.workSans(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Bills are generated automatically as deliveries are logged for this month.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).maybePop(false),
                        child: const Text('Go Back'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          final pending = bill.pendingAmount.toDouble();
          final dairyName =
              bill.sellerName ?? customer?.sellerName ?? 'Milk HUB Dairy';
          final customerName =
              bill.customerName ?? customer?.fullName ?? 'Customer';
          final payableText =
              (double.tryParse(_amountController.text.trim()) ?? pending)
                  .toStringAsFixed(2);

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Real Bill Summary Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customerName,
                                style: GoogleFonts.workSans(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                '$dairyName • $monthLabel',
                                style: GoogleFonts.workSans(
                                  fontSize: 12.5,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: pending <= 0
                                ? AppTheme.deliveredBg
                                : AppTheme.cowMilkBg,
                            borderRadius: BorderRadius.circular(9999),
                          ),
                          child: Text(
                            bill.status.toUpperCase(),
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: pending <= 0
                                  ? AppTheme.delivered
                                  : AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: AppTheme.divider),
                    Row(
                      children: [
                        _summaryItem(
                          'Delivered',
                          '${bill.totalQuantityLiters.toStringAsFixed(1)} L',
                        ),
                        _summaryItem(
                          'Paid',
                          '₹${bill.paidAmount.toStringAsFixed(0)}',
                          color: AppTheme.delivered,
                        ),
                        _summaryItem(
                          'Net Due',
                          '₹${pending.toStringAsFixed(2)}',
                          color: AppTheme.primary,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Payment Mode Toggle
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _modeTab(
                        label: 'UPI Instant',
                        icon: Icons.bolt_rounded,
                        selected: _paymentMode == 'upi',
                        onTap: () => setState(() => _paymentMode = 'upi'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _modeTab(
                        label: 'Card',
                        icon: Icons.credit_card_rounded,
                        selected: _paymentMode == 'card',
                        onTap: () => setState(() => _paymentMode = 'card'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Form(
                key: _formKey,
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_paymentMode == 'upi') ...[
                        TextFormField(
                          controller: _upiRefController,
                          decoration: const InputDecoration(
                            labelText: 'UPI Reference / UTR (Optional)',
                            hintText: '12-digit UTR or leave blank for auto ref',
                            prefixIcon: Icon(Icons.qr_code_2_rounded),
                          ),
                        ),
                      ] else ...[
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            labelText: 'Cardholder Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) {
                            if (_paymentMode != 'card') return null;
                            return (v == null || v.trim().isEmpty)
                                ? 'Enter cardholder name'
                                : null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _cardController,
                          decoration: const InputDecoration(
                            labelText: 'Card Number',
                            hintText: '12–19 digits',
                            prefixIcon: Icon(Icons.credit_card_rounded),
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (_paymentMode != 'card') return null;
                            final digits =
                                (v ?? '').replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 12) {
                              return 'Enter valid card number (at least 12 digits)';
                            }
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (pending > 0) ...[
                        Wrap(
                          spacing: 8,
                          children: [
                            ActionChip(
                              label: Text('Full Due ₹${pending.toStringAsFixed(0)}'),
                              backgroundColor: AppTheme.primaryLight,
                              labelStyle: GoogleFonts.workSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                              onPressed: () {
                                setState(() {
                                  _amountController.text =
                                      pending.toStringAsFixed(2);
                                });
                              },
                            ),
                            if (pending > 100)
                              ActionChip(
                                label: Text(
                                    'Half ₹${(pending / 2).toStringAsFixed(0)}'),
                                onPressed: () {
                                  setState(() {
                                    _amountController.text =
                                        (pending / 2).toStringAsFixed(2);
                                  });
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      TextFormField(
                        controller: _amountController,
                        decoration: const InputDecoration(
                          labelText: 'Amount (₹)',
                          prefixIcon: Icon(Icons.currency_rupee_rounded),
                        ),
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final parsed = double.tryParse((v ?? '').trim());
                          if (parsed == null || parsed <= 0) {
                            return 'Enter valid amount > 0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: (_busy || pending <= 0)
                              ? null
                              : () => _pay(bill, customer),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.primary,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _busy
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  pending <= 0
                                      ? 'Bill Already Settled'
                                      : 'Pay ₹$payableText',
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
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryItem(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 11,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color ?? AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTab({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.primaryLight : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: selected ? AppTheme.primary : AppTheme.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: selected ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Non-dismissible Stitch confirmation bottom sheet displayed after a
/// payment collection is persisted.
class PaymentSuccessSheet extends StatelessWidget {
  final double amount;
  final String paymentMode;
  final String refId;
  final DateTime paidAt;
  final CustomerBill bill;
  final double remainingBalance;
  final String beneficiaryVpa;
  final VoidCallback onDone;

  const PaymentSuccessSheet({
    super.key,
    required this.amount,
    required this.paymentMode,
    required this.refId,
    required this.paidAt,
    required this.bill,
    required this.remainingBalance,
    required this.beneficiaryVpa,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final monthStr = DateFormat('MMMM yyyy').format(bill.billMonth);
    final timestampStr = DateFormat('dd MMM yyyy • hh:mm a').format(paidAt);
    final dairyName = bill.sellerName ?? 'Milk HUB Dairy';

    return PopScope(
      canPop: false,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(9999),
                  ),
                ),
                const SizedBox(height: 18),

                // Emerald check badge
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppTheme.deliveredBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppTheme.delivered.withValues(alpha: 0.35),
                      width: 2,
                    ),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppTheme.delivered,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Payment Successful!',
                      style: GoogleFonts.workSans(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.charcoal,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.deliveredBg,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        'भुगतान सफल',
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.delivered,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '$monthStr milk bill settled with $dairyName.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.workSans(
                    fontSize: 12.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),

                // Amount & Transaction Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'AMOUNT PAID • कुल भुगतान राशि',
                        style: GoogleFonts.workSans(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₹${amount.toStringAsFixed(2)}',
                        style: GoogleFonts.workSans(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.charcoal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Text(
                              paymentMode,
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            timestampStr,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 20, color: AppTheme.divider),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Ref: $refId',
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.workSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: refId));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Reference copied: $refId'),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 14),
                            label: const Text('Copy Ref'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppTheme.primary,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Khata Ledger Summary
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Khata Ledger Summary',
                            style: GoogleFonts.workSans(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: remainingBalance <= 0
                                  ? AppTheme.deliveredBg
                                  : AppTheme.cowMilkBg,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              remainingBalance <= 0
                                  ? 'Zero Balance (शून्य बकाया)'
                                  : 'Partial Settled',
                              style: GoogleFonts.workSans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: remainingBalance <= 0
                                    ? AppTheme.delivered
                                    : AppTheme.amber,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 18, color: AppTheme.divider),
                      Row(
                        children: [
                          Expanded(
                            child: _khataCell('Billed Period', monthStr),
                          ),
                          Expanded(
                            child: _khataCell(
                              'Delivered Liters',
                              '${bill.totalQuantityLiters.toStringAsFixed(1)} L',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _khataCell(
                              'Remaining Balance',
                              '₹${remainingBalance.toStringAsFixed(2)}',
                            ),
                          ),
                          Expanded(
                            child: _khataCell('Beneficiary VPA', beneficiaryVpa),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: onDone,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(
                      'Done • वापस जाएं',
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
        ),
      ),
    );
  }

  Widget _khataCell(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: GoogleFonts.workSans(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.workSans(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
