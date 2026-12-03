import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/daily_reconciliation.dart';
import '../models/milk_assignment.dart';
import '../models/milk_sale.dart';

class MilkRepository {
  final SupabaseClient _client;

  MilkRepository(this._client);

  // ── Assignments ──

  /// Get all assignments (admin).
  Future<List<MilkAssignment>> getAllAssignments({DateTime? date}) async {
    var query = _client.from('milk_assignments').select();
    if (date != null) {
      query = query.eq('date', date.toIso8601String().split('T')[0]);
    }
    final data = await query.order('created_at', ascending: false);
    return (data as List).map((e) => MilkAssignment.fromJson(e)).toList();
  }

  /// Get assignments for a seller.
  Future<List<MilkAssignment>> getAssignmentsBySeller(String sellerId,
      {DateTime? date}) async {
    var query =
        _client.from('milk_assignments').select().eq('seller_id', sellerId);
    if (date != null) {
      query = query.eq('date', date.toIso8601String().split('T')[0]);
    }
    final data = await query.order('date', ascending: false);
    return (data as List).map((e) => MilkAssignment.fromJson(e)).toList();
  }

  /// Create a milk assignment (admin).
  Future<MilkAssignment> createAssignment({
    required String sellerId,
    required String milkType,
    required num quantityLiters,
    required num quantityMl,
    required num rate,
    required DateTime date,
  }) async {
    final data = await _client.from('milk_assignments').insert({
      'seller_id': sellerId,
      'milk_type': milkType,
      'quantity_liters': quantityLiters,
      'quantity_ml': quantityMl,
      'rate': rate,
      'date': date.toIso8601String().split('T')[0],
    }).select().single();

    return MilkAssignment.fromJson(data);
  }

  // ── Sales ──

  /// Get all sales (admin).
  Future<List<MilkSale>> getAllSales({DateTime? date}) async {
    var query = _client
        .from('milk_sales')
        .select('*, customers(profiles(full_name))');
    if (date != null) {
      query = query.eq('sale_date', date.toIso8601String().split('T')[0]);
    }
    final data = await query.order('created_at', ascending: false);
    return (data as List).map((e) => MilkSale.fromJson(e)).toList();
  }

  /// Get sales by seller.
  Future<List<MilkSale>> getSalesBySeller(String sellerId,
      {DateTime? date}) async {
    var query = _client
        .from('milk_sales')
        .select('*, customers(profiles(full_name))')
        .eq('seller_id', sellerId);
    if (date != null) {
      query = query.eq('sale_date', date.toIso8601String().split('T')[0]);
    }
    final data = await query.order('sale_date', ascending: false);
    return (data as List).map((e) => MilkSale.fromJson(e)).toList();
  }

  /// Get sales for a customer.
  Future<List<MilkSale>> getSalesByCustomer(String customerId,
      {DateTime? date}) async {
    var query = _client
        .from('milk_sales')
        .select()
        .eq('customer_id', customerId);
    if (date != null) {
      query = query.eq('sale_date', date.toIso8601String().split('T')[0]);
    }
    final data = await query.order('sale_date', ascending: false);
    return (data as List).map((e) => MilkSale.fromJson(e)).toList();
  }

  /// Record a new sale (seller).
  Future<MilkSale> recordSale({
    required String sellerId,
    required String customerId,
    required String milkType,
    required num quantityLiters,
    required num quantityMl,
    required num totalAmount,
    required DateTime saleDate,
    String shift = 'morning',
    String? notes,
  }) async {
    final data = await _client.from('milk_sales').insert({
      'seller_id': sellerId,
      'customer_id': customerId,
      'milk_type': milkType,
      'quantity_liters': quantityLiters,
      'quantity_ml': quantityMl,
      'total_amount': totalAmount,
      'sale_date': saleDate.toIso8601String().split('T')[0],
      'shift': shift,
      'notes': notes,
    }).select().single();

    return MilkSale.fromJson(data);
  }

