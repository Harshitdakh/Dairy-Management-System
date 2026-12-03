import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../core/milk_utils.dart';
import '../../models/customer.dart';
import '../../models/delivery_route.dart';
import '../../models/seller.dart';
import '../../providers/customer_provider.dart';
import '../../providers/route_provider.dart';
import '../../providers/seller_provider.dart';

class EditCustomerScreen extends ConsumerStatefulWidget {
  final String customerId;

  const EditCustomerScreen({super.key, required this.customerId});

  @override
  ConsumerState<EditCustomerScreen> createState() => _EditCustomerScreenState();
}

class _EditCustomerScreenState extends ConsumerState<EditCustomerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _locationController = TextEditingController();
  final _rateController = TextEditingController();
  final _dailyLitersController = TextEditingController();
  final _dailyMlController = TextEditingController();

  bool _isLoading = false;
  bool _isInitialized = false;
  bool _didAutoMatchRoute = false;

  String? _selectedSellerId;
  String? _initialSellerId;
  String? _selectedRouteId;
  String? _initialRouteId;
  String? _selectedRouteName;
  int _deliverySequence = 0;
  String _deliveryShift = 'morning';
  String _milkType = 'cow';
  String _status = 'active';

  static const _milkTypes = {'cow', 'buffalo', 'mixed'};
  static const _statuses = {'active', 'inactive', 'paused'};
  static const _shifts = ['morning', 'evening', 'both'];

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _locationController.dispose();
    _rateController.dispose();
    _dailyLitersController.dispose();
    _dailyMlController.dispose();
    super.dispose();
  }

  void _initFromCustomer(Customer customer) {
    _nameController.text = customer.fullName ?? '';
    _phoneController.text = customer.phone ?? '';
    _locationController.text = customer.location ?? '';
    _rateController.text = customer.ratePerLiter.toString();
    _dailyLitersController.text = customer.dailyQuantityLiters.toString();
    _dailyMlController.text = customer.dailyQuantityMl.toString();
    _selectedSellerId = customer.sellerId;
    _initialSellerId = customer.sellerId;
    _selectedRouteId = customer.routeId;
    _initialRouteId = customer.routeId;
    _selectedRouteName = customer.routeName;
    _deliverySequence =
        customer.deliverySequence < 0 ? 0 : customer.deliverySequence;
    _deliveryShift =
        _shifts.contains(customer.deliveryShift) ? customer.deliveryShift : 'morning';
    _milkType = _milkTypes.contains(customer.milkType) ? customer.milkType : 'cow';
    _status = _statuses.contains(customer.status) ? customer.status : 'active';
    _isInitialized = true;
  }

  Future<void> _save(String profileId) async {
    if (!_formKey.currentState!.validate()) return;

    final liters = double.tryParse(_dailyLitersController.text.trim()) ?? 0;
    final ml = double.tryParse(_dailyMlController.text.trim()) ?? 0;
    if (MilkUtils.toDecimal(liters, ml) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Daily quantity must be greater than 0'),
          backgroundColor: AppTheme.error,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final repo = ref.read(customerRepositoryProvider);
      await repo.updateCustomerProfileAndDetails(
        customerId: widget.customerId,
        profileId: profileId,
        fullName: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        sellerId: _selectedSellerId,
        routeId: _selectedRouteId,
        routeName: _selectedRouteName,
        deliverySequence: _deliverySequence,
        deliveryShift: _deliveryShift,
        location: _locationController.text.trim().isEmpty
            ? null
            : _locationController.text.trim(),
        milkType: _milkType,
        ratePerLiter: double.tryParse(_rateController.text.trim()) ?? 0,
        dailyQuantityLiters: liters,
        dailyQuantityMl: ml,
        status: _status,
      );

      if (_initialRouteId != null && _selectedRouteId == null) {
        await repo.updateCustomer(
          widget.customerId,
          {'route_id': null, 'route_name': null},
        );
      }

      ref.invalidate(allCustomersProvider);
      ref.invalidate(customerByIdProvider(widget.customerId));
      ref.invalidate(allRoutesProvider);
      ref.invalidate(customerCountProvider);

      if (_initialRouteId != null && _initialRouteId!.isNotEmpty) {
        ref.invalidate(customersByRouteProvider(_initialRouteId!));
      }
      if (_selectedRouteId != null &&
          _selectedRouteId!.isNotEmpty &&
          _selectedRouteId != _initialRouteId) {
        ref.invalidate(customersByRouteProvider(_selectedRouteId!));
      }
      if (_initialSellerId != null && _initialSellerId!.isNotEmpty) {
        ref.invalidate(customersBySellerProvider(_initialSellerId!));
      }
      if (_selectedSellerId != null &&
          _selectedSellerId!.isNotEmpty &&
          _selectedSellerId != _initialSellerId) {
        ref.invalidate(customersBySellerProvider(_selectedSellerId!));
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Customer updated successfully'),
            backgroundColor: AppTheme.success,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update customer: $e'),
            backgroundColor: AppTheme.error,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customerAsync = ref.watch(customerByIdProvider(widget.customerId));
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
          'Edit Customer',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: customerAsync.when(
          data: (customer) {
            if (customer == null) {
              return const Center(child: Text('Customer not found'));
            }
            if (!_isInitialized) {
              _initFromCustomer(customer);
            }

            // Match route by name once if routeId was null and routeName is present
            routesAsync.whenData((routes) {
              if (!_didAutoMatchRoute &&
                  _selectedRouteId == null &&
                  _selectedRouteName != null &&
                  _selectedRouteName!.trim().isNotEmpty) {
                _didAutoMatchRoute = true;
                final match = routes.where(
                  (r) =>
                      r.name.toLowerCase() ==
                      _selectedRouteName!.trim().toLowerCase(),
                );
                if (match.isNotEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted && _selectedRouteId == null) {
                      setState(() {
                        _selectedRouteId = match.first.id;
                        _selectedRouteName = match.first.name;
                      });
                    }
                  });
                }
              }
            });

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Customer Summary Banner Card
                    _buildSummaryBanner(customer),
                    const SizedBox(height: 16),

                    // 2. Profile & Contact Card
                    _buildBentoCard(
                      title: 'Profile & Contact',
                      icon: Icons.person_outline_rounded,
                      children: [
                        _label('Full Name'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          decoration: const InputDecoration(
                            hintText: 'Customer full name',
                            prefixIcon:
                                Icon(Icons.person_outline_rounded, size: 20),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        _label('Phone'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            hintText: '98765 43210',
                            prefixIcon: Icon(Icons.phone_outlined, size: 20),
                          ),
                          validator: (v) =>
                              v == null || v.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        _label('Location / Doorstep Note'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _locationController,
                          decoration: const InputDecoration(
                            hintText: 'Flat / House / Landmark',
                            prefixIcon:
                                Icon(Icons.location_on_outlined, size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 3. Milk Plan & Subscription Card
                    _buildBentoCard(
                      title: 'Milk Plan & Subscription',
                      icon: Icons.water_drop_outlined,
                      children: [
                        _label('Milk Type'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          key: ValueKey('milkType_$_milkType'),
                          initialValue: _milkTypes.contains(_milkType)
                              ? _milkType
                              : 'cow',
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: 'cow',
                              child: Text(
                                'Cow Milk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'buffalo',
                              child: Text(
                                'Buffalo Milk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'mixed',
                              child: Text(
                                'Mixed Milk',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _milkType = v ?? 'cow'),
                        ),
                        const SizedBox(height: 14),
                        _label('Rate (₹/L)'),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _rateController,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            hintText: '60',
                            prefixIcon:
                                Icon(Icons.currency_rupee_rounded, size: 20),
                          ),
                          validator: (v) {
                            final parsed = double.tryParse(v?.trim() ?? '');
                            if (parsed == null || parsed <= 0) {
                              return 'Enter valid rate';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),
                        _label('Daily Quantity'),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _dailyLitersController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Liters',
                                  hintText: '1',
                                ),
                                validator: (v) {
                                  final val = double.tryParse(v?.trim() ?? '');
                                  if (val == null || val < 0) return 'Invalid';
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextFormField(
                                controller: _dailyMlController,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'ml',
                                  hintText: '0',
                                ),
                                validator: (v) {
                                  final val = double.tryParse(v?.trim() ?? '');
                                  if (val == null || val < 0) return 'Invalid';
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        _label('Subscription Status'),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          key: ValueKey('status_$_status'),
                          initialValue: _statuses.contains(_status)
                              ? _status
                              : 'active',
                          isExpanded: true,
                          items: const [
                            DropdownMenuItem(
                              value: 'active',
                              child: Text(
                                'Active',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'paused',
                              child: Text(
                                'Paused',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            DropdownMenuItem(
                              value: 'inactive',
                              child: Text(
                                'Inactive',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                          onChanged: (v) =>
                              setState(() => _status = v ?? 'active'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // 4. Logistics & Routing Card
                    _buildBentoCard(
                      title: 'Logistics & Routing',
                      icon: Icons.alt_route_rounded,
                      children: [
                        _label('Assigned Seller'),
                        const SizedBox(height: 6),
                        sellersAsync.when(
                          data: (sellers) => _buildSellerDropdown(sellers),
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error loading sellers: $e'),
                        ),
                        const SizedBox(height: 14),
                        _label('Delivery Route'),
                        const SizedBox(height: 6),
                        routesAsync.when(
                          data: (routes) => _buildRouteDropdown(routes),
                          loading: () => const LinearProgressIndicator(),
                          error: (e, _) => Text('Error loading routes: $e'),
                        ),
                        const SizedBox(height: 14),
                        _label('Delivery Shift'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _shifts.map((shift) {
                            final selected = _deliveryShift == shift;
                            return ChoiceChip(
                              label: Text(
                                shift[0].toUpperCase() + shift.substring(1),
                                style: GoogleFonts.workSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: selected
                                      ? Colors.white
                                      : AppTheme.textPrimary,
                                ),
                              ),
                              selected: selected,
                              selectedColor: AppTheme.charcoal,
                              backgroundColor: AppTheme.background,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: selected
                                      ? AppTheme.charcoal
                                      : AppTheme.border,
                                ),
                              ),
                              showCheckmark: false,
                              onSelected: (_) =>
                                  setState(() => _deliveryShift = shift),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _label('Delivery Sequence Stop #'),
                                  Text(
                                    'Order on delivery route',
                                    style: GoogleFonts.workSans(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  onPressed: _deliverySequence > 0
                                      ? () => setState(
                                            () => _deliverySequence--,
                                          )
                                      : null,
                                  icon: const Icon(
                                    Icons.remove_circle_outline_rounded,
                                  ),
                                  color: AppTheme.primary,
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.background,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: AppTheme.border),
                                  ),
                                  child: Text(
                                    '#$_deliverySequence',
                                    style: GoogleFonts.workSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.onSurface,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _deliverySequence++),
                                  icon: const Icon(
                                    Icons.add_circle_outline_rounded,
                                  ),
                                  color: AppTheme.primary,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // 5. Primary Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            _isLoading ? null : () => _save(customer.userId),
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
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                'Save Changes',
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
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
        ),
      ),
    );
  }

  Widget _buildSummaryBanner(Customer customer) {
    final initial = (customer.fullName?.trim().isNotEmpty == true)
        ? customer.fullName!.trim()[0].toUpperCase()
        : 'C';
    final milkColor = AppTheme.getMilkColor(_milkType);
    final milkBg = AppTheme.getMilkBgColor(_milkType);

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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: milkBg,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: GoogleFonts.workSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: milkColor,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  customer.fullName ?? 'Customer',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    _pill(
                      _milkType.toUpperCase(),
                      milkColor,
                      milkBg,
                    ),
                    _pill(
                      _status.toUpperCase(),
                      _status == 'active'
                          ? AppTheme.delivered
                          : _status == 'paused'
                              ? AppTheme.warning
                              : AppTheme.error,
                      _status == 'active'
                          ? AppTheme.deliveredBg
                          : _status == 'paused'
                              ? AppTheme.cowMilkBg
                              : AppTheme.skippedBg,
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

  Widget _buildBentoCard({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.border),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppTheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.workSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _buildSellerDropdown(List<Seller> sellers) {
    final validSellerIds = sellers.map((s) => s.id).toSet();
    final safeSellerId = (_selectedSellerId != null &&
            validSellerIds.contains(_selectedSellerId))
        ? _selectedSellerId
        : null;

    return DropdownButtonFormField<String?>(
      key: ValueKey('seller_$safeSellerId'),
      initialValue: safeSellerId,
      isExpanded: true,
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text(
            'Unassigned / Owner Direct',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...sellers.map(
          (seller) => DropdownMenuItem<String?>(
            value: seller.id,
            child: Text(
              '${seller.fullName ?? 'Seller'} (${seller.routeName})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) => setState(() => _selectedSellerId = v),
    );
  }

  Widget _buildRouteDropdown(List<DeliveryRoute> routes) {
    final validRouteIds = routes.map((r) => r.id).toSet();
    final safeRouteId =
        (_selectedRouteId != null && validRouteIds.contains(_selectedRouteId))
            ? _selectedRouteId
            : null;

    return DropdownButtonFormField<String?>(
      key: ValueKey('route_$safeRouteId'),
      initialValue: safeRouteId,
      isExpanded: true,
      items: [
        const DropdownMenuItem<String?>(
          value: null,
          child: Text(
            'No Route Assigned',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ...routes.map(
          (route) => DropdownMenuItem<String?>(
            value: route.id,
            child: Text(
              '${route.name} (${route.shift})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ],
      onChanged: (v) {
        if (v == null) {
          setState(() {
            _selectedRouteId = null;
            _selectedRouteName = null;
          });
          return;
        }
        final matched = routes.where((r) => r.id == v).toList();
        setState(() {
          _selectedRouteId = v;
          _selectedRouteName = matched.isNotEmpty ? matched.first.name : null;
        });
      },
    );
  }

  Widget _pill(String label, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: GoogleFonts.workSans(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.workSans(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary,
        ),
      );
}
