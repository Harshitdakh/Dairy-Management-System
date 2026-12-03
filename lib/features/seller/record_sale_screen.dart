import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/customer.dart';
import '../../models/seller.dart';
import '../../providers/auth_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/notification_provider.dart';
import '../../providers/seller_provider.dart';

class RecordSaleScreen extends ConsumerStatefulWidget {
  final String customerId;
  final String customerName;
  final String milkType;
  final double ratePerLiter;
  final String? sellerId;
  final int? initialLiters;
  final int? initialMl;
  final String? initialShift;

  const RecordSaleScreen({
    super.key,
    required this.customerId,
    required this.customerName,
    required this.milkType,
    required this.ratePerLiter,
    this.sellerId,
    this.initialLiters,
    this.initialMl,
    this.initialShift,
  });

  @override
  ConsumerState<RecordSaleScreen> createState() => _RecordSaleScreenState();
}

class _RecordSaleScreenState extends ConsumerState<RecordSaleScreen> {
  final _litersController = TextEditingController(text: '1');
  final _mlController = TextEditingController(text: '0');
  final _rateController = TextEditingController();
  final _notesController = TextEditingController();

  bool _isLoading = false;
  bool _didBackfillCustomer = false;
  bool _userEditedMilkType = false;
  bool _userEditedRate = false;
  bool _userEditedShift = false;
  bool _userEditedQuantity = false;

  String _deliveryStatus = 'delivered';
  late String _shift;
  late String _milkType;
  String _paymentMode = 'khata'; // 'khata' | 'cash' | 'upi'

  String? _selectedCustomerId;
  String _selectedCustomerName = '';
  String? _selectedCustomerSellerId;

  static const List<double> _presetLiters = [0.5, 1.0, 1.5, 2.0, 5.0];

