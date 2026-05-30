class Court {
  final int? id;
  final String courtName;
  final String courtType;
  final double pricePerHour;
  final int capacity;
  final String facilities;

  const Court({
    this.id,
    required this.courtName,
    required this.courtType,
    required this.pricePerHour,
    this.capacity = 4,
    this.facilities = '',
  });

  factory Court.fromMap(Map<String, dynamic> map) => Court(
        id: (map['id'] as num?)?.toInt(),
        courtName: map['court_name'] as String? ?? '',
        courtType: map['court_type'] as String? ?? '',
        pricePerHour: (map['price_per_hour'] as num?)?.toDouble() ?? 0.0,
        capacity: (map['capacity'] as num?)?.toInt() ?? 4,
        facilities: map['facilities'] as String? ?? '',
      );

  Map<String, dynamic> toInsertMap() => {
        'court_name': courtName,
        'court_type': courtType,
        'price_per_hour': pricePerHour,
        'capacity': capacity,
        'facilities': facilities,
      };

  Map<String, dynamic> toUpdateMap() => toInsertMap();

  Court copyWith({
    int? id,
    String? courtName,
    String? courtType,
    double? pricePerHour,
    int? capacity,
    String? facilities,
  }) {
    return Court(
      id: id ?? this.id,
      courtName: courtName ?? this.courtName,
      courtType: courtType ?? this.courtType,
      pricePerHour: pricePerHour ?? this.pricePerHour,
      capacity: capacity ?? this.capacity,
      facilities: facilities ?? this.facilities,
    );
  }
}
