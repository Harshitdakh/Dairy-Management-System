import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../models/milk_delivery.dart';
import '../../providers/auth_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/pause_provider.dart';
import '../payment/upi_qr_dialog.dart';

class MonthlyCalendarScreen extends ConsumerStatefulWidget {
  final String? customerId;

  const MonthlyCalendarScreen({super.key, this.customerId});

  @override
  ConsumerState<MonthlyCalendarScreen> createState() =>
      _MonthlyCalendarScreenState();
}

class _MonthlyCalendarScreenState extends ConsumerState<MonthlyCalendarScreen> {
  late DateTime _selectedMonth;
  late DateTime _selectedDate;
  String? _selectedCustomerId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedMonth = DateTime(now.year, now.month);
    _selectedDate = DateTime(now.year, now.month, now.day);
    _selectedCustomerId = widget.customerId;
  }

  @override
  void didUpdateWidget(covariant MonthlyCalendarScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.customerId != null && widget.customerId != _selectedCustomerId) {
      setState(() {
        _selectedCustomerId = widget.customerId;
      });
    }
  }

  void _prevMonth() {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month - 1);
      _selectedDate = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + 1);
      _selectedDate = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    final now = DateTime.now();
    final isCurrentMonth = _selectedMonth.year == now.year &&
        _selectedMonth.month == now.month;

    final profile = ref.watch(profileProvider).valueOrNull;
    final isAdminOrSeller = profile?.isAdmin == true || profile?.isSeller == true;
    final upiConfig = ref.watch(ownerUpiConfigProvider).valueOrNull ??
        (vpa: 'milkhub@upi', qrImageUrl: null);

    final allCustomersAsync = isAdminOrSeller ? ref.watch(allCustomersProvider) : null;
    final allCustomers = allCustomersAsync?.valueOrNull ?? <Customer>[];

    final currentCustomer = ref.watch(currentCustomerProvider).valueOrNull;

    if (!isAdminOrSeller) {
      if (_selectedCustomerId == null && currentCustomer != null) {
        _selectedCustomerId = currentCustomer.id;
      }
    } else {
      if (_selectedCustomerId == null && allCustomers.isNotEmpty) {
        _selectedCustomerId = allCustomers.first.id;
      }
    }

    final Customer? selectedCustomer = isAdminOrSeller
        ? (allCustomers.where((c) => c.id == _selectedCustomerId).firstOrNull ??
            (allCustomers.isNotEmpty ? allCustomers.first : null))
        : currentCustomer;

    final effectiveCustomerId = selectedCustomer?.id ?? _selectedCustomerId;

    final pauses = effectiveCustomerId != null
        ? (ref.watch(customerPausesProvider(effectiveCustomerId)).valueOrNull ?? [])
        : [];
    final bills = ref
            .watch(
              monthlyBillsProvider(
                BillQuery(month: _selectedMonth, status: 'all'),
              ),
            )
            .valueOrNull ??
        const <CustomerBill>[];
    final realBill = selectedCustomer != null
        ? bills.where((b) => b.customerId == selectedCustomer.id).firstOrNull
        : null;

    final billingRepo = ref.read(billingRepositoryProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              loc.monthlyMilkLogBilling,
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              selectedCustomer?.location ??
                  (selectedCustomer?.fullName != null
                      ? selectedCustomer!.fullName!
                      : 'No address provided'),
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        foregroundColor: AppTheme.textPrimary,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: effectiveCustomerId == null && !isAdminOrSeller
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.person_search_rounded,
                        size: 48, color: AppTheme.textSecondary),
                    const SizedBox(height: 16),
                    Text(
                      'Please select a customer to view their monthly calendar and billing.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.workSans(
                        fontSize: 15,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            )
          : FutureBuilder<List<MilkDelivery>>(
              key: ValueKey('$_selectedMonth-$effectiveCustomerId'),
              future: effectiveCustomerId != null
                  ? billingRepo.getDeliveries(
                      month: _selectedMonth,
                      customerId: effectiveCustomerId,
                    )
                  : Future.value([]),
              builder: (context, snapshot) {
                final deliveries = snapshot.data ?? [];

                // Map deliveries by date string: 'YYYY-MM-DD'
                final Map<String, List<MilkDelivery>> deliveryByDate = {};
                for (final d in deliveries) {
                  final key = d.deliveryDate.toIso8601String().split('T')[0];
                  deliveryByDate.putIfAbsent(key, () => []).add(d);
                }

                final daysInMonth =
                    DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0).day;
                final firstWeekday =
                    DateTime(_selectedMonth.year, _selectedMonth.month, 1).weekday;
                final leadingBlanks = (firstWeekday - 1) % 7;
                final totalCells = leadingBlanks + daysInMonth;

                // Aggregates for Statement
                double cowLiters = 0;
                double buffaloLiters = 0;
                double totalMonthAmount = 0;
                int activeDays = 0;
                int pausedDays = 0;

                for (int d = 1; d <= daysInMonth; d++) {
                  final dayDate =
                      DateTime(_selectedMonth.year, _selectedMonth.month, d);
                  final key = dayDate.toIso8601String().split('T')[0];
                  final dayDeliveries = deliveryByDate[key] ?? [];
                  final isPaused =
                      pauses.any((p) => p.isApproved && p.isActiveOn(dayDate));

                  if (isPaused) {
                    pausedDays++;
                  } else if (dayDeliveries.isNotEmpty) {
                    if (dayDeliveries.any((dl) => !dl.isSkipped)) {
                      activeDays++;
                    }
                    for (final dl in dayDeliveries) {
                      if (!dl.isSkipped) {
                        totalMonthAmount += dl.amount;
                        if (dl.milkType.toLowerCase() == 'buffalo') {
                          buffaloLiters += dl.totalLiters;
                        } else {
                          cowLiters += dl.totalLiters;
                        }
                      }
                    }
                  }
                }

                final rate = selectedCustomer?.ratePerLiter.toDouble() ?? 0.0;
                final effectivePending =
                    realBill?.pendingAmount.toDouble() ?? totalMonthAmount;
                final dueDateLabel = DateFormat('dd MMM').format(
                  DateTime(_selectedMonth.year, _selectedMonth.month + 1, 5),
                );

                return SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Admin/Seller Customer Selector Card
                      if (isAdminOrSeller)
                        _buildCustomerSelectorCard(allCustomers, selectedCustomer),

                      // 1. Month Switcher Bar
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              onPressed: _prevMonth,
                              icon: const Icon(Icons.chevron_left_rounded),
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.background,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  DateFormat('MMMM yyyy').format(_selectedMonth),
                                  style: GoogleFonts.workSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                if (isCurrentMonth) ...[
                                  const SizedBox(width: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryLight,
                                      borderRadius: BorderRadius.circular(9999),
                                    ),
                                    child: Text(
                                      'Current',
                                      style: GoogleFonts.workSans(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            IconButton(
                              onPressed: _nextMonth,
                              icon: const Icon(Icons.chevron_right_rounded),
                              style: IconButton.styleFrom(
                                backgroundColor: AppTheme.background,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1, color: AppTheme.border),

                      // 2. Legend Row Pills
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _legendPill(
                              'Cow (गाय)',
                              AppTheme.cowMilkBg,
                              AppTheme.cowMilk,
                            ),
                            const SizedBox(width: 8),
                            _legendPill(
                              'Buffalo (भैंस)',
                              AppTheme.buffaloMilkBg,
                              AppTheme.buffaloMilk,
                            ),
                            const SizedBox(width: 8),
                            _legendPill(
                              'Paused (दूध बंद)',
                              AppTheme.skippedBg,
                              AppTheme.paused,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),

                      // 3. Calendar Grid Container
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          children: [
                            // Weekday Headers
                            Row(
                              children: [
                                'M',
                                'T',
                                'W',
                                'T',
                                'F',
                                'S',
                                'S'
                              ].asMap().entries.map((entry) {
                                final idx = entry.key;
                                final label = entry.value;
                                final isSun = idx == 6;
                                return Expanded(
                                  child: Center(
                                    child: Text(
                                      label,
                                      style: GoogleFonts.workSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isSun
                                            ? AppTheme.primary
                                            : AppTheme.textSecondary,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 8),

                            // Grid Builder
                            GridView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                childAspectRatio: 1.1,
                                mainAxisSpacing: 6,
                                crossAxisSpacing: 6,
                              ),
                              itemCount: totalCells,
                              itemBuilder: (context, index) {
                                if (index < leadingBlanks) {
                                  return const SizedBox.shrink();
                                }
                                final day = index - leadingBlanks + 1;
                                final cellDate = DateTime(
                                    _selectedMonth.year, _selectedMonth.month, day);
                                final key =
                                    cellDate.toIso8601String().split('T')[0];
                                final dayDeliveries = deliveryByDate[key] ?? [];

                                // Check if paused
                                final isPaused = pauses.any((p) =>
                                    p.isApproved && p.isActiveOn(cellDate));

                                final isSelected = _selectedDate.year ==
                                        cellDate.year &&
                                    _selectedDate.month == cellDate.month &&
                                    _selectedDate.day == cellDate.day;

                                Color cellBg = AppTheme.background;
                                Color textColor = AppTheme.textSecondary;
                                BorderSide borderSide = BorderSide.none;

                                if (isPaused) {
                                  cellBg = AppTheme.skippedBg;
                                  textColor = AppTheme.paused;
                                } else if (dayDeliveries.isNotEmpty) {
                                  final hasBuffalo = dayDeliveries.any((d) =>
                                      d.milkType.toLowerCase() == 'buffalo');
                                  cellBg = hasBuffalo
                                      ? AppTheme.buffaloMilkBg
                                      : AppTheme.cowMilkBg;
                                  textColor = hasBuffalo
                                      ? AppTheme.buffaloMilk
                                      : AppTheme.cowMilk;
                                }

                                if (isSelected) {
                                  borderSide = const BorderSide(
                                      color: AppTheme.primary, width: 2);
                                }

                                return InkWell(
                                  onTap: () {
                                    setState(() => _selectedDate = cellDate);
                                  },
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: cellBg,
                                      borderRadius: BorderRadius.circular(10),
                                      border: borderSide == BorderSide.none
                                          ? null
                                          : Border.all(
                                              color: borderSide.color,
                                              width: borderSide.width,
                                            ),
                                    ),
                                    alignment: Alignment.center,
                                    child: Text(
                                      '$day',
                                      style: GoogleFonts.workSans(
                                        fontSize: 12,
                                        fontWeight: isSelected
                                            ? FontWeight.w800
                                            : FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 4. Selected Day Inspector Card
                      _buildDayInspectorCard(
                        context,
                        date: _selectedDate,
                        pauses: pauses,
                        deliveries: deliveryByDate[
                                _selectedDate.toIso8601String().split('T')[0]] ??
                            [],
                        customer: selectedCustomer,
                        rate: rate,
                        loc: loc,
                      ),
                      const SizedBox(height: 16),

                      // 5. Itemized Monthly Statement Breakdown
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loc.monthlyConsumptionStatement,
                              style: GoogleFonts.workSans(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 14),

                            if (activeDays == 0 && cowLiters == 0 && buffaloLiters == 0) ...[
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: AppTheme.background,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.info_outline,
                                        size: 18, color: AppTheme.textSecondary),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'No deliveries logged for this month yet (0.0 L • ₹0.00)',
                                        style: GoogleFonts.workSans(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            _statementRow(
                                'Base Rate (मूल दर)', '₹${rate.toStringAsFixed(0)} / L'),
                            const Divider(height: 14, color: AppTheme.divider),
                            _statementRow(
                              loc.totalActiveDays,
                              '$activeDays Days ($pausedDays Days Paused)',
                            ),
                            const Divider(height: 14, color: AppTheme.divider),
                            _statementRow(
                              'Delivered Cow Milk',
                              '${cowLiters.toStringAsFixed(1)} L',
                            ),
                            if (buffaloLiters > 0) ...[
                              const Divider(height: 14, color: AppTheme.divider),
                              _statementRow(
                                'Delivered Buffalo Milk',
                                '${buffaloLiters.toStringAsFixed(1)} L',
                              ),
                            ],
                            const Divider(height: 14, color: AppTheme.divider),
                            _statementRow(
                              'Delivery Surcharge',
                              '₹0.00 (Free)',
                              valueColor: AppTheme.delivered,
                            ),
                            const Divider(height: 16, color: AppTheme.divider),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      loc.outstandingDues,
                                      style: GoogleFonts.workSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    Text(
                                      'Due by $dueDateLabel • Invoice #MH-${_selectedMonth.year}${_selectedMonth.month.toString().padLeft(2, "0")}',
                                      style: GoogleFonts.workSans(
                                        fontSize: 11,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '₹${effectivePending.toStringAsFixed(2)}',
                                  style: GoogleFonts.workSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppTheme.primary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),

                            // Instant UPI CTA
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: ElevatedButton.icon(
                                onPressed: effectivePending <= 0
                                    ? null
                                    : () {
                                        final bill = realBill ??
                                            CustomerBill(
                                              id: 'bill-cal-${_selectedMonth.month}',
                                              customerId:
                                                  selectedCustomer?.id ?? '',
                                              sellerId:
                                                  selectedCustomer?.sellerId ??
                                                      '',
                                              billMonth: _selectedMonth,
                                              totalQuantityLiters:
                                                  cowLiters + buffaloLiters,
                                              totalAmount: totalMonthAmount,
                                              paidAmount: 0,
                                              pendingAmount: effectivePending,
                                              status: 'pending',
                                              customerName:
                                                  selectedCustomer?.fullName,
                                              sellerName:
                                                  selectedCustomer?.sellerName,
                                            );
                                        UpiQrDialog.show(
                                          context: context,
                                          bill: bill,
                                          sellerUpiId: upiConfig.vpa,
                                          customQrImageUrl:
                                              upiConfig.qrImageUrl,
                                          sellerName: bill.sellerName ??
                                              selectedCustomer?.sellerName ??
                                              'Milk HUB Dairy',
                                          customerName: bill.customerName ??
                                              selectedCustomer?.fullName,
                                          ratePerLiter: rate > 0 ? rate : null,
                                          onConfirmUpiReceived: null,
                                        );
                                      },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppTheme.primary,
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  elevation: 0,
                                ),
                                icon: const Icon(Icons.bolt, size: 20),
                                label: Text(
                                  loc.instantUpiPayment,
                                  style: GoogleFonts.workSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Center(
                              child: Text(
                                '100% Secure Instant Settlement • GPay, PhonePe, Paytm',
                                style: GoogleFonts.workSans(
                                  fontSize: 10,
                                  color: AppTheme.textMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Dock clearance
                      const SizedBox(height: 100),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCustomerSelectorCard(
    List<Customer> customers,
    Customer? selectedCustomer,
  ) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_pin_circle_rounded,
                  size: 18, color: AppTheme.primary),
              const SizedBox(width: 6),
              Text(
                '📍 Select Customer / ग्राहक चुनें',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (customers.isEmpty)
            Text(
              'No customers registered yet.',
              style: GoogleFonts.workSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            )
          else
            DropdownButtonFormField<String>(
              key: ValueKey(_selectedCustomerId),
              initialValue: customers.any((c) => c.id == _selectedCustomerId)
                  ? _selectedCustomerId
                  : customers.first.id,
              isExpanded: true,
              decoration: InputDecoration(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              ),
              items: customers.map((c) {
                final milkLabel =
                    c.milkType.toLowerCase() == 'buffalo' ? 'Buffalo' : 'Cow';
                final locStr = (c.location != null && c.location!.isNotEmpty)
                    ? c.location!
                    : 'No address';
                return DropdownMenuItem<String>(
                  value: c.id,
                  child: Text(
                    '${c.fullName ?? "Customer"} • $locStr • ${c.totalDailyLiters.toStringAsFixed(1)}L ($milkLabel)',
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.workSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                );
              }).toList(),
              onChanged: (val) {
                if (val != null) {
                  setState(() {
                    _selectedCustomerId = val;
                  });
                }
              },
            ),
        ],
      ),
    );
  }

  Widget _legendPill(String label, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(9999),
      ),
      child: Text(
        label,
        style: GoogleFonts.workSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildDayInspectorCard(
    BuildContext context, {
    required DateTime date,
    required List<dynamic> pauses,
    required List<MilkDelivery> deliveries,
    required Customer? customer,
    required double rate,
    required AppLocalizations loc,
  }) {
    final dateStr = DateFormat('EEE, dd MMM yyyy').format(date);
    final isPaused =
        pauses.any((p) => p.isApproved && p.isActiveOn(date));
    final hasDelivery = deliveries.isNotEmpty;
    final qty = customer?.totalDailyLiters ?? 0.0;
    final milkType = customer?.milkType ?? 'cow';
    final riderName = customer?.sellerName ?? 'Not assigned';
    final isUpcoming = date.isAfter(DateTime.now());

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Selected: $dateStr',
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isPaused
                      ? AppTheme.skippedBg
                      : (hasDelivery
                          ? AppTheme.deliveredBg
                          : (isUpcoming
                              ? const Color(0xFFFEF3C7)
                              : AppTheme.background)),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  isPaused
                      ? 'Paused'
                      : (hasDelivery
                          ? 'Delivered'
                          : (isUpcoming ? 'Upcoming' : 'No Delivery')),
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isPaused
                        ? AppTheme.paused
                        : (hasDelivery
                            ? AppTheme.delivered
                            : (isUpcoming ? AppTheme.amber : AppTheme.textSecondary)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (isPaused)
            Text(
              'दूध बंद (Vacation Stop Active): कोई वितरण नहीं किया गया। बिल ₹0.00।',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.paused,
                fontWeight: FontWeight.w600,
              ),
            )
          else if (hasDelivery) ...[
            Text(
              '${deliveries.fold(0.0, (s, d) => s + d.totalLiters).toStringAsFixed(1)}L Farm Fresh ${deliveries.first.milkType.toLowerCase() == "buffalo" ? "Buffalo" : "Cow"} Milk • Delivered by $riderName',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₹${deliveries.fold(0.0, (s, d) => s + d.amount).toStringAsFixed(2)} • Standard Quality',
              style: GoogleFonts.workSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ] else if (isUpcoming) ...[
            Text(
              '${qty.toStringAsFixed(1)}L Farm Fresh ${milkType == "buffalo" ? "Buffalo" : "Cow"} Milk • Scheduled delivery',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₹${(qty * rate).toStringAsFixed(2)} • Estimated',
              style: GoogleFonts.workSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
          ] else ...[
            Text(
              'No delivery recorded for this date.',
              style: GoogleFonts.workSans(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₹0.00 • 0.0 L',
              style: GoogleFonts.workSans(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statementRow(String title, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: GoogleFonts.workSans(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.workSans(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: valueColor ?? AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
