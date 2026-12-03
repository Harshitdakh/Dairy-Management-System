import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../models/collection_entry.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../providers/auth_provider.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/seller_provider.dart';
import '../../services/upi_payment_service.dart';
import '../../services/whatsapp_share_service.dart';
import '../payment/doorstep_cash_dialog.dart';
import '../payment/upi_qr_dialog.dart';

class CollectionsScreen extends ConsumerStatefulWidget {
  const CollectionsScreen({super.key});

  @override
  ConsumerState<CollectionsScreen> createState() => _CollectionsScreenState();
}

class _CollectionsScreenState extends ConsumerState<CollectionsScreen> {
  final _searchController = TextEditingController();
  DateTime _selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month);
  String _selectedStatus = 'all';
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _prevMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
  }

  void _invalidateMonthProviders() {
    ref.invalidate(collectionSummaryProvider(_selectedMonth));
    ref.invalidate(collectionsProvider(_selectedMonth));
    ref.invalidate(
      monthlyBillsProvider(BillQuery(month: _selectedMonth, status: 'all')),
    );
  }

  Customer _findOrSynthesizeCustomer(
    CustomerBill bill,
    List<Customer> customers,
  ) {
    for (final c in customers) {
      if (c.id == bill.customerId) return c;
    }
    return Customer(
      id: bill.customerId,
      userId: '',
      sellerId: bill.sellerId.isNotEmpty ? bill.sellerId : null,
      fullName: bill.customerName ?? 'Customer',
      sellerName: bill.sellerName,
    );
  }

  Future<void> _openCashDialog(
    CustomerBill bill,
    List<Customer> customers,
  ) async {
    final customer = _findOrSynthesizeCustomer(bill, customers);
    final recorded = await DoorstepCashDialog.show(
      context: context,
      bill: bill,
      customer: customer,
      onCollectionRecorded: _invalidateMonthProviders,
    );
    if (recorded == true) {
      _invalidateMonthProviders();
    }
  }

  Future<void> _openUpiQrDialog(
    CustomerBill bill,
    List<Customer> customers,
    OwnerUpiConfig upiConfig,
  ) async {
    final customer = _findOrSynthesizeCustomer(bill, customers);
    await UpiQrDialog.show(
      context: context,
      bill: bill,
      sellerUpiId: upiConfig.vpa,
      customQrImageUrl: upiConfig.qrImageUrl,
      sellerName: bill.sellerName ?? customer.sellerName ?? 'Milk HUB Dairy',
      customerName: bill.customerName ?? customer.fullName,
      ratePerLiter: customer.ratePerLiter > 0
          ? customer.ratePerLiter.toDouble()
          : null,
      onConfirmUpiReceived: (utrRef) async {
        final sellerId = await resolveEffectiveSellerId(
          billSellerId: bill.sellerId,
          customerSellerId: customer.sellerId,
          getOwnerSellerId: () => ref.read(ownerSellerIdProvider.future),
          getAllSellers: () => ref.read(allSellersProvider.future),
        );
        if (sellerId == null || sellerId.isEmpty) {
          throw StateError('Seller ID could not be resolved');
        }
        final pending = bill.pendingAmount.toDouble();
        if (pending <= 0) return;

        await ref.read(billingRepositoryProvider).recordCollection(
              customerId: bill.customerId,
              sellerId: sellerId,
              amountPaid: pending,
              billMonth: bill.billMonth,
              paymentMode: 'upi',
              notes: utrRef != null && utrRef.isNotEmpty
                  ? 'UPI payment received (UTR: $utrRef)'
                  : 'UPI payment received (UPI मिला)',
            );

        _invalidateMonthProviders();
        ref.invalidate(customerBillsProvider(bill.customerId));
        ref.invalidate(customerCollectionsProvider(bill.customerId));
        ref.invalidate(sellerBillsProvider(sellerId));
        ref.invalidate(sellerCollectionsProvider(sellerId));

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppTheme.success,
              behavior: SnackBarBehavior.floating,
              content: Text(
                '₹${UpiPaymentService.formatAmount(pending)} UPI recorded',
                style: GoogleFonts.workSans(color: Colors.white),
              ),
            ),
          );
        }
      },
    );
  }

  Future<void> _shareWhatsappBill(
    CustomerBill bill,
    List<Customer> customers,
    OwnerUpiConfig upiConfig,
  ) async {
    final customer = _findOrSynthesizeCustomer(bill, customers);
    final phone = customer.phone?.trim() ?? '';
    if (phone.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Customer phone number is not available'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final isHindi = ref.read(localeProvider).languageCode == 'hi';
    final invoice = WhatsappShareService.formatDairyInvoice(
      dairyName: bill.sellerName ?? customer.sellerName ?? 'Milk HUB Dairy',
      customerName: bill.customerName ?? customer.fullName ?? 'Customer',
      monthYear: DateFormat('MMMM yyyy').format(bill.billMonth),
      totalLiters: bill.totalQuantityLiters.toDouble(),
      milkType: customer.milkType,
      totalAmount: bill.totalAmount.toDouble(),
      paidAmount: bill.paidAmount.toDouble(),
      pendingAmount: bill.pendingAmount.toDouble(),
      upiId: upiConfig.vpa,
      isHindi: isHindi,
    );

    try {
      await WhatsappShareService.shareInvoiceOnWhatsapp(
        phone: phone,
        invoiceText: invoice,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unable to open WhatsApp: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    }
  }

  Future<void> _openRecordCollectionModal(
    List<Customer> customers,
    List<CustomerBill> bills,
  ) async {
    await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RecordCollectionSheet(
        customers: customers,
        bills: bills,
        selectedMonth: _selectedMonth,
        onSaved: _invalidateMonthProviders,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final isCollector =
        profile != null && (profile.isAdmin || profile.isSeller);
    final summaryAsync = ref.watch(collectionSummaryProvider(_selectedMonth));
    final collectionsAsync = ref.watch(collectionsProvider(_selectedMonth));
    final query = BillQuery(month: _selectedMonth, status: 'all');
    final billsAsync = ref.watch(monthlyBillsProvider(query));
    final upiConfig = ref.watch(ownerUpiConfigProvider).valueOrNull ??
        (vpa: 'milkhub@upi', qrImageUrl: null);

    final customers = ref.watch(allCustomersProvider).valueOrNull ??
        const <Customer>[];
    final allBills = billsAsync.valueOrNull ?? const <CustomerBill>[];

    final filteredBills = allBills.where((bill) {
      if (_selectedStatus != 'all' && bill.status != _selectedStatus) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final name = (bill.customerName ?? '').toLowerCase();
        if (!name.contains(_searchQuery)) return false;
      }
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Payment & Collections',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'वसूली एवं भुगतान केंद्र',
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (isCollector)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.icon(
                onPressed: () =>
                    _openRecordCollectionModal(customers, allBills),
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Record'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.primary,
                  foregroundColor: Colors.white,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _invalidateMonthProviders();
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            // Month Switcher
            _buildMonthSwitcher(),
            const SizedBox(height: 12),

            // Summary Bento Card
            summaryAsync.when(
              data: (summary) => _buildSummaryBento(summary),
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Failed to load summary: $e'),
            ),
            const SizedBox(height: 14),

            if (isCollector) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () =>
                      _openRecordCollectionModal(customers, allBills),
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                  label: Text(
                    '+ Record Custom / Advance Collection',
                    style: GoogleFonts.workSans(fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.primary,
                    side: BorderSide(
                        color: AppTheme.primary.withValues(alpha: 0.4)),
                    backgroundColor: AppTheme.primaryLight,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
            ],

            // Search & Status Filter Pills
            _buildSearchAndStatusFilters(),
            const SizedBox(height: 16),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Customer Bills (${filteredBills.length})',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.workSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  DateFormat('MMM yyyy').format(_selectedMonth),
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            billsAsync.when(
              data: (_) {
                if (filteredBills.isEmpty) {
                  return _empty('No matching monthly bills found');
                }
                return Column(
                  children: filteredBills
                      .map(
                        (bill) => _buildBillCard(
                          bill: bill,
                          isCollector: isCollector,
                          customers: customers,
                          upiConfig: upiConfig,
                        ),
                      )
                      .toList(),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Failed to load bills: $e'),
            ),

            const SizedBox(height: 20),
            Text(
              'Payment History',
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),

            collectionsAsync.when(
              data: (rows) {
                if (rows.isEmpty) {
                  return _empty('No collections recorded this month');
                }
                return Column(
                  children: rows.map((row) => _buildHistoryCard(row)).toList(),
                );
              },
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('Failed to load history: $e'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthSwitcher() {
    final now = DateTime.now();
    final isCurrentMonth =
        _selectedMonth.year == now.year && _selectedMonth.month == now.month;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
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
          Flexible(
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.center,
              children: [
                Text(
                  DateFormat('MMMM yyyy').format(_selectedMonth),
                  style: GoogleFonts.workSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                if (isCurrentMonth)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
            ),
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
    );
  }

  Widget _buildSummaryBento(Map<String, double> summary) {
    final total = summary['total'] ?? 0.0;
    final paid = summary['paid'] ?? 0.0;
    final pending = summary['pending'] ?? 0.0;
    final ratio = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _summaryMetric('Total Billed', total, AppTheme.textPrimary),
              const SizedBox(width: 8),
              _summaryMetric('Collected', paid, AppTheme.delivered),
              const SizedBox(width: 8),
              _summaryMetric('Pending Dues', pending, AppTheme.error),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(9999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 7,
              backgroundColor: AppTheme.background,
              valueColor:
                  const AlwaysStoppedAnimation<Color>(AppTheme.delivered),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${(ratio * 100).round()}% collected for ${DateFormat('MMMM yyyy').format(_selectedMonth)}',
            style: GoogleFonts.workSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryMetric(String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '₹${value.toStringAsFixed(0)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.workSans(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndStatusFilters() {
    const statuses = [
      ('all', 'All'),
      ('pending', 'Pending'),
      ('partial', 'Partial'),
      ('paid', 'Paid'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search customer by name...',
            prefixIcon: const Icon(Icons.search_rounded, size: 20),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: () => _searchController.clear(),
                  )
                : null,
            filled: true,
            fillColor: AppTheme.surface,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: AppTheme.border),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: statuses.map((item) {
              final isSelected = _selectedStatus == item.$1;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(item.$2),
                  selected: isSelected,
                  selectedColor: AppTheme.charcoal,
                  backgroundColor: AppTheme.surface,
                  labelStyle: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isSelected ? Colors.white : AppTheme.textSecondary,
                  ),
                  side: BorderSide(
                    color: isSelected ? AppTheme.charcoal : AppTheme.border,
                  ),
                  onSelected: (_) => setState(() => _selectedStatus = item.$1),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildBillCard({
    required CustomerBill bill,
    required bool isCollector,
    required List<Customer> customers,
    required OwnerUpiConfig upiConfig,
  }) {
    final pending = bill.pendingAmount.toDouble();
    final isPaid = pending <= 0 || bill.status == 'paid';
    final statusColor = isPaid
        ? AppTheme.delivered
        : bill.status == 'partial'
            ? AppTheme.amber
            : AppTheme.error;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bill.customerName ?? 'Customer',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${bill.totalQuantityLiters.toStringAsFixed(1)} L delivered',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9999),
                ),
                child: Text(
                  bill.status.toUpperCase(),
                  style: GoogleFonts.workSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.background,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                _billCell('Billed', '₹${bill.totalAmount.toStringAsFixed(0)}'),
                _billCell(
                  'Paid',
                  '₹${bill.paidAmount.toStringAsFixed(0)}',
                  color: AppTheme.delivered,
                ),
                _billCell(
                  'Pending',
                  '₹${pending.toStringAsFixed(0)}',
                  color: pending <= 0 ? AppTheme.delivered : AppTheme.error,
                ),
              ],
            ),
          ),
          if (isCollector) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (pending > 0)
                  FilledButton.icon(
                    onPressed: () => _openCashDialog(bill, customers),
                    icon: const Icon(Icons.payments_outlined, size: 15),
                    label: const Text('Collect Cash'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.delivered,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      textStyle: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                if (pending > 0)
                  OutlinedButton.icon(
                    onPressed: () =>
                        _openUpiQrDialog(bill, customers, upiConfig),
                    icon: const Icon(Icons.qr_code_2_rounded, size: 15),
                    label: const Text('UPI QR'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primary,
                      side: BorderSide(
                          color: AppTheme.primary.withValues(alpha: 0.4)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      textStyle: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: () =>
                      _shareWhatsappBill(bill, customers, upiConfig),
                  icon: const Icon(Icons.chat_outlined, size: 15),
                  label: const Text('WhatsApp Bill'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF047857),
                    side: const BorderSide(color: Color(0xFFA7F3D0)),
                    backgroundColor: const Color(0xFFECFDF5),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 8),
                    textStyle: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _billCell(String label, String value, {Color? color}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 10.5,
              color: AppTheme.textSecondary,
            ),
          ),
          Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: color ?? AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard(CollectionEntry row) {
    final mode = row.paymentMode.toUpperCase();
    final isUpi = mode == 'UPI';
    final badgeBg = isUpi ? AppTheme.buffaloMilkBg : AppTheme.deliveredBg;
    final badgeFg = isUpi ? AppTheme.cyan : AppTheme.delivered;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: badgeBg,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              mode,
              style: GoogleFonts.workSans(
                fontSize: 10.5,
                fontWeight: FontWeight.w800,
                color: badgeFg,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.customerName ?? 'Customer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  [
                    DateFormat('dd MMM yyyy').format(row.paidOn),
                    if (row.notes != null && row.notes!.trim().isNotEmpty)
                      row.notes!.trim(),
                  ].join(' • '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '+₹${row.amountPaid.toStringAsFixed(0)}',
            style: GoogleFonts.workSans(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppTheme.delivered,
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(String text) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Center(
        child: Text(
          text,
          style: GoogleFonts.workSans(color: AppTheme.textSecondary),
        ),
      ),
    );
  }
}

class _RecordCollectionSheet extends ConsumerStatefulWidget {
  final List<Customer> customers;
  final List<CustomerBill> bills;
  final DateTime selectedMonth;
  final VoidCallback onSaved;

  const _RecordCollectionSheet({
    required this.customers,
    required this.bills,
    required this.selectedMonth,
    required this.onSaved,
  });

  @override
  ConsumerState<_RecordCollectionSheet> createState() =>
      _RecordCollectionSheetState();
}

class _RecordCollectionSheetState
    extends ConsumerState<_RecordCollectionSheet> {
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  String? _selectedCustomerId;
  String _paymentMode = 'cash';
  bool _submitting = false;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final customerId = _selectedCustomerId;
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;

    if (customerId == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Select customer and enter valid amount')),
      );
      return;
    }

    Customer? customer;
    for (final c in widget.customers) {
      if (c.id == customerId) {
        customer = c;
        break;
      }
    }

    CustomerBill? matchingBill;
    for (final b in widget.bills) {
      if (b.customerId == customerId) {
        matchingBill = b;
        break;
      }
    }

    setState(() => _submitting = true);
    try {
      final sellerId = await resolveEffectiveSellerId(
        billSellerId: matchingBill?.sellerId,
        customerSellerId: customer?.sellerId,
        getOwnerSellerId: () => ref.read(ownerSellerIdProvider.future),
        getAllSellers: () => ref.read(allSellersProvider.future),
      );

      if (sellerId == null || sellerId.isEmpty) {
        throw StateError('No active seller profile available to record');
      }

      await ref.read(billingRepositoryProvider).recordCollection(
            customerId: customerId,
            sellerId: sellerId,
            amountPaid: amount,
            billMonth: widget.selectedMonth,
            paymentMode: _paymentMode,
            notes: _notesController.text.trim().isEmpty
                ? null
                : _notesController.text.trim(),
          );

      widget.onSaved();
      ref.invalidate(customerBillsProvider(customerId));
      ref.invalidate(customerCollectionsProvider(customerId));
      ref.invalidate(sellerBillsProvider(sellerId));
      ref.invalidate(sellerCollectionsProvider(sellerId));

      if (!mounted) return;
      Navigator.of(context).pop(true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Collection recorded successfully'),
          backgroundColor: AppTheme.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to record collection: $e'),
            backgroundColor: AppTheme.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 14,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Record Custom / Advance Collection',
                  style: GoogleFonts.workSans(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('MMMM yyyy').format(widget.selectedMonth),
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCustomerId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Customer',
                    hintText: 'Select customer',
                  ),
                  items: widget.customers
                      .map(
                        (customer) => DropdownMenuItem<String>(
                          value: customer.id,
                          child: Text(
                            customer.fullName ?? 'Customer',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    setState(() => _selectedCustomerId = v);
                    if (v != null && _amountController.text.trim().isEmpty) {
                      for (final b in widget.bills) {
                        if (b.customerId == v && b.pendingAmount > 0) {
                          _amountController.text =
                              b.pendingAmount.toStringAsFixed(2);
                          break;
                        }
                      }
                    }
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount Paid (₹)',
                    hintText: '0.00',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _paymentMode,
                  decoration: const InputDecoration(labelText: 'Payment Mode'),
                  items: const [
                    DropdownMenuItem(value: 'cash', child: Text('Cash')),
                    DropdownMenuItem(value: 'upi', child: Text('UPI')),
                    DropdownMenuItem(
                        value: 'bank_transfer', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'other', child: Text('Other')),
                  ],
                  onChanged: (v) => setState(() => _paymentMode = v ?? 'cash'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesController,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                    hintText: 'e.g. Advance deposit or cash handover',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 48,
                  child: FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.primary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Save Collection'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
