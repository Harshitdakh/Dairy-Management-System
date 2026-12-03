import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/theme.dart';
import '../../providers/customer_provider.dart';
import '../../providers/seller_provider.dart';
import '../../providers/route_provider.dart';
import '../../providers/pause_provider.dart';

class CustomerManagementScreen extends ConsumerStatefulWidget {
  const CustomerManagementScreen({super.key});

  @override
  ConsumerState<CustomerManagementScreen> createState() =>
      _CustomerManagementScreenState();
}

class _CustomerManagementScreenState
    extends ConsumerState<CustomerManagementScreen> {
  String _selectedRouteFilter = 'All';
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _makePhoneCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final customersAsync = ref.watch(allCustomersProvider);
    final routesAsync = ref.watch(allRoutesProvider);
    final pausesAsync = ref.watch(allPendingPausesProvider);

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
          'Customer Directory',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton.icon(
              onPressed: () => context.push('/admin/add-customer'),
              icon: const Icon(Icons.person_add_rounded, size: 18),
              label: const Text('Add'),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(allCustomersProvider);
            ref.invalidate(allSellersProvider);
            ref.invalidate(allRoutesProvider);
            ref.invalidate(allPendingPausesProvider);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                customersAsync.when(
                  data: (customers) {
                    final activeCount =
                        customers.where((c) => c.status == 'active').length;
                    double cowVolume = 0;
                    double bufVolume = 0;
                    for (final c in customers) {
                      if (c.status == 'active') {
                        if (c.milkType.toLowerCase() == 'buffalo') {
                          bufVolume += c.totalDailyLiters;
                        } else {
                          cowVolume += c.totalDailyLiters;
                        }
                      }
                    }
                    final pausesCount = pausesAsync.valueOrNull?.length ?? 0;

                    final routes = routesAsync.valueOrNull ?? [];
                    final routeNames = ['All', ...routes.map((r) => r.name)];

                    // Filtered list
                    final q = _searchQuery.trim().toLowerCase();
                    final filteredCustomers = customers.where((c) {
                      final matchesRoute = _selectedRouteFilter == 'All' ||
                          c.routeName == _selectedRouteFilter;
                      if (!matchesRoute) return false;
                      if (q.isEmpty) return true;
                      return (c.fullName?.toLowerCase().contains(q) ?? false) ||
                          (c.phone?.toLowerCase().contains(q) ?? false) ||
                          (c.location?.toLowerCase().contains(q) ?? false) ||
                          (c.routeName?.toLowerCase().contains(q) ?? false);
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── 3-Column Micro Stats Banner ──
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(
                            color: AppTheme.surface,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 12,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              _microStat(
                                'ACTIVE',
                                '$activeCount Doorsteps',
                                AppTheme.delivered,
                                AppTheme.deliveredBg,
                              ),
                              Container(
                                width: 1,
                                height: 28,
                                color: AppTheme.divider,
                              ),
                              _microStat(
                                'COW / BUF',
                                '${cowVolume.toStringAsFixed(0)}L / ${bufVolume.toStringAsFixed(0)}L',
                                AppTheme.amber,
                                AppTheme.cowMilkBg,
                              ),
                              Container(
                                width: 1,
                                height: 28,
                                color: AppTheme.divider,
                              ),
                              _microStat(
                                'PENDING PAUSES',
                                '$pausesCount Requests',
                                AppTheme.error,
                                AppTheme.skippedBg,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Search Box ──
                        TextField(
                          controller: _searchController,
                          onChanged: (val) => setState(() => _searchQuery = val),
                          decoration: InputDecoration(
                            hintText: 'Search by name, phone, area, route...',
                            prefixIcon: const Icon(Icons.search_rounded, size: 20),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear_rounded, size: 18),
                                    onPressed: () {
                                      _searchController.clear();
                                      setState(() => _searchQuery = '');
                                    },
                                  )
                                : null,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // ── Horizontal Route Filter Chips ──
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: routeNames.map((rName) {
                              final isSelected = _selectedRouteFilter == rName;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(rName),
                                  selected: isSelected,
                                  onSelected: (sel) {
                                    setState(() {
                                      _selectedRouteFilter = rName;
                                    });
                                  },
                                  selectedColor: AppTheme.primaryLight,
                                  checkmarkColor: AppTheme.primary,
                                  labelStyle: GoogleFonts.workSans(
                                    fontSize: 12,
                                    fontWeight: isSelected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: isSelected
                                        ? AppTheme.primary
                                        : AppTheme.textPrimary,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(
                                      color: isSelected
                                          ? AppTheme.primary
                                          : AppTheme.border,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (filteredCustomers.isEmpty)
                          _emptyState('No customers found in this route filter')
                        else
                          ...filteredCustomers.map((customer) {
                            final isCow =
                                customer.milkType.toLowerCase() == 'cow';
                            final milkColor =
                                isCow ? AppTheme.cowMilk : AppTheme.buffaloMilk;
                            final milkBg = isCow
                                ? AppTheme.cowMilkBg
                                : AppTheme.buffaloMilkBg;
                            final isActive = customer.status == 'active';
                            final monthlyEst = (customer.ratePerLiter *
                                    customer.totalDailyLiters *
                                    30)
                                .round();
                            final stopNum = customer.deliverySequence > 0
                                ? '#Stop ${customer.deliverySequence}'
                                : '#Stop —';

                            return Container(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.surface,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: AppTheme.border),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.03),
                                    blurRadius: 14,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Top row: sequence badge, avatar, name & balance tag
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // #Stop sequence badge
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.charcoal,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          stopNum,
                                          style: GoogleFonts.workSans(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: milkBg,
                                        child: Text(
                                          (customer.fullName ?? 'C')
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: GoogleFonts.workSans(
                                            fontWeight: FontWeight.w800,
                                            color: milkColor,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              customer.fullName ?? 'Customer',
                                              style: GoogleFonts.workSans(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: AppTheme.textPrimary,
                                              ),
                                            ),
                                            if (customer.location != null)
                                              Text(
                                                customer.location!,
                                                style: GoogleFonts.workSans(
                                                  fontSize: 11,
                                                  color: AppTheme.textMuted,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                          ],
                                        ),
                                      ),
                                      // Balance / monthly tag
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: AppTheme.background,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '₹$monthlyEst/mo',
                                          style: GoogleFonts.workSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Milk Variety Pill Strip
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: milkBg,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '${customer.milkType.toUpperCase()} ${customer.totalDailyLiters.toStringAsFixed(1)}L',
                                          style: GoogleFonts.workSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                            color: milkColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: AppTheme.background,
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          '₹${customer.ratePerLiter}/L',
                                          style: GoogleFonts.workSans(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ),
                                      if (customer.routeName != null) ...[
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            customer.routeName!,
                                            style: GoogleFonts.workSans(
                                              fontSize: 11,
                                              color: AppTheme.textSecondary,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppTheme.deliveredBg
                                              : AppTheme.background,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          customer.status.toUpperCase(),
                                          style: GoogleFonts.workSans(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700,
                                            color: isActive
                                                ? AppTheme.delivered
                                                : AppTheme.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(
                                      height: 1, color: AppTheme.divider),
                                  const SizedBox(height: 10),

                                  // Action Buttons: Call, Details, Edit, Delete
                                  Row(
                                    children: [
                                      IconButton(
                                        onPressed: () =>
                                            _makePhoneCall(customer.phone),
                                        icon: const Icon(Icons.phone_outlined,
                                            size: 18),
                                        color: AppTheme.primary,
                                        style: IconButton.styleFrom(
                                          backgroundColor:
                                              AppTheme.primaryLight,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => context.push(
                                            '/admin/customer-detail?customerId=${customer.id}',
                                          ),
                                          icon: const Icon(
                                              Icons.visibility_outlined,
                                              size: 16),
                                          label: const Text('Details'),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(
                                                vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton.icon(
                                        onPressed: () => context.push(
                                          '/admin/edit-customer?customerId=${customer.id}',
                                        ),
                                        icon: const Icon(Icons.edit_outlined,
                                            size: 16),
                                        label: const Text('Edit'),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        onPressed: () => _deleteCustomer(
                                            context, ref, customer.id),
                                        icon: const Icon(Icons.delete_outline,
                                            size: 18),
                                        color: AppTheme.error,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppTheme.skippedBg,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                        const SizedBox(height: 110),
                      ],
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: CircularProgressIndicator(color: AppTheme.primary),
                    ),
                  ),
                  error: (e, _) => Center(child: Text('Error: $e')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _microStat(String label, String value, Color color, Color bg) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: GoogleFonts.workSans(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppTheme.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: GoogleFonts.workSans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Future<void> _deleteCustomer(
      BuildContext context, WidgetRef ref, String customerId) async {
    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: const Text('Delete customer?'),
            content: const Text(
                'This action will delete the customer and cannot be undone.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: FilledButton.styleFrom(backgroundColor: AppTheme.error),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    await ref.read(customerRepositoryProvider).deleteCustomer(customerId);
    ref.invalidate(allCustomersProvider);
    ref.invalidate(customerCountProvider);
  }

  Widget _emptyState(String text) {
    return Container(
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border),
      ),
      child: Center(
        child: Column(
          children: [
            const Icon(Icons.people_outline_rounded,
                size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 12),
            Text(
              text,
              style: GoogleFonts.workSans(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
