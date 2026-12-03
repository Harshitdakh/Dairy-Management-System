class MilkSale {
  final String id;
  final String sellerId;
  final String customerId;
  final String milkType;
  final num quantityLiters;
  final num quantityMl;
  final num totalAmount;
  final DateTime saleDate;
  final String shift;
  final String? notes;
  final DateTime? createdAt;

  // Joined fields
  final String? customerName;
  final String? sellerName;

  MilkSale({
    required this.id,
    required this.sellerId,
    required this.customerId,
    required this.milkType,
    this.quantityLiters = 0,
    this.quantityMl = 0,
    this.totalAmount = 0,
    required this.saleDate,
    this.shift = 'morning',
    this.notes,
    this.createdAt,
    this.customerName,
    this.sellerName,
  });

  factory MilkSale.fromJson(Map<String, dynamic> json) {
    final customer = json['customers'] as Map<String, dynamic>?;
    String? customerName;
    if (customer != null && customer['profiles'] != null) {
      customerName =
          (customer['profiles'] as Map<String, dynamic>)['full_name'] as String?;
    }
    return MilkSale(
      id: json['id'] as String,
      sellerId: json['seller_id'] as String,
      customerId: json['customer_id'] as String,
      milkType: json['milk_type'] as String,
      quantityLiters: json['quantity_liters'] ?? 0,
      quantityMl: json['quantity_ml'] ?? 0,
      totalAmount: json['total_amount'] ?? 0,
      saleDate: DateTime.parse(json['sale_date'] as String),
      shift: (json['shift'] as String?) ?? 'morning',
      notes: json['notes'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      customerName: customerName,
    );
  }

  Map<String, dynamic> toJson() => {
        'seller_id': sellerId,
        'customer_id': customerId,
        'milk_type': milkType,
        'quantity_liters': quantityLiters,
        'quantity_ml': quantityMl,
        'total_amount': totalAmount,
        'sale_date': saleDate.toIso8601String().split('T')[0],
        'shift': shift,
        'notes': notes,
      };

  double get totalLiters =>
      quantityLiters.toDouble() + (quantityMl.toDouble() / 1000);

  double get rate =>
      totalLiters > 0 ? totalAmount.toDouble() / totalLiters : 0.0;

  MilkSale copyWith({
    String? id,
    String? sellerId,
    String? customerId,
    String? milkType,
    num? quantityLiters,
    num? quantityMl,
    num? totalAmount,
    DateTime? saleDate,
    String? shift,
    String? notes,
    DateTime? createdAt,
    String? customerName,
    String? sellerName,
  }) {
    return MilkSale(
      id: id ?? this.id,
      sellerId: sellerId ?? this.sellerId,
      customerId: customerId ?? this.customerId,
      milkType: milkType ?? this.milkType,
      quantityLiters: quantityLiters ?? this.quantityLiters,
      quantityMl: quantityMl ?? this.quantityMl,
      totalAmount: totalAmount ?? this.totalAmount,
      saleDate: saleDate ?? this.saleDate,
      shift: shift ?? this.shift,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      customerName: customerName ?? this.customerName,
      sellerName: sellerName ?? this.sellerName,
    );
  }
}
