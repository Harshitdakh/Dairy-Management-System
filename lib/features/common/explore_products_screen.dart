import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config/theme.dart';

class ExploreProductsScreen extends StatelessWidget {
  const ExploreProductsScreen({super.key});

  static const List<_Product> _products = [
    _Product(
      name: 'Fresh Cow Milk',
      description: 'Pure cow milk, delivered daily',
      price: '₹60/L',
      tag: 'COW MILK',
      icon: Icons.water_drop_rounded,
      color: AppTheme.cowMilk,
      bgColor: AppTheme.cowMilkBg,
    ),
    _Product(
      name: 'Buffalo Milk',
      description: 'Rich & creamy buffalo milk',
      price: '₹70/L',
      tag: 'BUFFALO',
      icon: Icons.water_drop_rounded,
      color: AppTheme.buffaloMilk,
      bgColor: AppTheme.buffaloMilkBg,
    ),
    _Product(
      name: 'Mixed Milk',
      description: 'Blend of cow & buffalo',
      price: '₹65/L',
      tag: 'BALANCED',
      icon: Icons.water_drop_outlined,
      color: AppTheme.primary,
      bgColor: AppTheme.primaryLight,
    ),
    _Product(
      name: 'Paneer',
      description: 'Fresh cottage cheese',
      price: '₹320/kg',
      tag: 'DAIRY',
      icon: Icons.restaurant_rounded,
      color: AppTheme.error,
      bgColor: AppTheme.skippedBg,
    ),
    _Product(
      name: 'Curd',
      description: 'Thick homemade curd',
      price: '₹50/kg',
      tag: 'PROBIOTIC',
      icon: Icons.soup_kitchen_rounded,
      color: AppTheme.delivered,
      bgColor: AppTheme.deliveredBg,
    ),
    _Product(
      name: 'Desi Ghee',
      description: 'Pure bilona desi ghee',
      price: '₹600/L',
      tag: 'PURE A2',
      icon: Icons.local_fire_department_rounded,
      color: AppTheme.cowMilk,
      bgColor: AppTheme.cowMilkBg,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          'Explore Products',
          style: GoogleFonts.workSans(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 14,
            crossAxisSpacing: 14,
            mainAxisExtent: 220,
          ),
          itemCount: _products.length,
          itemBuilder: (context, index) {
            final p = _products[index];
            return Container(
              padding: const EdgeInsets.all(14),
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
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: p.bgColor,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(p.icon, color: p.color, size: 22),
                      ),
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: p.bgColor,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            p.tag,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.workSans(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: p.color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    p.name,
                    style: GoogleFonts.workSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: AppTheme.onSurface,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.description,
                    style: GoogleFonts.workSans(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      p.price,
                      style: GoogleFonts.workSans(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Product {
  final String name;
  final String description;
  final String price;
  final String tag;
  final IconData icon;
  final Color color;
  final Color bgColor;

  const _Product({
    required this.name,
    required this.description,
    required this.price,
    required this.tag,
    required this.icon,
    required this.color,
    required this.bgColor,
  });
}
