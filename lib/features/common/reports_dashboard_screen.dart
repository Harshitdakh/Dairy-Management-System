import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../config/theme.dart';
import '../../providers/billing_provider.dart';

class ReportsDashboardScreen extends ConsumerWidget {
  const ReportsDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
    final summaryAsync = ref.watch(collectionSummaryProvider(currentMonth));
    final summary =
        summaryAsync.valueOrNull ?? const {'total': 0.0, 'paid': 0.0, 'pending': 0.0};
    final total = summary['total'] ?? 0.0;
    final paid = summary['paid'] ?? 0.0;
    final pending = summary['pending'] ?? 0.0;
    final pct = total > 0 ? ((paid / total) * 100).round() : 0;

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Reports & Finance Hub',
              style: GoogleFonts.workSans(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'हिसाब-किताब एवं रिपोर्ट्स',
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Live Current-Month Hero Card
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(currentMonth),
                      style: GoogleFonts.workSans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppTheme.deliveredBg,
                        borderRadius: BorderRadius.circular(9999),
                      ),
                      child: Text(
                        '$pct% Realized',
                        style: GoogleFonts.workSans(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.delivered,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${total.toStringAsFixed(0)}',
                  style: GoogleFonts.workSans(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    _miniStat('Collected', '₹${paid.toStringAsFixed(0)}',
                        AppTheme.delivered),
                    const SizedBox(width: 10),
                    _miniStat('Pending Dues', '₹${pending.toStringAsFixed(0)}',
                        AppTheme.error),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _tile(
            context,
            icon: Icons.payments_rounded,
            iconBg: AppTheme.deliveredBg,
            iconColor: AppTheme.delivered,
            title: 'Payment & Collections Hub',
            subtitle: 'Collect cash, verify UPI QR & send WhatsApp bills',
            route: '/reports/collections',
          ),
          _tile(
            context,
            icon: Icons.receipt_long_rounded,
            iconBg: AppTheme.primaryLight,
            iconColor: AppTheme.primary,
            title: 'Invoices & Monthly Billing',
            subtitle: 'Month-wise invoices, paid & pending status',
            route: '/reports/monthly-income',
          ),
          _tile(
            context,
            icon: Icons.calendar_month_rounded,
            iconBg: AppTheme.buffaloMilkBg,
            iconColor: AppTheme.cyan,
            title: 'Monthly Milk Calendar',
            subtitle: 'Day-by-day delivery log & itemized statement',
            route: '/calendar',
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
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
              style: GoogleFonts.workSans(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
            Text(
              value,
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

  Widget _tile(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.border),
      ),
      child: ListTile(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: iconColor),
        ),
        title: Text(
          title,
          style: GoogleFonts.workSans(
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: GoogleFonts.workSans(
            fontSize: 12,
            color: AppTheme.textSecondary,
          ),
        ),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
        onTap: () => context.push(route),
      ),
    );
  }
}
