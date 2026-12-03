import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/collection_entry.dart';
import '../../models/customer.dart';
import '../../models/customer_bill.dart';
import '../../models/seller.dart';
import '../../providers/billing_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/milk_provider.dart';
import '../../providers/seller_provider.dart';

class SellerDetailScreen extends ConsumerWidget {
  final String sellerId;

  const SellerDetailScreen({super.key, required this.sellerId});

  Future<void> _callPhone(String? phone) async {
    if (phone == null || phone.trim().isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone.trim());
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sellerAsync = ref.watch(sellerByIdProvider(sellerId));
    final todaySoldAsync = ref.watch(sellerTodaySoldProvider(sellerId));
    final customersAsync = ref.watch(customersBySellerProvider(sellerId));
    final billsAsync = ref.watch(sellerBillsProvider(sellerId));
    final collectionsAsync = ref.watch(sellerCollectionsProvider(sellerId));

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppTheme.textPrimary,
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Seller Details',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Edit Seller',
              onPressed: () =>
                  context.push('/admin/edit-seller?sellerId=$sellerId'),
              icon: const Icon(Icons.edit_rounded, color: AppTheme.primary),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(sellerByIdProvider(sellerId));
            ref.invalidate(sellerTodaySoldProvider(sellerId));
            ref.invalidate(customersBySellerProvider(sellerId));
            ref.invalidate(sellerBillsProvider(sellerId));
            ref.invalidate(sellerCollectionsProvider(sellerId));
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1 & 2. Seller Hero + Assigned Stock & Today Sales Bento
                sellerAsync.when(
                  data: (seller) {
                    if (seller == null) {
                      return _BentoContainer(
                        child: Text(
                          'Seller not found',
                          style: GoogleFonts.workSans(
                            fontSize: 14,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _SellerHeroCard(
                          seller: seller,
                          onCall: () => _callPhone(seller.phone),
                          onEdit: () => context.push(
                            '/admin/edit-seller?sellerId=$sellerId',
                          ),
                        ),
                        const SizedBox(height: 16),
                        _StockAndTodaySalesBento(
                          seller: seller,
                          todaySoldAsync: todaySoldAsync,
                        ),
                      ],
                    );
                  },
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error: $error'),
                  ),
                ),
                const SizedBox(height: 16),

                // 3. Bills & Collections Summary Bento (2x2)
                billsAsync.when(
                  data: (bills) => _BillsSummaryBento(bills: bills),
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error loading bills: $error'),
                  ),
                ),
                const SizedBox(height: 16),

                // 4. Assigned Customers Bento List
                customersAsync.when(
                  data: (customers) =>
                      _AssignedCustomersBento(customers: customers),
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error loading customers: $error'),
                  ),
                ),
                const SizedBox(height: 16),