  String _normalizeMilkType(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'buffalo') return 'buffalo';
    if (lower == 'mixed') return 'mixed';
    return 'cow';
  }

  String _formatRate(double rate) {
    if (rate <= 0) return '0';
    return rate == rate.roundToDouble()
        ? rate.toStringAsFixed(0)
        : rate.toStringAsFixed(2);
  }

  int get _liters =>
      (MilkUtils.tryParseInt(_litersController.text) ?? 0).clamp(0, 999);

  int get _ml =>
      (MilkUtils.tryParseInt(_mlController.text) ?? 0).clamp(0, 999);

  double get _effectiveRate {
    final parsed = MilkUtils.tryParseDouble(_rateController.text);
    if (parsed != null && parsed >= 0) return parsed;
    return widget.ratePerLiter > 0 ? widget.ratePerLiter : 0.0;
  }

  double get _totalAmount {
    if (_deliveryStatus != 'delivered') return 0.0;
    return MilkUtils.calculateAmount(_liters, _ml, _effectiveRate);
  }

  String get _effectiveCustomerId {
    if (widget.customerId.isNotEmpty) return widget.customerId;
    return _selectedCustomerId ?? '';
  }

  @override
  void initState() {
    super.initState();
    final initShift = widget.initialShift?.trim().toLowerCase();
    _shift = (initShift == 'morning' || initShift == 'evening')
        ? initShift!
        : (DateTime.now().hour < 14 ? 'morning' : 'evening');
    _milkType = _normalizeMilkType(widget.milkType);
    if (widget.initialLiters != null) {
      _litersController.text = widget.initialLiters!.clamp(0, 999).toString();
    }
    if (widget.initialMl != null) {
      _mlController.text = widget.initialMl!.clamp(0, 999).toString();
    }
    if (widget.customerId.isNotEmpty) {
      _selectedCustomerId = widget.customerId;
      _selectedCustomerName = widget.customerName;
    }
    if (widget.ratePerLiter > 0) {
      _rateController.text = _formatRate(widget.ratePerLiter);
    }

    _litersController.addListener(() {
      if (mounted) setState(() {});
    });
    _mlController.addListener(() {
      if (mounted) setState(() {});
    });
    _rateController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _litersController.dispose();
    _mlController.dispose();
    _rateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _adjustLiters(int delta) {
    _userEditedQuantity = true;
    final next = (_liters + delta).clamp(0, 50);
    _litersController.text = next.toString();
  }

  void _adjustMl(int delta) {
    _userEditedQuantity = true;
    final next = (_ml + delta).clamp(0, 999);
    _mlController.text = next.toString();
  }

  void _applyPreset(double litersDecimal) {
    _userEditedQuantity = true;
    final parts = MilkUtils.fromDecimal(litersDecimal);
    _litersController.text = parts.liters.toString();
    _mlController.text = parts.ml.toString();
  }

  void _selectCustomer(Customer customer) {
    setState(() {
      _selectedCustomerId = customer.id;
      _selectedCustomerName = customer.fullName ?? 'Customer';
      _selectedCustomerSellerId = customer.sellerId;
      _milkType = _normalizeMilkType(customer.milkType);
      _rateController.text = _formatRate(customer.ratePerLiter.toDouble());
      if (widget.initialLiters == null &&
          widget.initialMl == null &&
          !_userEditedQuantity &&
          (customer.dailyQuantityLiters > 0 || customer.dailyQuantityMl > 0)) {
        _litersController.text = customer.dailyQuantityLiters.toString();
        _mlController.text = customer.dailyQuantityMl.toString();
      }
      if (widget.initialShift == null &&
          !_userEditedShift &&
          (customer.deliveryShift == 'morning' ||
              customer.deliveryShift == 'evening')) {
        _shift = customer.deliveryShift;
      }
    });
  }

  void _backfillFromCustomerIfNeeded(Customer? customer) {
    if (customer == null || _didBackfillCustomer) return;
    _didBackfillCustomer = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        if (_selectedCustomerName.trim().isEmpty ||
            _selectedCustomerName == 'Customer') {
          _selectedCustomerName = customer.fullName ?? 'Customer';
        }
        if ((_selectedCustomerSellerId ?? '').isEmpty &&
            (customer.sellerId ?? '').isNotEmpty) {
          _selectedCustomerSellerId = customer.sellerId;
        }
        if (!_userEditedMilkType && customer.milkType.trim().isNotEmpty) {
          _milkType = _normalizeMilkType(customer.milkType);
        }
        if (!_userEditedRate &&
            (MilkUtils.tryParseDouble(_rateController.text) ?? 0) <= 0 &&
            customer.ratePerLiter > 0) {
          _rateController.text = _formatRate(customer.ratePerLiter.toDouble());
        }
        if (widget.initialLiters == null &&
            widget.initialMl == null &&
            !_userEditedQuantity &&
            (customer.dailyQuantityLiters > 0 ||
                customer.dailyQuantityMl > 0)) {
          _litersController.text = customer.dailyQuantityLiters.toString();
          _mlController.text = customer.dailyQuantityMl.toString();
        }
        if (widget.initialShift == null &&
            !_userEditedShift &&
            (customer.deliveryShift == 'morning' ||
                customer.deliveryShift == 'evening')) {
          _shift = customer.deliveryShift;
        }
      });
    });
  }

  Future<String?> _resolveEffectiveSellerId() async {
    final explicit = widget.sellerId?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;

    try {
      final seller = await ref.read(currentSellerProvider.future);
      if (seller != null && seller.id.trim().isNotEmpty) {
        return seller.id.trim();
      }
    } catch (_) {}

    try {
      final ownerId = await ref.read(ownerSellerIdProvider.future);
      if (ownerId != null && ownerId.trim().isNotEmpty) {
        return ownerId.trim();
      }
    } catch (_) {}

    final customerSeller = _selectedCustomerSellerId?.trim();
    if (customerSeller != null && customerSeller.isNotEmpty) {
      return customerSeller;
    }

    return null;
  }

  Future<void> _handleRecord() async {
    final effectiveCustomerId = _effectiveCustomerId.trim();
    if (effectiveCustomerId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer first')),
      );
      return;
    }

    final liters = _liters;
    final ml = _ml;
    if (_deliveryStatus == 'delivered' && liters <= 0 && ml <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid quantity')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final effectiveSellerId = await _resolveEffectiveSellerId();
      if (effectiveSellerId == null || effectiveSellerId.isEmpty) {
        throw Exception('Seller not found');
      }

      final notesText = _notesController.text.trim();
      final notes = notesText.isEmpty ? null : notesText;
      final now = DateTime.now();
      final totalAmount = _totalAmount;

      if (_deliveryStatus == 'delivered') {
        final dateStr = now.toIso8601String().split('T')[0];
        try {
          await Supabase.instance.client
              .from('milk_deliveries')
              .delete()
              .eq('customer_id', effectiveCustomerId)
              .eq('delivery_date', dateStr)
              .eq('status', 'skipped');
        } catch (_) {}

        final milkRepo = ref.read(milkRepositoryProvider);
        await milkRepo.recordSale(
          sellerId: effectiveSellerId,
          customerId: effectiveCustomerId,
          milkType: _milkType,
          quantityLiters: liters,
          quantityMl: ml,
          totalAmount: totalAmount,
          saleDate: now,
          shift: _shift,
          notes: notes,
        );

        if ((_paymentMode == 'cash' || _paymentMode == 'upi') &&
            totalAmount > 0) {
          final billingRepo = ref.read(billingRepositoryProvider);
          await billingRepo.recordCollection(
            customerId: effectiveCustomerId,
            sellerId: effectiveSellerId,
            amountPaid: totalAmount,
            billMonth: now,
            paymentMode: _paymentMode,
            notes: notes ?? 'Spot ${_paymentMode.toUpperCase()} payment',
          );
        }
      } else {
        final billingRepo = ref.read(billingRepositoryProvider);
        await billingRepo.recordSkippedDelivery(
          customerId: effectiveCustomerId,
          sellerId: effectiveSellerId,
          milkType: _milkType,
          date: now,
          shift: _shift,
          notes: notes,
        );
      }

      if (mounted) {
        ref.invalidate(todayVolumeProvider);
        ref.invalidate(todayRevenueProvider);
        ref.invalidate(todayIntakeProvider);
        ref.invalidate(todayDeliveredProvider);
        ref.invalidate(dailyReconciliationProvider);
        ref.invalidate(allSalesProvider);
        ref.invalidate(collectionSummaryProvider);
        ref.invalidate(collectionsProvider);
        ref.invalidate(monthlyBillsProvider);
        ref.invalidate(salesByCustomerProvider(effectiveCustomerId));
        ref.invalidate(customerBillsProvider(effectiveCustomerId));
        ref.invalidate(customerCollectionsProvider(effectiveCustomerId));
        ref.invalidate(customerDeliveriesProvider);
        ref.invalidate(notificationsProvider);
        ref.invalidate(sellerTodaySoldProvider(effectiveSellerId));
        ref.invalidate(sellerDeliveredProvider(effectiveSellerId));
        ref.invalidate(sellerDailyReconciliationProvider(effectiveSellerId));
        ref.invalidate(salesBySellerProvider(effectiveSellerId));
        ref.invalidate(sellerBillsProvider(effectiveSellerId));
        ref.invalidate(sellerCollectionsProvider(effectiveSellerId));
        ref.invalidate(currentSellerProvider);
        ref.invalidate(allSellersProvider);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _deliveryStatus == 'delivered'
                  ? 'Delivery recorded successfully!'
                  : 'Delivery marked as skipped',
            ),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );

        try {
          context.pop(true);
        } catch (_) {
          if (mounted) Navigator.of(context).maybePop(true);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.toString()),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final sellerAsync = ref.watch(currentSellerProvider);
    final seller = sellerAsync.valueOrNull;

    if (widget.customerId.isNotEmpty) {
      final customerAsync = ref.watch(customerByIdProvider(widget.customerId));
      _backfillFromCustomerIfNeeded(customerAsync.valueOrNull);
    }

    AsyncValue<List<Customer>>? buyerCustomersAsync;
    if (widget.customerId.isEmpty) {
      final isAdmin = profile?.isAdmin == true;
      if (isAdmin) {
        buyerCustomersAsync = ref.watch(allCustomersProvider);
      } else if (seller != null) {
        final sellerCustomers = ref.watch(customersBySellerProvider(seller.id));
        if (sellerCustomers.hasValue && sellerCustomers.value!.isEmpty) {
          buyerCustomersAsync = ref.watch(allCustomersProvider);
        } else {
          buyerCustomersAsync = sellerCustomers;
        }
      } else if (!sellerAsync.isLoading) {
        buyerCustomersAsync = ref.watch(allCustomersProvider);
      }
    }

    final noBuyersAvailable = widget.customerId.isEmpty &&
        buyerCustomersAsync != null &&
        buyerCustomersAsync.hasValue &&
        buyerCustomersAsync.value!.isEmpty;

    final canSubmit = !_isLoading &&
        _effectiveCustomerId.isNotEmpty &&
        !noBuyersAvailable;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppTheme.textPrimary,
          onPressed: () {
            try {
              context.pop();
            } catch (_) {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(
          widget.customerId.isEmpty ? 'Quick Spot Sale' : 'Record Delivery Sale',
          style: GoogleFonts.workSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Live Van Stock Strip (only when seller != null)
              if (seller != null) ...[
                _buildLiveVanStockStrip(seller),
                const SizedBox(height: 16),
              ],

              // 2. Customer Header Card OR Buyer Dropdown Selector
              if (widget.customerId.isNotEmpty)
                _buildCustomerHeaderCard()
              else
                _buildBuyerSelectorCard(
                  buyerCustomersAsync: buyerCustomersAsync,
                  isSellerLoading: sellerAsync.isLoading,
                ),
              const SizedBox(height: 18),

              // 3. Delivery Status & Shift Pills
              _buildSectionLabel('DELIVERY STATUS & SHIFT'),
              const SizedBox(height: 8),
              _buildStatusAndShiftSection(),
              const SizedBox(height: 18),

              // 4. Milk Variety Bento SKU Cards + Editable Rate
              _buildSectionLabel('MILK VARIETY & RATE'),
              const SizedBox(height: 8),
              _buildMilkVarietyAndRateCard(),
              const SizedBox(height: 18),

              if (_deliveryStatus == 'delivered') ...[
                // 5. Dispense Quantity Card
                _buildSectionLabel('DISPENSE QUANTITY'),
                const SizedBox(height: 8),
                _buildQuantityCard(),
                const SizedBox(height: 18),

                // 6. Payment Mode Bento
                _buildSectionLabel('PAYMENT MODE'),
                const SizedBox(height: 8),
                _buildPaymentModeBento(),
                const SizedBox(height: 18),
              ],

              // 7. Notes + Spot Invoice Summary + Primary CTA
              _buildSectionLabel('NOTES (OPTIONAL)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesController,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText:
                      'e.g. Extra milk requested in morning, bottle returned',
                ),
              ),
              const SizedBox(height: 18),

              _buildInvoiceSummaryCard(),
              const SizedBox(height: 22),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: canSubmit ? _handleRecord : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppTheme.divider,
                    disabledForegroundColor: AppTheme.textMuted,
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
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              _deliveryStatus == 'delivered'
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _deliveryStatus == 'delivered'
                                    ? 'Confirm Delivery (सुरक्षित करें)'
                                    : 'Save as Skipped (छोड़ें)',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.workSans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.workSans(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: AppTheme.textSecondary,
      ),
    );
  }

  Widget _buildLiveVanStockStrip(Seller seller) {
    final todaySoldAsync = ref.watch(sellerTodaySoldProvider(seller.id));
    final todaySold = todaySoldAsync.valueOrNull ?? 0.0;
    final remainingText = MilkUtils.formatQuantity(
      seller.assignedMilkLiters,
      seller.assignedMilkMl,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppTheme.charcoal,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.borderDark),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.water_drop_rounded,
              color: AppTheme.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TODAY'S STOCK • ${seller.routeName}",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: AppTheme.textMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$remainingText left  •  ${todaySold.toStringAsFixed(1)} L sold',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurfaceDark,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerHeaderCard() {
    final displayName = _selectedCustomerName.trim().isNotEmpty
        ? _selectedCustomerName.trim()
        : (widget.customerName.trim().isNotEmpty
            ? widget.customerName.trim()
            : 'Customer');
    final initial = displayName[0].toUpperCase();
    final milkColor = _milkType == 'buffalo'
        ? AppTheme.buffaloMilk
        : _milkType == 'mixed'
            ? AppTheme.primary
            : AppTheme.cowMilk;
    final milkBg = _milkType == 'buffalo'
        ? AppTheme.buffaloMilkBg
        : _milkType == 'mixed'
            ? AppTheme.primaryLight
            : AppTheme.cowMilkBg;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: milkBg,
            child: Text(
              initial,
              style: GoogleFonts.workSans(
                fontWeight: FontWeight.w800,
                color: milkColor,
                fontSize: 19,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: milkBg,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _milkType.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: milkColor,
                        ),
                      ),
                    ),
                    Text(
                      'Rate: ₹${_formatRate(_effectiveRate)}/L',
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBuyerSelectorCard({
    required AsyncValue<List<Customer>>? buyerCustomersAsync,
    required bool isSellerLoading,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel('SELECT BUYER / CUSTOMER'),
          const SizedBox(height: 10),
          if (buyerCustomersAsync == null ||
              (buyerCustomersAsync.isLoading && isSellerLoading))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Center(child: CircularProgressIndicator()),
            )
          else
            buyerCustomersAsync.when(
              data: (customers) {
                if (customers.isEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.warning.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppTheme.amber,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'No customers available for sale entry. Please add or assign a customer first.',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final validSelectedId =
                    customers.any((c) => c.id == _selectedCustomerId)
                        ? _selectedCustomerId
                        : null;

                return DropdownButtonFormField<String>(
                  initialValue: validSelectedId,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: 'Choose customer',
                    prefixIcon: const Icon(
                      Icons.person_search_rounded,
                      color: AppTheme.primary,
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  items: customers.map((customer) {
                    final name = customer.fullName ?? 'Customer';
                    final typeLabel = customer.milkType.toUpperCase();
                    final rateLabel =
                        _formatRate(customer.ratePerLiter.toDouble());
                    return DropdownMenuItem<String>(
                      value: customer.id,
                      child: Text(
                        '$name • $typeLabel ₹$rateLabel/L',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.workSans(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val == null) return;
                    final chosen = customers.firstWhere((c) => c.id == val);
                    _selectCustomer(chosen);
                  },
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Text(
                'Unable to load customers: $e',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  color: AppTheme.error,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusAndShiftSection() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _PillToggleCard(
                icon: Icons.check_circle_rounded,
                label: 'Delivered',
                isSelected: _deliveryStatus == 'delivered',
                activeColor: AppTheme.delivered,
                activeBg: AppTheme.deliveredBg,
                onTap: () => setState(() => _deliveryStatus = 'delivered'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PillToggleCard(
                icon: Icons.cancel_rounded,
                label: 'Skipped',
                isSelected: _deliveryStatus == 'skipped',
                activeColor: AppTheme.error,
                activeBg: AppTheme.skippedBg,
                onTap: () => setState(() => _deliveryStatus = 'skipped'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _PillToggleCard(
                icon: Icons.wb_sunny_outlined,
                label: 'Morning',
                isSelected: _shift == 'morning',
                activeColor: AppTheme.amber,
                activeBg: AppTheme.cowMilkBg,
                onTap: () => setState(() {
                  _userEditedShift = true;
                  _shift = 'morning';
                }),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _PillToggleCard(
                icon: Icons.nights_stay_outlined,
                label: 'Evening',
                isSelected: _shift == 'evening',
                activeColor: AppTheme.cyan,
                activeBg: AppTheme.buffaloMilkBg,
                onTap: () => setState(() {
                  _userEditedShift = true;
                  _shift = 'evening';
                }),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMilkVarietyAndRateCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _SkuChip(
                  label: 'Cow',
                  icon: Icons.water_drop_rounded,
                  isSelected: _milkType == 'cow',
                  color: AppTheme.cowMilk,
                  bgColor: AppTheme.cowMilkBg,
                  onTap: () => setState(() {
                    _userEditedMilkType = true;
                    _milkType = 'cow';
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SkuChip(
                  label: 'Buffalo',
                  icon: Icons.water_drop_rounded,
                  isSelected: _milkType == 'buffalo',
                  color: AppTheme.buffaloMilk,
                  bgColor: AppTheme.buffaloMilkBg,
                  onTap: () => setState(() {
                    _userEditedMilkType = true;
                    _milkType = 'buffalo';
                  }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _SkuChip(
                  label: 'Mixed',
                  icon: Icons.opacity_rounded,
                  isSelected: _milkType == 'mixed',
                  color: AppTheme.primary,
                  bgColor: AppTheme.primaryLight,
                  onTap: () => setState(() {
                    _userEditedMilkType = true;
                    _milkType = 'mixed';
                  }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _rateController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _userEditedRate = true,
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
            decoration: const InputDecoration(
              labelText: 'Rate (₹/L)',
              prefixIcon: Icon(Icons.currency_rupee_rounded, size: 19),
              suffixText: '₹/L',
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuantityCard() {
    final currentDecimal = MilkUtils.toDecimal(_liters, _ml);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presetLiters.map((preset) {
              final isMatch = (currentDecimal - preset).abs() < 0.001;
              return ChoiceChip(
                label: Text(
                  '${preset.toStringAsFixed(1)} L',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isMatch ? AppTheme.primary : AppTheme.textPrimary,
                  ),
                ),
                selected: isMatch,
                selectedColor: AppTheme.primaryLight,
                backgroundColor: AppTheme.background,
                side: BorderSide(
                  color: isMatch ? AppTheme.primary : AppTheme.border,
                ),
                onSelected: (_) => _applyPreset(preset),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),

          // Liters stepper row (stacked vertically so inputs never squeeze on 360px)
          _StepperRow(
            label: 'Liters (L)',
            controller: _litersController,
            suffixText: 'L',
            decrementLabel: '-1 L',
            incrementLabel: '+1 L',
            onDecrement: () => _adjustLiters(-1),
            onIncrement: () => _adjustLiters(1),
          ),
          const SizedBox(height: 12),

          // Milliliters stepper row
          _StepperRow(
            label: 'Milliliters (ml)',
            controller: _mlController,
            suffixText: 'ml',
            decrementLabel: '-250 ml',
            incrementLabel: '+250 ml',
            onDecrement: () => _adjustMl(-250),
            onIncrement: () => _adjustMl(250),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentModeBento() {
    return Row(
      children: [
        Expanded(
          child: _PaymentModeTile(
            icon: Icons.menu_book_rounded,
            label: 'Add to Khata',
            isSelected: _paymentMode == 'khata',
            onTap: () => setState(() => _paymentMode = 'khata'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PaymentModeTile(
            icon: Icons.payments_rounded,
            label: 'Cash',
            isSelected: _paymentMode == 'cash',
            onTap: () => setState(() => _paymentMode = 'cash'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _PaymentModeTile(
            icon: Icons.qr_code_2_rounded,
            label: 'UPI',
            isSelected: _paymentMode == 'upi',
            onTap: () => setState(() => _paymentMode = 'upi'),
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceSummaryCard() {
    final volumeStr = _deliveryStatus == 'delivered'
        ? MilkUtils.formatQuantity(_liters, _ml)
        : '0 L';
    final rateStr = '₹${_formatRate(_effectiveRate)}/L';

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Volume',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  volumeStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rate',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  rateStr,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1, color: AppTheme.border),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Payable Amount',
                      style: GoogleFonts.workSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    Text(
                      _deliveryStatus == 'delivered'
                          ? (_paymentMode == 'khata'
                              ? 'Added to monthly Khata'
                              : 'Spot ${_paymentMode.toUpperCase()} settlement')
                          : 'Zero billing for skipped drop',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        color: AppTheme.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '₹${_totalAmount.toStringAsFixed(2)}',
                  style: GoogleFonts.workSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: _deliveryStatus == 'delivered'
                        ? AppTheme.primary
                        : AppTheme.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillToggleCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final Color activeColor;
  final Color activeBg;
  final VoidCallback onTap;

  const _PillToggleCard({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.activeColor,
    required this.activeBg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? activeColor : AppTheme.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? activeColor : AppTheme.textMuted,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.workSans(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? activeColor : AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SkuChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isSelected;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  const _SkuChip({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? bgColor : AppTheme.background,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? color : AppTheme.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color: isSelected ? color : AppTheme.textMuted,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? color : AppTheme.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperRow extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String suffixText;
  final String decrementLabel;
  final String incrementLabel;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;

  const _StepperRow({
    required this.label,
    required this.controller,
    required this.suffixText,
    required this.decrementLabel,
    required this.incrementLabel,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            OutlinedButton(
              onPressed: onDecrement,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 46),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                decrementLabel,
                style: GoogleFonts.workSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextFormField(
                controller: controller,
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                style: GoogleFonts.workSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textPrimary,
                ),
                decoration: InputDecoration(
                  suffixText: suffixText,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            OutlinedButton(
              onPressed: onIncrement,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(64, 46),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                foregroundColor: AppTheme.primary,
                side: const BorderSide(color: AppTheme.border),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                incrementLabel,
                style: GoogleFonts.workSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PaymentModeTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaymentModeTile({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryLight : AppTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 20,
              color: isSelected ? AppTheme.primary : AppTheme.textMuted,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: GoogleFonts.workSans(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppTheme.primary : AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
