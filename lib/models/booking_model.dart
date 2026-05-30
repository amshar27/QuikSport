import 'addon_model.dart';

class BookingAddon {
  final int? id;
  final int? bookingId;
  final int addonId;
  final double priceEach;
  final double subtotal;
  final Addon? addon;

  const BookingAddon({
    this.id,
    this.bookingId,
    required this.addonId,
    required this.priceEach,
    required this.subtotal,
    this.addon,
  });

  factory BookingAddon.fromMap(Map<String, dynamic> map) {
    Addon? joined;
    if (map['addons'] is Map<String, dynamic>) {
      joined = Addon.fromMap(map['addons'] as Map<String, dynamic>);
    }
    return BookingAddon(
      id: (map['id'] as num?)?.toInt(),
      bookingId: (map['booking_id'] as num?)?.toInt(),
      addonId: (map['addon_id'] as num?)?.toInt() ?? 0,
      priceEach: (map['price_each'] as num?)?.toDouble() ?? 0.0,
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      addon: joined,
    );
  }

  Map<String, dynamic> toInsertMap() => {
        'booking_id': bookingId,
        'addon_id': addonId,
        'price_each': priceEach,
        'subtotal': subtotal,
      };
}

class Booking {
  final int? id;
  final String userId;
  final int courtId;
  final DateTime bookingDate;
  final String startTime; // HH:mm
  final String endTime;   // HH:mm
  final double durationHours;
  final double basePrice;
  final double addonsTotal;
  final double totalAmount;
  final String status;
  final DateTime? bookedAt;
  final String? eventGroupId;
  final String? eventName;
  final int? promotionId;
  final double discountAmount;

  // Optional joined fields (filled when querying with joins)
  final String? courtName;
  final String? courtType;
  final String? userName;

  const Booking({
    this.id,
    required this.userId,
    required this.courtId,
    required this.bookingDate,
    required this.startTime,
    required this.endTime,
    required this.durationHours,
    required this.basePrice,
    this.addonsTotal = 0,
    required this.totalAmount,
    this.status = 'confirmed',
    this.bookedAt,
    this.eventGroupId,
    this.eventName,
    this.promotionId,
    this.discountAmount = 0,
    this.courtName,
    this.courtType,
    this.userName,
  });

  bool get isCancelled => status == 'cancelled';
  bool get isEvent => eventGroupId != null;

  factory Booking.fromMap(Map<String, dynamic> map) {
    String? joinedCourtName;
    String? joinedCourtType;
    String? joinedUserName;
    if (map['courts'] is Map<String, dynamic>) {
      final c = map['courts'] as Map<String, dynamic>;
      joinedCourtName = c['court_name'] as String?;
      joinedCourtType = c['court_type'] as String?;
    }
    if (map['users'] is Map<String, dynamic>) {
      final u = map['users'] as Map<String, dynamic>;
      joinedUserName = u['full_name'] as String?;
    }
    return Booking(
      id: (map['id'] as num?)?.toInt(),
      userId: map['user_id'] as String? ?? '',
      courtId: (map['court_id'] as num?)?.toInt() ?? 0,
      bookingDate: DateTime.parse(map['booking_date'] as String),
      startTime: _formatTime(map['start_time']),
      endTime: _formatTime(map['end_time']),
      durationHours: (map['duration_hours'] as num?)?.toDouble() ?? 0.0,
      basePrice: (map['base_price'] as num?)?.toDouble() ?? 0.0,
      addonsTotal: (map['addons_total'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      status: map['status'] as String? ?? 'confirmed',
      bookedAt: map['booked_at'] != null ? DateTime.tryParse(map['booked_at'].toString()) : null,
      eventGroupId: map['event_group_id'] as String?,
      eventName: map['event_name'] as String?,
      promotionId: (map['promotion_id'] as num?)?.toInt(),
      discountAmount: (map['discount_amount'] as num?)?.toDouble() ?? 0.0,
      courtName: joinedCourtName,
      courtType: joinedCourtType,
      userName: joinedUserName,
    );
  }

  Map<String, dynamic> toInsertMap() => {
        'user_id': userId,
        'court_id': courtId,
        'booking_date': _dateOnly(bookingDate),
        'start_time': startTime,
        'end_time': endTime,
        'duration_hours': durationHours,
        'base_price': basePrice,
        'addons_total': addonsTotal,
        'total_amount': totalAmount,
        'status': status,
        if (eventGroupId != null) 'event_group_id': eventGroupId,
        if (eventName != null) 'event_name': eventName,
        if (promotionId != null) 'promotion_id': promotionId,
        'discount_amount': discountAmount,
      };

  Map<String, dynamic> toUpdateMap() => {
        'court_id': courtId,
        'booking_date': _dateOnly(bookingDate),
        'start_time': startTime,
        'end_time': endTime,
        'duration_hours': durationHours,
        'base_price': basePrice,
        'addons_total': addonsTotal,
        'total_amount': totalAmount,
        'discount_amount': discountAmount,
        'promotion_id': promotionId,
      };

  static String _formatTime(dynamic raw) {
    if (raw == null) return '00:00';
    final s = raw.toString();
    // Supabase returns 'HH:mm:ss' for time columns
    if (s.length >= 5) return s.substring(0, 5);
    return s;
  }

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Booking copyWith({
    int? id,
    String? userId,
    int? courtId,
    DateTime? bookingDate,
    String? startTime,
    String? endTime,
    double? durationHours,
    double? basePrice,
    double? addonsTotal,
    double? totalAmount,
    String? status,
    DateTime? bookedAt,
    String? eventGroupId,
    String? eventName,
    int? promotionId,
    double? discountAmount,
    String? courtName,
    String? courtType,
    String? userName,
  }) {
    return Booking(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      courtId: courtId ?? this.courtId,
      bookingDate: bookingDate ?? this.bookingDate,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      durationHours: durationHours ?? this.durationHours,
      basePrice: basePrice ?? this.basePrice,
      addonsTotal: addonsTotal ?? this.addonsTotal,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      bookedAt: bookedAt ?? this.bookedAt,
      eventGroupId: eventGroupId ?? this.eventGroupId,
      eventName: eventName ?? this.eventName,
      promotionId: promotionId ?? this.promotionId,
      discountAmount: discountAmount ?? this.discountAmount,
      courtName: courtName ?? this.courtName,
      courtType: courtType ?? this.courtType,
      userName: userName ?? this.userName,
    );
  }
}