                // 5. Collections Bento List
                collectionsAsync.when(
                  data: (collections) =>
                      _CollectionsBento(collections: collections),
                  loading: () => const _BentoContainer(
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (error, _) => _BentoContainer(
                    child: Text('Error loading collections: $error'),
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

class _BentoContainer extends StatelessWidget {
  final Widget child;
  const _BentoContainer({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: child,
    );
  }
}

class _SellerHeroCard extends StatelessWidget {
  final Seller seller;
  final VoidCallback onCall;
  final VoidCallback onEdit;

  const _SellerHeroCard({
    required this.seller,
    required this.onCall,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final name = (seller.fullName?.trim().isNotEmpty == true)
        ? seller.fullName!.trim()
        : 'Unknown Seller';
    final initial = name[0].toUpperCase();
    final isActive = seller.status.toLowerCase() == 'active';

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(18),
                ),
                alignment: Alignment.center,
                child: Text(
                  initial,
                  style: GoogleFonts.workSans(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.workSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppTheme.deliveredBg
                            : AppTheme.skippedBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        seller.status.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          color:
                              isActive ? AppTheme.delivered : AppTheme.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppTheme.border),
          const SizedBox(height: 14),
          _MetaRow(
            icon: Icons.alt_route_rounded,
            label: 'Route',
            value: seller.routeName,
          ),
          if (seller.location != null && seller.location!.trim().isNotEmpty)
            _MetaRow(
              icon: Icons.location_on_outlined,
              label: 'Location',
              value: seller.location!,
            ),
          _MetaRow(
            icon: Icons.phone_outlined,
            label: 'Phone',
            value: seller.phone ?? 'N/A',
          ),
          if (seller.createdAt != null)
            _MetaRow(
              icon: Icons.calendar_today_outlined,
              label: 'Joined',
              value: DateFormat('MMM d, y').format(seller.createdAt!),
            ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _ActionPill(
                icon: Icons.call_rounded,
                label: 'Call',
                color: AppTheme.primary,
                bg: AppTheme.primaryLight,
                onTap: onCall,
              ),
              _ActionPill(
                icon: Icons.edit_outlined,
                label: 'Edit',
                color: AppTheme.charcoal,
                bg: const Color(0xFFEEF0F4),
                onTap: onEdit,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StockAndTodaySalesBento extends StatelessWidget {
  final Seller seller;
  final AsyncValue<double> todaySoldAsync;

  const _StockAndTodaySalesBento({
    required this.seller,
    required this.todaySoldAsync,
  });

  @override
  Widget build(BuildContext context) {
    final assignedLiters = MilkUtils.toDecimal(
      seller.assignedMilkLiters,
      seller.assignedMilkMl,
    );
    final assignedText = MilkUtils.formatQuantity(
      seller.assignedMilkLiters,
      seller.assignedMilkMl,
    );

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Assigned Stock & Today Sales',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          todaySoldAsync.when(
            data: (soldToday) {
              final progress = assignedLiters > 0
                  ? (soldToday / assignedLiters).clamp(0.0, 1.0)
                  : 0.0;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _MetricBox(
                          label: 'Assigned Milk',
                          value: assignedText,
                          color: AppTheme.charcoal,
                          bg: AppTheme.background,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricBox(
                          label: 'Sold Today',
                          value: '${soldToday.toStringAsFixed(1)} L',
                          color: AppTheme.delivered,
                          bg: AppTheme.deliveredBg,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: AppTheme.border,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppTheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${(progress * 100).toStringAsFixed(0)}% of assigned stock delivered today',
                    style: GoogleFonts.workSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              );
            },
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Text('Error: $e'),
          ),
        ],
      ),
    );
  }
}

class _BillsSummaryBento extends StatelessWidget {
  final List<CustomerBill> bills;

  const _BillsSummaryBento({required this.bills});

  @override
  Widget build(BuildContext context) {
    double totalAmount = 0;
    double paidAmount = 0;
    double pendingAmount = 0;

    for (final bill in bills) {
      totalAmount += bill.totalAmount.toDouble();
      paidAmount += bill.paidAmount.toDouble();
      pendingAmount += bill.pendingAmount.toDouble();
    }

    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bills & Collections Summary',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MetricBox(
                  label: 'Total Billable',
                  value: '₹${totalAmount.toStringAsFixed(0)}',
                  color: AppTheme.charcoal,
                  bg: AppTheme.background,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricBox(
                  label: 'Collected',
                  value: '₹${paidAmount.toStringAsFixed(0)}',
                  color: AppTheme.delivered,
                  bg: AppTheme.deliveredBg,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricBox(
                  label: 'Pending',
                  value: '₹${pendingAmount.toStringAsFixed(0)}',
                  color: AppTheme.cowMilk,
                  bg: AppTheme.cowMilkBg,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricBox(
                  label: 'Total Bills',
                  value: '${bills.length}',
                  color: AppTheme.buffaloMilk,
                  bg: AppTheme.buffaloMilkBg,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AssignedCustomersBento extends StatelessWidget {
  final List<Customer> customers;

  const _AssignedCustomersBento({required this.customers});

  @override
  Widget build(BuildContext context) {
    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Assigned Customers',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primaryLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${customers.length}',
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (customers.isEmpty)
            Text(
              'No customers assigned',
              style: GoogleFonts.workSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            )
          else
            ...customers.map((customer) {
              final milkLower = customer.milkType.toLowerCase();
              final milkColor = milkLower == 'mixed'
                  ? AppTheme.primary
                  : AppTheme.getMilkColor(customer.milkType);
              final milkBg = milkLower == 'mixed'
                  ? AppTheme.primaryLight
                  : AppTheme.getMilkBgColor(customer.milkType);
              final qty = MilkUtils.formatQuantity(
                customer.dailyQuantityLiters,
                customer.dailyQuantityMl,
              );

              return InkWell(
                onTap: () => context.push(
                  '/admin/customer-detail?customerId=${customer.id}',
                ),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppTheme.background,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: milkBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '#${customer.deliverySequence}',
                          style: GoogleFonts.workSans(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: milkColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              customer.fullName ?? 'Unknown',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.workSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: milkBg,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    customer.milkType.toUpperCase(),
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: milkColor,
                                    ),
                                  ),
                                ),
                                Text(
                                  qty,
                                  style: GoogleFonts.workSans(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${customer.ratePerLiter}/L',
                        style: GoogleFonts.workSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _CollectionsBento extends StatelessWidget {
  final List<CollectionEntry> collections;

  const _CollectionsBento({required this.collections});

  @override
  Widget build(BuildContext context) {
    return _BentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recent Collections',
            style: GoogleFonts.workSans(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          if (collections.isEmpty)
            Text(
              'No collections recorded',
              style: GoogleFonts.workSans(
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            )
          else
            ...collections.take(10).map((collection) {
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.background,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppTheme.cowMilkBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.currency_rupee_rounded,
                        color: AppTheme.cowMilk,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '₹${collection.amountPaid.toStringAsFixed(2)}',
                            style: GoogleFonts.workSans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.onSurface,
                            ),
                          ),
                          Text(
                            '${collection.customerName ?? 'Customer'} • ${collection.paymentMode.toUpperCase()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      DateFormat('MMM d').format(collection.paidOn),
                      style: GoogleFonts.workSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _MetaRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.textSecondary),
          const SizedBox(width: 10),
          Expanded(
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
                Text(
                  value,
                  style: GoogleFonts.workSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _ActionPill({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.workSans(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricBox extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final Color bg;

  const _MetricBox({
    required this.label,
    required this.value,
    required this.color,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.workSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.workSans(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
