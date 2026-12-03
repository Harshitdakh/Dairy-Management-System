import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../l10n/l10n.dart';
import '../../models/delivery_pause.dart';
import '../../providers/customer_provider.dart';
import '../../providers/pause_provider.dart';
import '../../services/pause_repository.dart';

/// Bottom Sheet modal for customer vacation / delivery pause requests ("दूध बंद").
/// Enforces future date validation (`startDate >= today`, `endDate >= startDate`),
/// calculates savings, displays active subscription context, and submits for seller approval.
class PauseRequestDialog extends ConsumerStatefulWidget {
  final String customerId;
  final String? customerName;
  final VoidCallback? onPauseCreated;

  const PauseRequestDialog({
    super.key,
    required this.customerId,
    this.customerName,
    this.onPauseCreated,
  });

  /// Static helper to display the sheet
  static Future<DeliveryPause?> show({
    required BuildContext context,
    required String customerId,
    String? customerName,
    VoidCallback? onPauseCreated,
  }) {
    return showModalBottomSheet<DeliveryPause?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PauseRequestDialog(
        customerId: customerId,
        customerName: customerName,
        onPauseCreated: onPauseCreated,
      ),
    );
  }

  @override
  ConsumerState<PauseRequestDialog> createState() =>
      _PauseRequestDialogState();
}