  /// Submit a one-time extra milk request via server-authoritative RPC (customer).
  Future<MilkSale> requestExtraMilk({
    required String milkType,
    required int quantityLiters,
    required int quantityMl,
    required DateTime saleDate,
    String shift = 'morning',
    String? notes,
  }) async {
    final saleId = await _client.rpc(
      'request_extra_milk',
      params: {
        'p_milk_type': milkType,
        'p_quantity_liters': quantityLiters,
        'p_quantity_ml': quantityMl,
        'p_sale_date': saleDate.toIso8601String().split('T')[0],
        'p_shift': shift,
        'p_notes': notes,
      },
    );

    final row = await _client
        .from('milk_sales')
        .select()
        .eq('id', saleId as String)
        .single();
    return MilkSale.fromJson(row);
  }

  // ── Daily Intake vs Delivery Reconciliation ──

  /// Get intake volume from milk assignments for today (or specified date).
  Future<double> getTodayIntakeVolume({
    String? sellerId,
    DateTime? date,
  }) async {
    final targetDate =
        (date ?? DateTime.now()).toIso8601String().split('T')[0];
    var query = _client
        .from('milk_assignments')
        .select('quantity_liters, quantity_ml')
        .eq('date', targetDate);

    if (sellerId != null) {
      query = query.eq('seller_id', sellerId);
    }

    final data = await query;
    double total = 0;
    for (final row in data as List) {
      total += (row['quantity_liters'] as num).toDouble() +
          ((row['quantity_ml'] as num).toDouble() / 1000);
    }
    return total;
  }

  /// Get delivered volume from milk deliveries for today (or specified date).
  Future<double> getTodayDeliveredVolume({
    String? sellerId,
    DateTime? date,
  }) async {
    final targetDate =
        (date ?? DateTime.now()).toIso8601String().split('T')[0];
    var query = _client
        .from('milk_deliveries')
        .select('quantity_liters, quantity_ml')
        .eq('delivery_date', targetDate)
        .eq('status', 'delivered');

    if (sellerId != null) {
      query = query.eq('seller_id', sellerId);
    }

    final data = await query;
    double total = 0;
    for (final row in data as List) {
      total += (row['quantity_liters'] as num).toDouble() +
          ((row['quantity_ml'] as num).toDouble() / 1000);
    }
    return total;
  }

  /// Get daily intake vs delivered reconciliation.
  Future<DailyReconciliation> getDailyReconciliation({
    String? sellerId,
    DateTime? date,
  }) async {
    final targetDate = date ?? DateTime.now();
    final intake =
        await getTodayIntakeVolume(sellerId: sellerId, date: targetDate);
    final delivered =
        await getTodayDeliveredVolume(sellerId: sellerId, date: targetDate);

    return DailyReconciliation.calculate(
      intakeVolume: intake,
      deliveredVolume: delivered,
      date: targetDate,
    );
  }

  // ── Aggregated Stats ──

  /// Get today's total volume sold (all sellers).
  Future<double> getTodayTotalVolume() async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final data = await _client
        .from('milk_sales')
        .select('quantity_liters, quantity_ml')
        .eq('sale_date', today);

    double total = 0;
    for (final row in data as List) {
      total += (row['quantity_liters'] as num).toDouble() +
          ((row['quantity_ml'] as num).toDouble() / 1000);
    }
    return total;
  }

  /// Get today's total revenue.
  Future<double> getTodayRevenue() async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final data = await _client
        .from('milk_sales')
        .select('total_amount')
        .eq('sale_date', today);

    double total = 0;
    for (final row in data as List) {
      total += (row['total_amount'] as num).toDouble();
    }
    return total;
  }

  /// Get total sold by a seller today.
  Future<double> getSellerTodaySold(String sellerId) async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final data = await _client
        .from('milk_sales')
        .select('quantity_liters, quantity_ml')
        .eq('seller_id', sellerId)
        .eq('sale_date', today);

    double total = 0;
    for (final row in data as List) {
      total += (row['quantity_liters'] as num).toDouble() +
          ((row['quantity_ml'] as num).toDouble() / 1000);
    }
    return total;
  }
}
