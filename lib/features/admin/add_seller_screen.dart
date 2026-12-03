import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../config/theme.dart';
import '../../core/provision_response_parser.dart';
import '../../providers/seller_provider.dart';
import '../../providers/route_provider.dart';

class AddSellerScreen extends ConsumerStatefulWidget {
  const AddSellerScreen({super.key});

  @override
  ConsumerState<AddSellerScreen> createState() => _AddSellerScreenState();
}

class _AddSellerScreenState extends ConsumerState<AddSellerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _customRouteController = TextEditingController();
  final _locationController = TextEditingController();

  String? _selectedRouteId;
  String _selectedRouteName = '';
  String _selectedShift = 'morning';
  String _selectedVehicle = 'E-Trike';
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _customRouteController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _handleAdd() async {
    if (!_formKey.currentState!.validate()) return;
    final routeNameToSave = _selectedRouteName.isNotEmpty
        ? _selectedRouteName
        : _customRouteController.text.trim();

    if (routeNameToSave.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select or specify a route')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      final client = Supabase.instance.client;
      final res = await client.functions.invoke(
        'admin-provision-user',
        body: {
          'role': 'seller',
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'full_name': _nameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'route_name': routeNameToSave,
          'location': _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
        },
      );

      // If route was selected, associate seller with route
      String? routeWarning;
      String? sellerId;
      if (_selectedRouteId != null) {
        try {
          final parsed = parseProvisionUserResponse(res.data);
          sellerId = parsed.sellerId;
          if (sellerId != null && sellerId.isNotEmpty) {
            final routeRepo = ref.read(routeRepositoryProvider);
            final route = await routeRepo.getRouteById(_selectedRouteId!);
            if (route != null) {
              await routeRepo.updateRoute(route.copyWith(sellerId: sellerId));
            }
          } else {
            routeWarning = 'Partner added, but route linking missed seller ID.';
          }
        } catch (routeErr) {
          routeWarning = 'Partner added, but route linking failed: $routeErr';
        }
      }

      if (mounted) {
        ref.invalidate(allSellersProvider);
        ref.invalidate(sellerCountProvider);
        ref.invalidate(allRoutesProvider);
        if (_selectedRouteId != null) {
          ref.invalidate(routeByIdProvider(_selectedRouteId!));
        }
        if (sellerId != null && sellerId.isNotEmpty) {
          ref.invalidate(routesBySellerProvider(sellerId));
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(routeWarning ?? 'Delivery partner added successfully'),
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
            content: Text('Failed to add delivery partner: $e'),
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
          'Add Delivery Partner',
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
              // Header Card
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
                      child: const Icon(Icons.two_wheeler_rounded,
                          color: AppTheme.primary, size: 24),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rider Provisioning',
                            style: GoogleFonts.workSans(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Assign territory route, shift & vehicle fleet',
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

              // Form fields card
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
                        hintText: 'e.g. Ramesh Kumar',
                        prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Email Address'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        hintText: 'rider@milkhub.com',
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
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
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

                    // Route Selector Dropdown
                    _buildLabel('Assigned Route'),
                    const SizedBox(height: 6),
                    routesAsync.when(
                      data: (routes) {
                        if (routes.isEmpty) {
                          return TextFormField(
                            controller: _customRouteController,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Sector 4 Morning Express',
                              prefixIcon: Icon(Icons.alt_route_rounded, size: 20),
                            ),
                            validator: (v) =>
                                v == null || v.trim().isEmpty ? 'Required' : null,
                          );
                        }

                        return DropdownButtonFormField<String>(
                          initialValue: _selectedRouteId,
                          decoration: const InputDecoration(
                            hintText: 'Select registered route',
                            prefixIcon: Icon(Icons.alt_route_rounded, size: 20),
                          ),
                          items: routes
                              .map((r) => DropdownMenuItem(
                                    value: r.id,
                                    child: Text('${r.name} (${r.shift})'),
                                  ))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              final r = routes.firstWhere((element) => element.id == val);
                              setState(() {
                                _selectedRouteId = val;
                                _selectedRouteName = r.name;
                              });
                            }
                          },
                          validator: (v) => v == null ? 'Please select a route' : null,
                        );
                      },
                      loading: () => const LinearProgressIndicator(),
                      error: (e, _) => Text('$e'),
                    ),
                    const SizedBox(height: 16),

                    // Shift selection tags
                    _buildLabel('Shift Assignment'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildTag('Morning', _selectedShift == 'morning', () {
                          setState(() => _selectedShift = 'morning');
                        }),
                        const SizedBox(width: 8),
                        _buildTag('Evening', _selectedShift == 'evening', () {
                          setState(() => _selectedShift = 'evening');
                        }),
                        const SizedBox(width: 8),
                        _buildTag('Both', _selectedShift == 'both', () {
                          setState(() => _selectedShift = 'both');
                        }),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Vehicle Type tags
                    _buildLabel('Vehicle Type Fleet Tag'),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: ['E-Trike', 'Motorcycle', 'Bicycle', 'Delivery Van']
                          .map((vehicle) => _buildTag(
                                vehicle,
                                _selectedVehicle == vehicle,
                                () => setState(() => _selectedVehicle = vehicle),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),

                    _buildLabel('Depot / City Location (Optional)'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        hintText: 'e.g. Indirapuram Hub, Sector 4',
                        prefixIcon: Icon(Icons.location_on_outlined, size: 20),
                      ),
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
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : Text(
                          'Register Delivery Partner',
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

  Widget _buildTag(String label, bool isSelected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryLight : AppTheme.background,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? AppTheme.primary : AppTheme.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.workSans(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? AppTheme.primary : AppTheme.textPrimary,
          ),
        ),
      ),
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
