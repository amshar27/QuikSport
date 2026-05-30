class Addon {
  final int? id;
  final String addonName;
  final String description;
  final double price;

  const Addon({
    this.id,
    required this.addonName,
    this.description = '',
    required this.price,
  });

  factory Addon.fromMap(Map<String, dynamic> map) => Addon(
        id: (map['id'] as num?)?.toInt(),
        addonName: map['addon_name'] as String? ?? '',
        description: map['description'] as String? ?? '',
        price: (map['price'] as num?)?.toDouble() ?? 0.0,
      );

  Map<String, dynamic> toInsertMap() => {
        'addon_name': addonName,
        'description': description,
        'price': price,
      };

  Map<String, dynamic> toUpdateMap() => toInsertMap();

  Addon copyWith({
    int? id,
    String? addonName,
    String? description,
    double? price,
  }) {
    return Addon(
      id: id ?? this.id,
      addonName: addonName ?? this.addonName,
      description: description ?? this.description,
      price: price ?? this.price,
    );
  }
}
