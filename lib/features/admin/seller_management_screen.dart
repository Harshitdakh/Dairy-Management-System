import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/theme.dart';
import '../../providers/seller_provider.dart';
import '../../core/milk_utils.dart';

class SellerManagementScreen extends ConsumerStatefulWidget {
  const SellerManagementScreen({super.key});

  @override
  ConsumerState<SellerManagementScreen> createState() =>
      _SellerManagementScreenState();
}

class _SellerManagementScreenState
    extends ConsumerState<SellerManagementScreen> {
  String _selectedFilter = 'All';

  Future<void> _makePhoneCall(String? phoneNumber) async {
    if (phoneNumber == null || phoneNumber.isEmpty) return;
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    try {
      await launchUrl(launchUri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final sellersAsync = ref.watch(hiredSellersProvider);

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
          'Delivery Partners Fleet',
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
              onPressed: () => context.push('/admin/add-seller'),
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Add Rider'),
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
          onRefresh: () async => ref.invalidate(allSellersProvider),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                sellersAsync.when(
                  data: (sellers) {
                    final activeCount = sellers.where((s) => s.status == 'active').length;
                    final totalAssignedLiters = sellers.fold<double>(
                      0,
                      (prev, s) =>
                          prev + s.assignedMilkLiters + (s.assignedMilkMl / 1000),
                    );

                    // Filter list
                    final filteredSellers = sellers.where((s) {
                      if (_selectedFilter == 'Active') {
                        return s.status == 'active';
                      }
                      if (_selectedFilter == 'Inactive') {
                        return s.status != 'active';
                      }
                      return true;
                    }).toList();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Top Fleet Context Bar ──
                        Container(
                          padding: const EdgeInsets.all(16),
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
                              _fleetContextMetric(
                                'TOTAL RIDERS',
                                '${sellers.length}',
                                AppTheme.primary,
                              ),
                              Container(width: 1, height: 28, color: AppTheme.divider),
                              _fleetContextMetric(
                                'ACTIVE SHIFT',
                                '$activeCount Active',
                                AppTheme.delivered,
                              ),
                              Container(width: 1, height: 28, color: AppTheme.divider),
                              _fleetContextMetric(
                                'INVENTORY',
                                '${totalAssignedLiters.toStringAsFixed(0)} L',
                                AppTheme.amber,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // ── Filter Chips ──
                        Row(
                          children: ['All', 'Active', 'Inactive'].map((filter) {
                            final isSelected = _selectedFilter == filter;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(filter),
                                selected: isSelected,
                                onSelected: (sel) {
                                  setState(() => _selectedFilter = filter);
                                },
                                selectedColor: AppTheme.primaryLight,
                                checkmarkColor: AppTheme.primary,
                                labelStyle: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                  color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(
                                    color: isSelected ? AppTheme.primary : AppTheme.border,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),

                        if (filteredSellers.isEmpty)
                          _emptyState()
                        else
                          ...filteredSellers.map((seller) {
                            final isActive = seller.status == 'active';
                            final assignedText = MilkUtils.formatQuantity(
                              seller.assignedMilkLiters,
                              seller.assignedMilkMl,
                            );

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
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 22,
                                        backgroundColor: AppTheme.primaryLight,
                                        child: Text(
                                          (seller.fullName ?? 'S')
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: GoogleFonts.workSans(
                                            fontWeight: FontWeight.w800,
                                            color: AppTheme.primary,
                                            fontSize: 16,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              seller.fullName ?? 'Delivery Partner',
                                              style: GoogleFonts.workSans(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 15,
                                                color: AppTheme.textPrimary,
                                              ),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                const Icon(
                                                  Icons.alt_route_rounded,
                                                  size: 13,
                                                  color: AppTheme.textSecondary,
                                                ),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    seller.routeName,
                                                    style: GoogleFonts.workSans(
                                                      fontSize: 12,
                                                      color: AppTheme.textSecondary,
                                                    ),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      // Phone Call Button
                                      IconButton(
                                        onPressed: () => _makePhoneCall(seller.phone),
                                        icon: const Icon(Icons.phone_outlined, size: 18),
                                        color: AppTheme.primary,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppTheme.primaryLight,
                                          shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),

                                  // Real metadata strip: Location, Assigned Stock, Phone & Status
                                  Row(
                                    children: [
                                      if (seller.location != null &&
                                          seller.location!.isNotEmpty) ...[
                                        Flexible(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 7, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: AppTheme.background,
                                              borderRadius: BorderRadius.circular(6),
                                              border: Border.all(color: AppTheme.border),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.location_on_outlined,
                                                    size: 13,
                                                    color: AppTheme.textSecondary),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    seller.location!,
                                                    overflow: TextOverflow.ellipsis,
                                                    style: GoogleFonts.workSans(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.w600,
                                                      color: AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      if (seller.phone != null &&
                                          seller.phone!.isNotEmpty) ...[
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 7, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: AppTheme.background,
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(color: AppTheme.border),
                                          ),
                                          child: Text(
                                            seller.phone!,
                                            style: GoogleFonts.workSans(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      const Spacer(),
                                      // Active status
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppTheme.deliveredBg
                                              : AppTheme.background,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          isActive ? 'ACTIVE' : 'OFFLINE',
                                          style: GoogleFonts.workSans(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: isActive
                                                ? AppTheme.delivered
                                                : AppTheme.textMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Assigned Stock: $assignedText',
                                        style: GoogleFonts.workSans(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  const Divider(height: 1, color: AppTheme.divider),
                                  const SizedBox(height: 10),

                                  // Action Buttons
                                  Row(
                                    children: [
                                      Expanded(
                                        child: OutlinedButton.icon(
                                          onPressed: () => context.push(
                                            '/admin/seller-detail?sellerId=${seller.id}',
                                          ),
                                          icon: const Icon(Icons.visibility_outlined, size: 16),
                                          label: const Text('Details'),
                                          style: OutlinedButton.styleFrom(
                                            padding: const EdgeInsets.symmetric(vertical: 10),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton.icon(
                                        onPressed: () => context.push(
                                          '/admin/edit-seller?sellerId=${seller.id}',
                                        ),
                                        icon: const Icon(Icons.edit_outlined, size: 16),
                                        label: const Text('Edit'),
                                        style: OutlinedButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 14, vertical: 10),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        onPressed: () async {
                                          final confirm = await showDialog<bool>(
                                                context: context,
                                                builder: (context) => AlertDialog(
                                                  shape: RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(20)),
                                                  title: const Text('Delete seller?'),
                                                  content: const Text(
                                                    'This action cannot be undone.',
                                                  ),
                                                  actions: [
                                                    TextButton(
                                                      onPressed: () =>
                                                          Navigator.of(context).pop(false),
                                                      child: const Text('Cancel'),
                                                    ),
                                                    FilledButton(
                                                      onPressed: () =>
                                                          Navigator.of(context).pop(true),
                                                      style: FilledButton.styleFrom(
                                                          backgroundColor: AppTheme.error),
                                                      child: const Text('Delete'),
                                                    ),
                                                  ],
                                                ),
                                              ) ??
                                              false;
                                          if (!confirm) return;
                                          await ref
                                              .read(sellerRepositoryProvider)
                                              .deleteSeller(seller.id);
                                          ref.invalidate(allSellersProvider);
                                          ref.invalidate(sellerCountProvider);
                                        },
                                        icon: const Icon(Icons.delete_outline, size: 18),
                                        color: AppTheme.error,
                                        style: IconButton.styleFrom(
                                          backgroundColor: AppTheme.skippedBg,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(10),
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
                      padding: EdgeInsets.all(40),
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

  Widget _fleetContextMetric(String label, String value, Color color) {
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
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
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
            const Icon(Icons.storefront_outlined, size: 48, color: AppTheme.textMuted),
            const SizedBox(height: 12),
            Text(
              'No delivery partners registered yet',
              style: GoogleFonts.workSans(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
