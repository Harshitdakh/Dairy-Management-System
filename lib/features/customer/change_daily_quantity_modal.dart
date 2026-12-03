import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../l10n/app_localizations.dart';
import '../../models/customer.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/notification_provider.dart';

class ChangeDailyQuantityModal extends ConsumerStatefulWidget {
  final Customer? customer;

  const ChangeDailyQuantityModal({super.key, this.customer});

  @override
  ConsumerState<ChangeDailyQuantityModal> createState() =>
      _ChangeDailyQuantityModalState();
}

class _ChangeDailyQuantityModalState
    extends ConsumerState<ChangeDailyQuantityModal> {
  late double _quantity;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.customer?.totalDailyLiters ?? 1.5;
    _quantity = initial < 0.5 ? 0.5 : ((initial * 1000).round() / 1000.0);
  }

  void _increment() {
    setState(() {
      _quantity = ((_quantity + 0.5) * 1000).round() / 1000.0;
    });
  }

  void _decrement() {
    if (_quantity > 0.5) {
      setState(() {
        final next = ((_quantity - 0.5) * 1000).round() / 1000.0;
        _quantity = next < 0.5 ? 0.5 : next;
      });
    }
  }

  void _selectQuantity(double val) {
    setState(() {
      _quantity = (val * 1000).round() / 1000.0;
    });
  }

  String _formatQuantityDisplay(double val) {
    final tuple = MilkUtils.fromDecimal(val);
    if (tuple.ml % 100 != 0) {
      return MilkUtils.formatQuantity(tuple.liters, tuple.ml);
    }
    return '${val.toStringAsFixed(1)} L';
  }

  String _formatLitersNumber(double val) {
    final tuple = MilkUtils.fromDecimal(val);
    if (tuple.ml % 100 != 0) {
      return (val * 1000).round() % 10 == 0
          ? val.toStringAsFixed(2)
          : val.toStringAsFixed(3);
    }
    return val.toStringAsFixed(1);
  }

  Future<void> _handleSave(Customer customer) async {
    setState(() => _isSaving = true);
    try {
      final repo = ref.read(customerRepositoryProvider);
      final tuple = MilkUtils.fromDecimal(_quantity);
      await repo.updateCustomer(customer.id, {
        'daily_quantity_liters': tuple.liters,
        'daily_quantity_ml': tuple.ml,
      });
      ref.invalidate(currentCustomerProvider);
      ref.invalidate(customerByIdProvider(customer.id));
      ref.invalidate(allCustomersProvider);
      ref.invalidate(monthlyBillsProvider);
      ref.invalidate(notificationsProvider);
      if ((customer.sellerId ?? '').trim().isNotEmpty) {
        ref.invalidate(customersBySellerProvider(customer.sellerId!));
      }
      if ((customer.routeId ?? '').trim().isNotEmpty) {
        ref.invalidate(customersByRouteProvider(customer.routeId!));
      }
      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'दैनिक मात्रा बदलकर ${_formatQuantityDisplay(_quantity)} कर दी गई है (लागू: कल सुबह से)',
              style: GoogleFonts.workSans(fontWeight: FontWeight.w600),
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('त्रुटि: $e'),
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
    final effectiveCustomer =
        widget.customer ?? customerAsync.asData?.value;

    final rate = effectiveCustomer?.ratePerLiter.toDouble() ?? 65.0;
    final currentQty = effectiveCustomer?.totalDailyLiters ?? 1.5;
    final currentDailyCost = currentQty * rate;
    final newDailyCost = _quantity * rate;
    final currentMonthly = currentDailyCost * 30;
    final newMonthly = newDailyCost * 30;
    final netDiff = newMonthly - currentMonthly;

    final quickChips = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0];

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
                          loc.changeDailyQuantity,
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
                            loc.changeDailyQuantityHindi,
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
              const SizedBox(height: 6),
              Text(
                loc.updateDefaultPlanDesc,
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 18),

              // Current Plan indicator card
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 18, color: AppTheme.amber),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${loc.currentPlan}: ${_formatQuantityDisplay(currentQty)} / day (${effectiveCustomer?.milkType == "buffalo" ? "भैंस" : "गाय"} • ₹${rate.toStringAsFixed(0)}/L)',
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Interactive Stepper
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Minus Button
                      Material(
                        color: _quantity <= 0.5
                            ? Colors.grey.shade200
                            : AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: _quantity <= 0.5 ? null : _decrement,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.remove_rounded,
                              size: 24,
                              color: _quantity <= 0.5
                                  ? AppTheme.textMuted
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 24),

                      // Value Display
                      Column(
                        children: [
                          Text(
                            _formatQuantityDisplay(_quantity),
                            style: GoogleFonts.workSans(
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                          Text(
                            'प्रतिदिन मात्रा',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 24),

                      // Plus Button
                      Material(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(16),
                        child: InkWell(
                          onTap: _increment,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 48,
                            height: 48,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.add_rounded,
                              size: 24,
                              color: AppTheme.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Quick Volume Chips
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: quickChips.map((q) {
                  final isSelected = (_quantity - q).abs() < 0.05;
                  return ChoiceChip(
                    label: Text('${q.toStringAsFixed(1)} L'),
                    selected: isSelected,
                    onSelected: (_) => _selectQuantity(q),
                    labelStyle: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                      color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                    ),
                    selectedColor: AppTheme.primaryLight,
                    backgroundColor: Colors.white,
                    side: BorderSide(
                      color: isSelected ? AppTheme.primary : AppTheme.border,
                      width: isSelected ? 1.5 : 1,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Financial Impact Projection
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
                        Text(
                          loc.dailyCost,
                          style: GoogleFonts.workSans(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        Text(
                          '₹${newDailyCost.toStringAsFixed(2)} / day',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 16, color: AppTheme.divider),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.estimatedMonthlyBill,
                              style: GoogleFonts.workSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            if (netDiff != 0)
                              Text(
                                '${netDiff > 0 ? "+" : ""}₹${netDiff.toStringAsFixed(0)} / mo net',
                                style: GoogleFonts.workSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: netDiff > 0
                                      ? AppTheme.primary
                                      : AppTheme.success,
                                ),
                              ),
                          ],
                        ),
                        Text(
                          '₹${newMonthly.toStringAsFixed(2)}',
                          style: GoogleFonts.workSans(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Cutoff / Terms Note
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.bolt, size: 16, color: AppTheme.amber),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'नया प्लान कल सुबह 06:00 AM से स्वतः प्रभावी होगा। कोई अग्रिम शुल्क नहीं।',
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Action Buttons
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: _isSaving || effectiveCustomer == null
                      ? null
                      : () => _handleSave(effectiveCustomer),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          loc.saveUpdateDailyQuantity(
                              _formatLitersNumber(_quantity)),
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
                  loc.keepCurrentQuantity(_formatLitersNumber(currentQty)),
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
