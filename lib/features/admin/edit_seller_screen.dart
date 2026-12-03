import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../config/theme.dart';
import '../../models/delivery_route.dart';
import '../../models/seller.dart';
import '../../providers/route_provider.dart';
import '../../providers/seller_provider.dart';

class EditSellerScreen extends ConsumerStatefulWidget {
  final String sellerId;

  const EditSellerScreen({super.key, required this.sellerId});

  @override
  ConsumerState<EditSellerScreen> createState() => _EditSellerScreenState();
}

class _EditSellerScreenState extends ConsumerState<EditSellerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _routeController = TextEditingController();
  final _locationController = TextEditingController();
  bool _isLoading = false;
  String _status = 'active';
  bool _isInitialized = false;
  bool _useCustomRouteField = false;

  static const _statuses = {'active', 'inactive'};

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _routeController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _save(String profileId) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(sellerRepositoryProvider).updateSellerProfileAndDetails(
            sellerId: widget.sellerId,
            profileId: profileId,
            fullName: _nameController.text.trim(),
            phone: _phoneController.text.trim(),
            routeName: _routeController.text.trim(),
            location: _locationController.text.trim().isEmpty
                ? null
                : _locationController.text.trim(),
            status: _status,
          );

      ref.invalidate(sellerByIdProvider(widget.sellerId));
      ref.invalidate(allSellersProvider);
      ref.invalidate(hiredSellersProvider);
      ref.invalidate(allRoutesProvider);
      ref.invalidate(sellerCountProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Seller updated successfully'),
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
            content: Text('Failed to update seller: $e'),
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
    final sellerAsync = ref.watch(sellerByIdProvider(widget.sellerId));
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
          'Edit Seller',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: sellerAsync.when(
          data: (seller) {
            if (seller == null) {
              return const Center(child: Text('Seller not found'));
            }
            if (!_isInitialized) {
              _nameController.text = seller.fullName ?? '';
              _phoneController.text = seller.phone ?? '';
              _routeController.text = seller.routeName;
              _locationController.text = seller.location ?? '';
              _status =
                  _statuses.contains(seller.status) ? seller.status : 'active';
              _isInitialized = true;
            }

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Rider Banner Card
                    _buildRiderBanner(seller),
                    const SizedBox(height: 16),

                    // 2. Profile & Route Card
                    Container(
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
                              const Icon(
                                Icons.local_shipping_outlined,
                                size: 18,
                                color: AppTheme.primary,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Profile & Route',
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

                          _label('Full Name'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              hintText: 'Delivery partner name',
                              prefixIcon:
                                  Icon(Icons.person_outline_rounded, size: 20),
                            ),
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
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
                            validator: (v) => v == null || v.trim().isEmpty
                                ? 'Required'
                                : null,
                          ),
                          const SizedBox(height: 14),

                          _label('Assigned Route'),
                          const SizedBox(height: 6),
                          routesAsync.when(
                            data: (routes) => _buildRouteSelector(routes),
                            loading: () => const LinearProgressIndicator(),
                            error: (_, __) => TextFormField(
                              controller: _routeController,
                              decoration: const InputDecoration(
                                hintText: 'Enter route name',
                                prefixIcon:
                                    Icon(Icons.alt_route_rounded, size: 20),
                              ),
                              validator: (v) => v == null || v.trim().isEmpty
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 14),

                          _label('Location (Optional)'),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _locationController,
                            decoration: const InputDecoration(
                              hintText: 'Zone / Sector / Area',
                              prefixIcon:
                                  Icon(Icons.location_on_outlined, size: 20),
                            ),
                          ),
                          const SizedBox(height: 14),

                          _label('Status'),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            key: ValueKey('seller_status_$_status'),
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
                    ),
                    const SizedBox(height: 24),

                    // 3. Primary Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed:
                            _isLoading ? null : () => _save(seller.userId),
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

  Widget _buildRiderBanner(Seller seller) {
    final initial = (seller.fullName?.trim().isNotEmpty == true)
        ? seller.fullName!.trim()[0].toUpperCase()
        : 'S';
    final displayRoute = _routeController.text.trim().isNotEmpty
        ? _routeController.text.trim()
        : seller.routeName;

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
              color: AppTheme.primaryLight,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: GoogleFonts.workSans(
                fontSize: 20,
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
                  seller.fullName ?? 'Delivery Partner',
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.buffaloMilkBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        displayRoute,
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.buffaloMilk,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _status == 'active'
                            ? AppTheme.deliveredBg
                            : AppTheme.skippedBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _status.toUpperCase(),
                        style: GoogleFonts.workSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _status == 'active'
                              ? AppTheme.delivered
                              : AppTheme.error,
                        ),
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

  Widget _buildRouteSelector(List<DeliveryRoute> routes) {
    if (routes.isEmpty || _useCustomRouteField) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: _routeController,
            decoration: const InputDecoration(
              hintText: 'Enter route name',
              prefixIcon: Icon(Icons.alt_route_rounded, size: 20),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Required' : null,
          ),
          if (routes.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _useCustomRouteField = false),
                child: Text(
                  'Choose from saved routes',
                  style: GoogleFonts.workSans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
              ),
            ),
        ],
      );
    }

    final routeNames = <String>[];
    for (final r in routes) {
      final name = r.name.trim();
      if (name.isNotEmpty && !routeNames.contains(name)) {
        routeNames.add(name);
      }
    }

    final currentRoute = _routeController.text.trim();
    final isLegacyCustom =
        currentRoute.isNotEmpty && !routeNames.contains(currentRoute);
    if (isLegacyCustom) {
      routeNames.insert(0, currentRoute);
    }

    const customOptionKey = '__custom_route__';
    final guardedValue =
        routeNames.contains(currentRoute) ? currentRoute : null;

    return DropdownButtonFormField<String>(
      key: ValueKey('seller_route_${guardedValue ?? "none"}'),
      initialValue: guardedValue,
      isExpanded: true,
      decoration: const InputDecoration(
        hintText: 'Select assigned route',
        prefixIcon: Icon(Icons.alt_route_rounded, size: 20),
      ),
      items: [
        ...routeNames.map(
          (name) => DropdownMenuItem<String>(
            value: name,
            child: Text(
              isLegacyCustom && name == currentRoute
                  ? '$name (Legacy)'
                  : name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        const DropdownMenuItem<String>(
          value: customOptionKey,
          child: Text(
            'Enter custom route...',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
      onChanged: (v) {
        if (v == customOptionKey) {
          setState(() => _useCustomRouteField = true);
          return;
        }
        if (v != null) {
          setState(() => _routeController.text = v);
        }
      },
      validator: (v) =>
          _routeController.text.trim().isEmpty ? 'Required' : null,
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
