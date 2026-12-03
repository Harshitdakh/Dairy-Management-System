class DailyReconciliation {
  final double intakeVolume;
  final double deliveredVolume;
  final double variance;
  final String status; // 'balanced' | 'surplus' | 'shortage'
  final DateTime? date;

  const DailyReconciliation({
    required this.intakeVolume,
    required this.deliveredVolume,
    required this.variance,
    required this.status,
    this.date,
  });

  factory DailyReconciliation.calculate({
    required double intakeVolume,
    required double deliveredVolume,
    DateTime? date,
  }) {
    final variance = (intakeVolume - deliveredVolume);
    final String status;
    // Account for minor floating-point precision differences
    if (variance.abs() < 0.001) {
      status = 'balanced';
    } else if (variance > 0) {
      status = 'surplus';
    } else {
      status = 'shortage';
    }

    return DailyReconciliation(
      intakeVolume: intakeVolume,
      deliveredVolume: deliveredVolume,
      variance: variance,
      status: status,
      date: date,
    );
  }

  bool get isBalanced => status == 'balanced';
  bool get hasSurplus => status == 'surplus';
  bool get hasShortage => status == 'shortage';

  Map<String, dynamic> toJson() => {
        'intake_volume': intakeVolume,
        'delivered_volume': deliveredVolume,
        'variance': variance,
        'status': status,
        if (date != null) 'date': date!.toIso8601String().split('T')[0],
      };

  factory DailyReconciliation.fromJson(Map<String, dynamic> json) {
    return DailyReconciliation(
      intakeVolume: (json['intake_volume'] as num?)?.toDouble() ?? 0.0,
      deliveredVolume: (json['delivered_volume'] as num?)?.toDouble() ?? 0.0,
      variance: (json['variance'] as num?)?.toDouble() ?? 0.0,
      status: (json['status'] as String?) ?? 'balanced',
      date: json['date'] != null
          ? DateTime.tryParse(json['date'] as String)
          : null,
    );
  }
}
