import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';
import '../../core/provision_response_parser.dart';
import '../../providers/seller_provider.dart';
import '../../providers/customer_provider.dart';
import '../../providers/route_provider.dart';

class AddCustomerScreen extends ConsumerStatefulWidget {
  final String? initialRouteId;

  const AddCustomerScreen({super.key, this.initialRouteId});

  @override
  ConsumerState<AddCustomerScreen> createState() => _AddCustomerScreenState();
}

class _AddCustomerScreenState extends ConsumerState<AddCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _locationController = TextEditingController();

  // Dual volume steppers
  double _cowLiters = 1.0;
  double _buffaloLiters = 0.0;
  final double _cowRate = 68.0;
  final double _buffaloRate = 76.0;

  String? _selectedSellerId;
  String? _selectedRouteId;
  int _deliverySequence = 1;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedRouteId = widget.initialRouteId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  void _applyPreset(String preset) {
    setState(() {
      if (preset == 'family') {
        _cowLiters = 1.5;
        _buffaloLiters = 0.5;
      } else if (preset == 'single') {
        _cowLiters = 0.5;
        _buffaloLiters = 0.0;
      }
    });
  }

  double get _totalLiters => _cowLiters + _buffaloLiters;

  String get _computedMilkType {
    if (_cowLiters > 0 && _buffaloLiters > 0) return 'mixed';
    if (_buffaloLiters > 0) return 'buffalo';
    return 'cow';
  }

  double get _effectiveRate {
    if (_totalLiters == 0) return _cowRate;
    final totalCost = (_cowLiters * _cowRate) + (_buffaloLiters * _buffaloRate);
    return double.parse((totalCost / _totalLiters).toStringAsFixed(1));
  }

  Future<void> _handleAdd() async {
    if (!_formKey.currentState!.validate()) return;
    if (_totalLiters <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least 0.5L of milk')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;
      final wholeLiters = _totalLiters.floor();
      final ml = ((_totalLiters - wholeLiters) * 1000).round();

      final res = await client.functions.invoke(
        'admin-provision-user',
        body: {
          'role': 'customer',
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'full_name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'seller_id': _selectedSellerId,
          'location': _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          'milk_type': _computedMilkType,
          'rate_per_liter': _effectiveRate,
          'daily_quantity_liters': wholeLiters,
          'daily_quantity_ml': ml,
        },
      );

      // If a route was assigned, link customer to route
      String? routeWarning;
      if (_selectedRouteId != null) {
        try {
          final parsed = parseProvisionUserResponse(res.data);
          var customerId = parsed.customerId;
          if ((customerId == null || customerId.isEmpty) &&
              parsed.userId != null &&
              parsed.userId!.isNotEmpty) {
            final cust = await ref
                .read(customerRepositoryProvider)
                .getCustomerByUserId(parsed.userId!);
            customerId = cust?.id;
          }

          if (customerId != null && customerId.isNotEmpty) {
            final routesList = ref.read(allRoutesProvider).valueOrNull;
            String? selectedRouteShift;
            if (routesList != null) {
              for (final r in routesList) {
                if (r.id == _selectedRouteId) {
                  selectedRouteShift = r.shift;
                  break;
                }
              }
            }
            selectedRouteShift ??= (await ref
                    .read(routeRepositoryProvider)
                    .getRouteById(_selectedRouteId!))
                ?.shift;

            await ref.read(routeRepositoryProvider).assignCustomerToRoute(
                  customerId: customerId,
                  routeId: _selectedRouteId,
                  sequence: _deliverySequence,
                  shift: selectedRouteShift,
                );
          } else {
            routeWarning = 'Customer created, but route linking missed customer ID.';
          }
        } catch (routeErr) {
          routeWarning = 'Customer created, but route assignment failed: $routeErr';
        }
      }

      if (mounted) {
        ref.invalidate(allCustomersProvider);
        ref.invalidate(customerCountProvider);
        ref.invalidate(allRoutesProvider);
        if (_selectedRouteId != null) {
          ref.invalidate(customersByRouteProvider(_selectedRouteId!));
        }
        if (_selectedSellerId != null) {
          ref.invalidate(customersBySellerProvider(_selectedSellerId!));
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(routeWarning ?? 'Customer added successfully'),
            backgroundColor: routeWarning != null ? AppTheme.amber : AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.pop();
      }
    } on FunctionException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.details?.toString() ?? e.reasonPhrase ?? 'Provisioning failed'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to add customer: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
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
    final routesAsync = ref.watch(allRoutesProvider);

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
          'Add Customer',
          style: GoogleFonts.workSans(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header Banner Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppTheme.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 16,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppTheme.primaryLight,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.group_add_rounded, color: AppTheme.primary, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'New Doorstep Subscription',
                            style: GoogleFonts.workSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Household milk plan, route & sequence',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Household Presets Strip ──
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    Text(
                      'Quick Presets:',
                      style: GoogleFonts.workSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _applyPreset('family'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryLight,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.family_restroom_rounded, size: 14, color: AppTheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              'Standard Family (1.5C+0.5B)',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _applyPreset('single'),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppTheme.border),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.person_rounded, size: 14, color: AppTheme.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              'Light Single (0.5C)',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Dual Volume Steppers & Rates Card ──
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
                    Text(
                      'Daily Milk Allocation',
                      style: GoogleFonts.workSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Cow Milk Stepper
                    _buildMilkVolumeRow(
                      name: 'Cow Milk (गाय)',
                      liters: _cowLiters,
                      rate: _cowRate,
                      color: AppTheme.cowMilk,
                      bg: AppTheme.cowMilkBg,
                      onChanged: (val) => setState(() => _cowLiters = val),
                    ),
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: AppTheme.divider),
                    const SizedBox(height: 12),

                    // Buffalo Milk Stepper
                    _buildMilkVolumeRow(
                      name: 'Buffalo Milk (भैंस)',
                      liters: _buffaloLiters,
                      rate: _buffaloRate,
                      color: AppTheme.buffaloMilk,
                      bg: AppTheme.buffaloMilkBg,
                      onChanged: (val) => setState(() => _buffaloLiters = val),
                    ),
                    const SizedBox(height: 14),

                    // Summary Bar
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppTheme.background,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Total: ${_totalLiters.toStringAsFixed(1)}L/day (${_computedMilkType.toUpperCase()})',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            'Effective: ₹${_effectiveRate.toStringAsFixed(0)}/L',
                            style: GoogleFonts.workSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Personal & Account Fields Card ──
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
                    _buildLabel('Full Name'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Anjali Verma',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Email Address'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'customer@milkhub.com',
                        prefixIcon: Icon(Icons.email_outlined, size: 20),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (!v.contains('@')) return 'Invalid email';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Phone Number'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        hintText: '+91 98765 43210',
                        prefixIcon: Icon(Icons.phone_outlined, size: 20),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Initial Password'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        hintText: 'Minimum 6 characters',
                        prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        if (v.length < 6) return 'Minimum 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Delivery Address / Doorstep Note'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Flat 302, Green Acres Tower',
                        prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── Logistics Routing Card ──
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Logistics & Delivery Route',
                      style: GoogleFonts.workSans(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Route Selector
                    _buildLabel('Delivery Route'),
                    const SizedBox(height: 6),
                    routesAsync.when(
                      data: (routes) => DropdownButtonFormField<String>(
                        initialValue: _selectedRouteId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: 'Select delivery route',
                          prefixIcon: Icon(Icons.alt_route_rounded, size: 20),
                        ),
                        items: routes
                            .map((r) => DropdownMenuItem<String>(
                                  value: r.id,
                                  child: Text(
                                    '${r.name} (${r.shift})',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedRouteId = v),
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('$e'),
                    ),
                    const SizedBox(height: 16),

                    // Delivery Sequence Stepper
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildLabel('Delivery Sequence Stop #'),
                            Text(
                              'Doorstep order on rider route',
                              style: GoogleFonts.workSans(
                                fontSize: 11,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: _deliverySequence > 1
                                  ? () => setState(() => _deliverySequence--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline_rounded),
                              color: AppTheme.primary,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: AppTheme.background,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: AppTheme.border),
                              ),
                              child: Text(
                                '#$_deliverySequence',
                                style: GoogleFonts.workSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() => _deliverySequence++),
                              icon: const Icon(Icons.add_circle_outline_rounded),
                              color: AppTheme.primary,
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Delivery Partner
                    _buildLabel('Assign Delivery Partner'),
                    const SizedBox(height: 6),
                    sellersAsync.when(
                      data: (sellers) => DropdownButtonFormField<String>(
                        initialValue: _selectedSellerId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          hintText: 'Select delivery partner',
                          prefixIcon: Icon(Icons.storefront_outlined, size: 20),
                        ),
                        items: sellers
                            .map((s) => DropdownMenuItem<String>(
                                  value: s.id,
                                  child: Text(
                                    '${s.fullName ?? "Seller"} (${s.routeName})',
                                    overflow: TextOverflow.ellipsis,
                                    maxLines: 1,
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) => setState(() => _selectedSellerId = v),
                      ),
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('$e'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleAdd,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          'Save & Create Customer',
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

  Widget _buildMilkVolumeRow({
    required String name,
    required double liters,
    required double rate,
    required Color color,
    required Color bg,
    required ValueChanged<double> onChanged,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
          child: Icon(Icons.water_drop_rounded, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: GoogleFonts.workSans(fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Container(
                margin: const EdgeInsets.only(top: 2),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '₹${rate.toInt()}/L',
                  style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color),
                ),
              ),
            ],
          ),
        ),
        Row(
          children: [
            IconButton(
              onPressed: liters >= 0.5 ? () => onChanged(liters - 0.5) : null,
              icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
              color: color,
            ),
            Text(
              '${liters.toStringAsFixed(1)}L',
              style: GoogleFonts.workSans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            IconButton(
              onPressed: () => onChanged(liters + 0.5),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              color: color,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.workSans(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppTheme.textPrimary,
      ),
    );
  }
}