class _PauseRequestDialogState extends ConsumerState<PauseRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _startDate;
  late DateTime _endDate;
  final _reasonController = TextEditingController();
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    // Default start date to tomorrow (or today if early)
    final today = _stripTime(now);
    final isPastCutoff = PauseRepository.isPastMorningCutoff(now);
    _startDate = isPastCutoff ? today.add(const Duration(days: 1)) : today;
    _endDate = _startDate.add(const Duration(days: 2));
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  DateTime _stripTime(DateTime dt) => DateTime(dt.year, dt.month, dt.day);

  void _applyQuickDuration(int days) {
    setState(() {
      _endDate = _startDate.add(Duration(days: days - 1));
      _errorMessage = null;
    });
  }

  Future<void> _selectStartDate() async {
    final now = DateTime.now();
    final today = _stripTime(now);
    final initial = _startDate.isBefore(today) ? today : _startDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'प्रारंभ तिथि चुनें (Select Start Date)',
    );

    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
        _errorMessage = null;
      });
    }
  }

  Future<void> _selectEndDate() async {
    final now = DateTime.now();
    final today = _stripTime(now);
    final minDate = _startDate.isBefore(today) ? today : _startDate;
    final initial = _endDate.isBefore(minDate) ? minDate : _endDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: today.add(const Duration(days: 365)),
      helpText: 'समाप्ति तिथि चुनें (Select End Date)',
    );

    if (picked != null) {
      setState(() {
        _endDate = picked;
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleSubmit() async {
    final now = DateTime.now();
    final today = _stripTime(now);
    final start = _stripTime(_startDate);
    final end = _stripTime(_endDate);

    // Validation Guardrails
    if (start.isBefore(today)) {
      setState(() {
        _errorMessage =
            'प्रारंभ तिथि आज या भविष्य की होनी चाहिए (Start date cannot be in the past)';
      });
      return;
    }

    if (end.isBefore(start)) {
      setState(() {
        _errorMessage =
            'समाप्ति तिथि प्रारंभ तिथि से पहले नहीं हो सकती (End date cannot be earlier than start date)';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final repo = ref.read(pauseRepositoryProvider);
      final pause = await repo.createPauseRequest(
        customerId: widget.customerId,
        startDate: start,
        endDate: end,
        reason: _reasonController.text.trim().isNotEmpty
            ? _reasonController.text.trim()
            : null,
      );

      // Invalidate relevant providers to refresh UI state
      ref.invalidate(customerPausesProvider(widget.customerId));
      ref.invalidate(allPendingPausesProvider);

      widget.onPauseCreated?.call();

      if (mounted) {
        setState(() => _isLoading = false);
        Navigator.of(context).pop(pause);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppTheme.primary,
            content: Text(
              'दूध बंद अनुरोध भेजा गया (Pause request submitted for approval)',
              style: GoogleFonts.workSans(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage =
              e is ArgumentError ? e.message.toString() : e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pauseDays = _endDate.difference(_startDate).inDays + 1;
    final dateFormat = DateFormat('dd MMM yyyy');

    final customerAsync = ref.watch(currentCustomerProvider);
    final customer = customerAsync.asData?.value;
    final dailyQty = customer?.totalDailyLiters ?? 1.5;
    final rate = customer?.ratePerLiter.toDouble() ?? 65.0;
    final milkType = customer?.milkType ?? 'cow';
    final savedLiters = pauseDays * dailyQty;
    final savedAmount = savedLiters * rate;

    final quickChips = [
      'गाँव जाना है (Village)',
      '🏖️ यात्रा (Vacation)',
      '🎉 त्योहार (Festival)',
      '🥛 दूध बचा है (Excess)',
      '📝 अन्य (Other)',
    ];

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Handle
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

                  // Header Row
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.beach_access_rounded,
                          color: AppTheme.primary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  l10n.pauseRequest,
                                  style: GoogleFonts.workSans(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppTheme.primaryLight,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    'दूध बंद',
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Select upcoming dates to pause delivery',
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
                  const SizedBox(height: 16),

                  // Active Daily Subscription Card
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8F5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppTheme.primary.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'सक्रिय दैनिक सदस्यता',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.textSecondary,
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
                                milkType.toUpperCase(),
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
                          '${dailyQty.toStringAsFixed(1)}L / दिन • ₹${rate.toStringAsFixed(0)} प्रति लीटर',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        if (customer?.sellerName != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'डिलीवरी: ${customer!.sellerName!} (${customer.deliveryShift.toLowerCase() == 'evening' ? 'शाम' : customer.deliveryShift.toLowerCase() == 'both' ? 'सुबह और शाम' : 'सुबह'})',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Date Range Picker Buttons
                  Row(
                    children: [
                      // Start Date Box
                      Expanded(
                        child: InkWell(
                          onTap: _selectStartDate,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.startDate,
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today,
                                        size: 14, color: AppTheme.primary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        dateFormat.format(_startDate),
                                        style: GoogleFonts.workSans(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // End Date Box
                      Expanded(
                        child: InkWell(
                          onTap: _selectEndDate,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppTheme.background,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.endDate,
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.event_repeat,
                                        size: 14, color: AppTheme.primary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        dateFormat.format(_endDate),
                                        style: GoogleFonts.workSans(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Quick Duration Chips
                  Row(
                    children: [
                      _durationChip('कल से 3 दिन', () => _applyQuickDuration(3)),
                      const SizedBox(width: 6),
                      _durationChip('1 हफ्ता', () => _applyQuickDuration(7)),
                      const SizedBox(width: 6),
                      _durationChip('15 दिन', () => _applyQuickDuration(15)),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Calculated Impact Summary Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: AppTheme.paused.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info_outline,
                            size: 18, color: AppTheme.paused),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '📅 कुल बंद: $pauseDays दिन • ${savedLiters.toStringAsFixed(1)}L बचत • ₹${savedAmount.toStringAsFixed(0)} बिल में छूट',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF991B1B),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Reason Chips & TextField
                  Text(
                    'कारण (वैकल्पिक / Optional)',
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: quickChips.map((chipText) {
                      final isSelected =
                          _reasonController.text == chipText;
                      return ChoiceChip(
                        label: Text(chipText),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _reasonController.text =
                                selected ? chipText : '';
                          });
                        },
                        selectedColor: AppTheme.primaryLight,
                        backgroundColor: Colors.white,
                        labelStyle: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.textPrimary,
                        ),
                        side: BorderSide(
                          color: isSelected
                              ? AppTheme.primary
                              : AppTheme.border,
                        ),
                        showCheckmark: false,
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _reasonController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'अन्य कारण लिखें (Optional comments)...',
                      hintStyle: GoogleFonts.workSans(
                        fontSize: 12,
                        color: AppTheme.textMuted,
                      ),
                      filled: true,
                      fillColor: AppTheme.background,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppTheme.border),
                      ),
                      contentPadding: const EdgeInsets.all(12),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 04:00 AM Cutoff Notice
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time_rounded,
                            size: 14, color: AppTheme.amber),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'सुबह 04:00 बजे के बाद उसी दिन की डिलीवरी रद्द नहीं की जा सकती।',
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Error Message
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: GoogleFonts.workSans(
                          fontSize: 12,
                          color: Colors.red.shade900,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),

                  // Submit & Cancel Buttons
                  SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleSubmit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              l10n.submit,
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    style: TextButton.styleFrom(
                      foregroundColor: AppTheme.textSecondary,
                    ),
                    child: Text(
                      l10n.cancel,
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
        ),
      ),
    );
  }

  Widget _durationChip(String label, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppTheme.border),
          ),
          child: Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
