import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../config/theme.dart';
import '../../providers/seller_provider.dart';
import '../../providers/milk_provider.dart';
import '../../core/milk_utils.dart';

class AssignMilkScreen extends ConsumerStatefulWidget {
  const AssignMilkScreen({super.key});

  @override
  ConsumerState<AssignMilkScreen> createState() => _AssignMilkScreenState();
}

class _AssignMilkScreenState extends ConsumerState<AssignMilkScreen> {
  void _openAssignSheet({String? initialSellerId, double? initialLiters}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AssignMilkBottomSheet(
        initialSellerId: initialSellerId,
        initialLiters: initialLiters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sellersAsync = ref.watch(allSellersProvider);
    final todayIntakeAsync = ref.watch(todayIntakeProvider);
    final todayAssignmentsAsync = ref.watch(todayAssignmentsProvider);
    final now = DateTime.now();
    final isMorning = now.hour < 14;
    final shiftSubtext =
        '${DateFormat('EEE, d MMM').format(now)} • ${isMorning ? 'Morning Shift' : 'Evening Shift'}';

    final sellers = sellersAsync.valueOrNull ?? [];
    final totalRemainingStock = sellers.fold<double>(
      0.0,
      (sum, s) => sum + MilkUtils.toDecimal(s.assignedMilkLiters, s.assignedMilkMl),
    );

    final assignments = todayAssignmentsAsync.valueOrNull ?? [];
    double cowL = 0;
    double bufL = 0;
    double mixedL = 0;
    for (final a in assignments) {
      final l = a.totalLiters;
      final type = a.milkType.toLowerCase();
      if (type == 'buffalo') {
        bufL += l;
      } else if (type == 'mixed') {
        mixedL += l;
      } else {
        cowL += l;
      }
    }
    final totalAssignedToday = cowL + bufL + mixedL;
    final cowPct = totalAssignedToday > 0
        ? ((cowL / totalAssignedToday) * 100).round()
        : 0;
    final bufPct = totalAssignedToday > 0
        ? ((bufL / totalAssignedToday) * 100).round()
        : 0;
    final mixedPct = totalAssignedToday > 0
        ? (100 - cowPct - bufPct).clamp(0, 100)
        : 0;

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
        title: Column(
          children: [
            Text(
              isMorning ? 'Morning Stock Allocation' : 'Evening Stock Allocation',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: AppTheme.delivered,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  shiftSubtext,
                  style: GoogleFonts.workSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.delivered,
                  ),
                ),
              ],
            ),
          ],
        ),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(allSellersProvider);
          ref.invalidate(todayIntakeProvider);
          ref.invalidate(todayVolumeProvider);
          ref.invalidate(todayAssignmentsProvider);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Bulk Silo & Depot Inventory Bento ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.propane_tank_rounded,
                                  color: AppTheme.primary, size: 22),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Daily Stock Allocation',
                                  style: GoogleFonts.workSans(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  'Depot & Rider Milk Stock',
                                  style: GoogleFonts.workSans(
                                    fontSize: 11,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppTheme.deliveredBg,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.water_drop_outlined, size: 12, color: AppTheme.delivered),
                              const SizedBox(width: 4),
                              Text(
                                '${assignments.length} Allocations Today',
                                style: GoogleFonts.workSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.delivered,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // Silo Volume Display
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          totalRemainingStock.toStringAsFixed(1),
                          style: GoogleFonts.workSans(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'L Rider Stock',
                          style: GoogleFonts.workSans(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const Spacer(),
                        todayIntakeAsync.when(
                          data: (val) => Text(
                            '${val.toStringAsFixed(1)} L Assigned Today',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.primary,
                            ),
                          ),
                          loading: () => const SizedBox.shrink(),
                          error: (_, __) => const SizedBox.shrink(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Tri-color ratio bar (neutral when 0 L)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: totalAssignedToday <= 0
                          ? Container(
                              height: 10,
                              color: AppTheme.divider,
                            )
                          : Row(
                              children: [
                                if (cowPct > 0)
                                  Expanded(
                                    flex: cowPct,
                                    child: Container(
                                      height: 10,
                                      color: AppTheme.cowMilk,
                                    ),
                                  ),
                                if (cowPct > 0 && (bufPct > 0 || mixedPct > 0))
                                  const SizedBox(width: 2),
                                if (bufPct > 0)
                                  Expanded(
                                    flex: bufPct,
                                    child: Container(
                                      height: 10,
                                      color: AppTheme.buffaloMilk,
                                    ),
                                  ),
                                if (bufPct > 0 && mixedPct > 0)
                                  const SizedBox(width: 2),
                                if (mixedPct > 0)
                                  Expanded(
                                    flex: mixedPct,
                                    child: Container(
                                      height: 10,
                                      color: AppTheme.delivered,
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 10),

                    // Legend
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ratioLegend('Cow ($cowPct%)', AppTheme.cowMilk),
                        _ratioLegend('Buffalo ($bufPct%)', AppTheme.buffaloMilk),
                        _ratioLegend('Mixed ($mixedPct%)', AppTheme.delivered),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Rider Quota Allocations Stack ──
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Rider Quotas & Cans',
                    style: GoogleFonts.workSans(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    isMorning ? 'AM Run' : 'PM Run',
                    style: GoogleFonts.workSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              sellersAsync.when(
                data: (sellers) {
                  if (sellers.isEmpty) {
                    return Container(
                      padding: const EdgeInsets.all(32),
                      decoration: BoxDecoration(
                        color: AppTheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppTheme.border),
                      ),
                      child: Center(
                        child: Text(
                          'No delivery partners registered.',
                          style: GoogleFonts.workSans(color: AppTheme.textSecondary),
                        ),
                      ),
                    );
                  }

                  return Column(
                    children: sellers.map((seller) {
                      final assignedQty = MilkUtils.formatQuantity(
                        seller.assignedMilkLiters,
                        seller.assignedMilkMl,
                      );
                      final isDispatched = MilkUtils.toDecimal(
                            seller.assignedMilkLiters,
                            seller.assignedMilkMl,
                          ) >
                          0;
                      final statusLabel = isDispatched ? 'Stock Assigned' : 'Ready to Load';
                      final statusBg = isDispatched ? AppTheme.deliveredBg : AppTheme.primaryLight;
                      final statusColor = isDispatched ? AppTheme.delivered : AppTheme.primary;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(20),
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
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppTheme.primaryLight,
                                  child: Text(
                                    (seller.fullName ?? 'R').substring(0, 1).toUpperCase(),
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
                                      ),
                                      Text(
                                        seller.routeName,
                                        style: GoogleFonts.workSans(
                                          fontSize: 12,
                                          color: AppTheme.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: statusBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    statusLabel,
                                    style: GoogleFonts.workSans(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            const Divider(height: 1, color: AppTheme.divider),
                            const SizedBox(height: 10),

                            // Volume & Buffer Stepper Row
                            Row(
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Current Quota',
                                      style: GoogleFonts.workSans(
                                        fontSize: 10,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    Text(
                                      assignedQty,
                                      style: GoogleFonts.workSans(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                // Quick buffer chips
                                _bufferChip('+2.0L Buffer', () {
                                  _openAssignSheet(
                                    initialSellerId: seller.id,
                                    initialLiters: 2,
                                  );
                                }),
                                const SizedBox(width: 8),
                                FilledButton.icon(
                                  onPressed: () => _openAssignSheet(initialSellerId: seller.id),
                                  icon: const Icon(Icons.add, size: 16),
                                  label: const Text('Assign'),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppTheme.primary,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Text('Error: $e'),
              ),
            ],
          ),
        ),
      ),
      bottomSheet: Container(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              onPressed: () => _openAssignSheet(),
              icon: const Icon(Icons.water_drop_rounded, size: 20),
              label: Text(
                'Assign New Stock / Custom Allocation',
                style: GoogleFonts.workSans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: AppTheme.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bufferChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border),
        ),
        child: Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _ratioLegend(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppTheme.textSecondary,
          ),
        ),
      ],
    );
  }
}

// ── Custom Allocation Bottom Sheet ──
class _AssignMilkBottomSheet extends ConsumerStatefulWidget {
  final String? initialSellerId;
  final double? initialLiters;

  const _AssignMilkBottomSheet({
    this.initialSellerId,
    this.initialLiters,
  });

  @override
  ConsumerState<_AssignMilkBottomSheet> createState() =>
      _AssignMilkBottomSheetState();
}

class _AssignMilkBottomSheetState extends ConsumerState<_AssignMilkBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _litersController;
  late final TextEditingController _mlController;
  final _rateController = TextEditingController(text: '65');
  late String? _selectedSellerId;
  String _milkType = 'cow';
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedSellerId = widget.initialSellerId;
    if (widget.initialLiters != null) {
      final parsed = MilkUtils.fromDecimal(widget.initialLiters!);
      _litersController = TextEditingController(text: '${parsed.liters}');
      _mlController = TextEditingController(text: '${parsed.ml}');
    } else {
      _litersController = TextEditingController(text: '20');
      _mlController = TextEditingController(text: '0');
    }
  }

  @override
  void dispose() {
    _litersController.dispose();
    _mlController.dispose();
    _rateController.dispose();
    super.dispose();
  }

  Future<void> _handleAssign() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedSellerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery partner')),
      );
      return;
    }
    setState(() => _isLoading = true);

    try {
      final milkRepo = ref.read(milkRepositoryProvider);
      await milkRepo.createAssignment(
        sellerId: _selectedSellerId!,
        milkType: _milkType,
        quantityLiters: int.tryParse(_litersController.text.trim()) ?? 0,
        quantityMl: int.tryParse(_mlController.text.trim()) ?? 0,
        rate: double.tryParse(_rateController.text.trim()) ?? 0,
        date: DateTime.now(),
      );

      if (mounted) {
        ref.invalidate(allSellersProvider);
        ref.invalidate(todayIntakeProvider);
        ref.invalidate(todayVolumeProvider);
        ref.invalidate(todayAssignmentsProvider);
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Milk assigned successfully'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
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
    final sellersAsync = ref.watch(allSellersProvider);

    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'Assign Milk Stock',
                style: GoogleFonts.workSans(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Allocate bulk silo milk to delivery rider',
                style: GoogleFonts.workSans(
                  fontSize: 12,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 16),

              // Select seller
              Text('Delivery Partner',
                  style: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              sellersAsync.when(
                data: (sellers) => DropdownButtonFormField<String>(
                  initialValue: _selectedSellerId,
                  decoration: const InputDecoration(
                    hintText: 'Choose partner',
                    prefixIcon: Icon(Icons.storefront_outlined, size: 20),
                  ),
                  items: sellers
                      .map((s) => DropdownMenuItem(
                            value: s.id,
                            child: Text('${s.fullName ?? "Seller"} (${s.routeName})'),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _selectedSellerId = v),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('$e'),
              ),
              const SizedBox(height: 14),

              // Milk Type
              Text('Milk Type',
                  style: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _milkType,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.water_drop_outlined, size: 20),
                ),
                items: const [
                  DropdownMenuItem(value: 'cow', child: Text('Cow Milk (गाय)')),
                  DropdownMenuItem(value: 'buffalo', child: Text('Buffalo Milk (भैंस)')),
                  DropdownMenuItem(value: 'mixed', child: Text('Mixed (मिश्रित)')),
                ],
                onChanged: (v) => setState(() => _milkType = v ?? 'cow'),
              ),
              const SizedBox(height: 14),

              // Quantity
              Text('Quantity Assigned',
                  style: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _litersController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'Liters',
                        suffixText: 'L',
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _mlController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        hintText: 'ml',
                        suffixText: 'ml',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Rate
              Text('Depot Transfer Rate (₹/L)',
                  style: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              TextFormField(
                controller: _rateController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  hintText: 'e.g. 65',
                  prefixIcon: Icon(Icons.currency_rupee, size: 20),
                ),
                validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _isLoading ? null : _handleAssign,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          'Confirm Stock Assignment',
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
    );
  }
}
