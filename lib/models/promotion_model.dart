enum DiscountType { percentage, fixed }

extension DiscountTypeX on DiscountType {
  String get dbValue => switch (this) {
        DiscountType.percentage => 'percentage',
        DiscountType.fixed => 'fixed',
      };

  static DiscountType fromDb(String value) => switch (value) {
        'percentage' => DiscountType.percentage,
        'fixed' => DiscountType.fixed,
        _ => DiscountType.percentage,
      };
}

enum PromotionStatus { active, upcoming, expired }

class Promotion {
  final int? id;
  final String promoName;
  final String promoCode;
  final DiscountType discountType;
  final double discountValue;
  final DateTime startDate;
  final DateTime endDate;
  final String? conditions;
  final bool isActive;

  const Promotion({
    this.id,
    required this.promoName,
    required this.promoCode,
    required this.discountType,
    required this.discountValue,
    required this.startDate,
    required this.endDate,
    this.conditions,
    this.isActive = true,
  });

  factory Promotion.fromMap(Map<String, dynamic> map) => Promotion(
        id: (map['id'] as num?)?.toInt(),
        promoName: map['promo_name'] as String? ?? '',
        promoCode: map['promo_code'] as String? ?? '',
        discountType: DiscountTypeX.fromDb(map['discount_type'] as String? ?? 'percentage'),
        discountValue: (map['discount_value'] as num?)?.toDouble() ?? 0.0,
        startDate: DateTime.parse(map['start_date'] as String),
        endDate: DateTime.parse(map['end_date'] as String),
        conditions: map['conditions'] as String?,
        isActive: map['is_active'] as bool? ?? true,
      );

  Map<String, dynamic> toInsertMap() => {
        'promo_name': promoName,
        'promo_code': promoCode,
        'discount_type': discountType.dbValue,
        'discount_value': discountValue,
        'start_date': _dateOnly(startDate),
        'end_date': _dateOnly(endDate),
        'conditions': conditions,
        'is_active': isActive,
      };

  Map<String, dynamic> toUpdateMap() => toInsertMap();

  PromotionStatus statusFor(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    if (today.isBefore(start)) return PromotionStatus.upcoming;
    if (today.isAfter(end)) return PromotionStatus.expired;
    return PromotionStatus.active;
  }

  double discountFor(double subtotal) {
    if (discountType == DiscountType.percentage) {
      return (subtotal * discountValue / 100).clamp(0, subtotal);
    }
    return discountValue.clamp(0, subtotal);
  }

  String get formattedValue {
    if (discountType == DiscountType.percentage) {
      return '${discountValue.toStringAsFixed(discountValue.truncateToDouble() == discountValue ? 0 : 1)}%';
    }
    return 'RM ${discountValue.toStringAsFixed(2)}';
  }

  String _dateOnly(DateTime d) => '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Promotion copyWith({
    int? id,
    String? promoName,
    String? promoCode,
    DiscountType? discountType,
    double? discountValue,
    DateTime? startDate,
    DateTime? endDate,
    String? conditions,
    bool? isActive,
  }) {
    return Promotion(
      id: id ?? this.id,
      promoName: promoName ?? this.promoName,
      promoCode: promoCode ?? this.promoCode,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      conditions: conditions ?? this.conditions,
      isActive: isActive ?? this.isActive,
    );
  }
}
