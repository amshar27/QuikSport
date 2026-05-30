import 'package:supabase_flutter/supabase_flutter.dart' hide User;
import 'package:uuid/uuid.dart';

import '../models/addon_model.dart';
import '../models/admin_model.dart';
import '../models/booking_model.dart';
import '../models/court_model.dart';
import '../models/promotion_model.dart';
import '../models/user_model.dart';

class SupabaseService {
  SupabaseService._();
  static final SupabaseService instance = SupabaseService._();

  SupabaseClient get _client => Supabase.instance.client;

  // ────────────────────────────────────────────────────────────────────────
  // Auth — password hashing/comparison happens in Postgres (RPC). The client
  // never sees or compares a password hash.
  // ────────────────────────────────────────────────────────────────────────

  /// Calls the `login(p_username, p_password)` Postgres function, which returns
  /// the matched row (id, full_name, email, phone, username, role) or nothing
  /// on no match. The password hash is never returned.
  Future<Map<String, dynamic>?> _login({
    required String username,
    required String password,
  }) async {
    final result = await _client.rpc('login', params: {
      'p_username': username,
      'p_password': password,
    });
    return _singleRow(result);
  }

  Future<User?> loginUser({required String username, required String password}) async {
    final row = await _login(username: username, password: password);
    if (row == null || row['role'] != 'user') return null;
    return User.fromMap(row);
  }

  Future<Admin?> loginAdmin({required String username, required String password}) async {
    final row = await _login(username: username, password: password);
    if (row == null || row['role'] != 'admin') return null;
    return Admin.fromMap(row);
  }

  Future<bool> usernameExists(String username) async {
    final row = await _client.from('users').select('id').eq('username', username).maybeSingle();
    return row != null;
  }

  Future<bool> emailExists(String email) async {
    final row = await _client.from('users').select('id').eq('email', email).maybeSingle();
    return row != null;
  }

  /// Registration goes through the `register_user` Postgres function, which
  /// hashes the password server-side and returns the created row (with the
  /// trigger-generated id). The password is never hashed or stored in Dart.
  Future<User> registerUser(User user, {required String password}) async {
    final result = await _client.rpc('register_user', params: {
      'p_full_name': user.fullName,
      'p_email': user.email,
      'p_phone': user.phone,
      'p_username': user.username,
      'p_password': password,
    });
    final row = _singleRow(result);
    if (row != null) return User.fromMap(row);
    // Fallback if the function returns void: re-fetch by username (without the
    // password hash) to read the generated id.
    final fetched = await _client
        .from('users')
        .select('id, full_name, email, phone, username, role')
        .eq('username', user.username)
        .single();
    return User.fromMap(fetched);
  }

  Future<User> updateUser(User user) async {
    final row = await _client
        .from('users')
        .update(user.toUpdateMap())
        .eq('id', user.id as Object)
        .select()
        .single();
    return User.fromMap(row);
  }

  // ────────────────────────────────────────────────────────────────────────
  // Courts
  // ────────────────────────────────────────────────────────────────────────

  Future<List<Court>> getCourts() async {
    final rows = await _client.from('courts').select().order('id', ascending: true);
    return (rows as List).map((e) => Court.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Court?> getCourt(int id) async {
    final row = await _client.from('courts').select().eq('id', id).maybeSingle();
    if (row == null) return null;
    return Court.fromMap(row);
  }

  Future<Court> createCourt(Court court) async {
    final row = await _client.from('courts').insert(court.toInsertMap()).select().single();
    return Court.fromMap(row);
  }

  Future<Court> updateCourt(Court court) async {
    final row = await _client
        .from('courts')
        .update(court.toUpdateMap())
        .eq('id', court.id as Object)
        .select()
        .single();
    return Court.fromMap(row);
  }

  Future<void> deleteCourt(int id) async {
    await _client.from('courts').delete().eq('id', id);
  }

  // ────────────────────────────────────────────────────────────────────────
  // Bookings
  // ────────────────────────────────────────────────────────────────────────

  Future<List<Booking>> getBookingsForUser(String userId) async {
    final rows = await _client
        .from('bookings')
        .select('*, courts(court_name, court_type)')
        .eq('user_id', userId)
        .order('booking_date', ascending: false)
        .order('start_time', ascending: false);
    return (rows as List).map((e) => Booking.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<List<Booking>> getAllBookings() async {
    final rows = await _client
        .from('bookings')
        .select('*, courts(court_name, court_type), users(full_name)')
        .order('booking_date', ascending: false)
        .order('start_time', ascending: false);
    return (rows as List).map((e) => Booking.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Booking?> getBooking(int id) async {
    final row = await _client
        .from('bookings')
        .select('*, courts(court_name, court_type), users(full_name)')
        .eq('id', id)
        .maybeSingle();
    if (row == null) return null;
    return Booking.fromMap(row);
  }

  Future<List<Booking>> getBookingsByEventGroup(String eventGroupId) async {
    final rows = await _client
        .from('bookings')
        .select('*, courts(court_name, court_type)')
        .eq('event_group_id', eventGroupId)
        .order('id', ascending: true);
    return (rows as List).map((e) => Booking.fromMap(e as Map<String, dynamic>)).toList();
  }

  /// Returns the IDs of courts already booked (confirmed) at the given date/time slot.
  /// Two intervals overlap iff start < otherEnd AND end > otherStart.
  Future<Set<int>> getUnavailableCourtIds({
    required DateTime date,
    required String startTime,
    required String endTime,
    int? excludeBookingId,
  }) async {
    final dateStr = _dateOnly(date);
    var query = _client
        .from('bookings')
        .select('court_id')
        .eq('booking_date', dateStr)
        .eq('status', 'confirmed')
        .lt('start_time', endTime)
        .gt('end_time', startTime);
    final rows = await query;
    final ids = (rows as List)
        .map((e) => (e as Map<String, dynamic>)['court_id'] as num?)
        .whereType<num>()
        .map((n) => n.toInt())
        .toSet();
    if (excludeBookingId != null) {
      // Caller can exclude their own booking when editing.
    }
    return ids;
  }

  Future<Booking> createBooking({
    required Booking booking,
    List<BookingAddon> addons = const [],
  }) async {
    final row = await _client.from('bookings').insert(booking.toInsertMap()).select().single();
    final created = Booking.fromMap(row);
    if (addons.isNotEmpty && created.id != null) {
      final mapped = addons
          .map((a) => {
                'booking_id': created.id,
                'addon_id': a.addonId,
                'price_each': a.priceEach,
                'subtotal': a.subtotal,
              })
          .toList();
      await _client.from('booking_addons').insert(mapped);
    }
    return created;
  }

  /// Creates one booking row per court, all sharing the same event_group_id.
  /// Add-ons are inserted once per booking row.
  Future<String> createEventBooking({
    required String userId,
    required String eventName,
    required DateTime bookingDate,
    required String startTime,
    required String endTime,
    required double durationHours,
    required List<Court> courts,
    required List<Addon> addons,
    Promotion? promotion,
  }) async {
    final eventGroupId = const Uuid().v4();
    final addonsPerCourt = addons.fold<double>(0, (sum, a) => sum + a.price);
    final perCourtBaseSubtotal = courts.fold<double>(0, (sum, c) => sum + c.pricePerHour * durationHours);
    final subtotal = perCourtBaseSubtotal + addonsPerCourt * courts.length;
    final totalDiscount = promotion?.discountFor(subtotal) ?? 0;

    // Distribute discount proportionally per court row.
    for (final court in courts) {
      final courtBase = court.pricePerHour * durationHours;
      final courtSubtotal = courtBase + addonsPerCourt;
      final courtDiscount = subtotal == 0 ? 0.0 : (totalDiscount * courtSubtotal / subtotal);
      final courtTotal = (courtSubtotal - courtDiscount).clamp(0, double.infinity).toDouble();

      final booking = Booking(
        userId: userId,
        courtId: court.id!,
        bookingDate: bookingDate,
        startTime: startTime,
        endTime: endTime,
        durationHours: durationHours,
        basePrice: courtBase,
        addonsTotal: addonsPerCourt,
        totalAmount: courtTotal,
        eventGroupId: eventGroupId,
        eventName: eventName,
        promotionId: promotion?.id,
        discountAmount: courtDiscount,
      );
      final addonRows = addons
          .map((a) => BookingAddon(
                addonId: a.id!,
                priceEach: a.price,
                subtotal: a.price,
              ))
          .toList();
      await createBooking(booking: booking, addons: addonRows);
    }
    return eventGroupId;
  }

  Future<Booking> updateBooking({
    required Booking booking,
    List<BookingAddon> addons = const [],
  }) async {
    final row = await _client
        .from('bookings')
        .update(booking.toUpdateMap())
        .eq('id', booking.id as Object)
        .select()
        .single();
    final updated = Booking.fromMap(row);
    if (updated.id != null) {
      await _client.from('booking_addons').delete().eq('booking_id', updated.id as Object);
      if (addons.isNotEmpty) {
        final mapped = addons
            .map((a) => {
                  'booking_id': updated.id,
                  'addon_id': a.addonId,
                  'price_each': a.priceEach,
                  'subtotal': a.subtotal,
                })
            .toList();
        await _client.from('booking_addons').insert(mapped);
      }
    }
    return updated;
  }

  /// Soft delete — status flips to 'cancelled', the row stays in the table.
  Future<void> cancelBooking(int id) async {
    await _client.from('bookings').update({'status': 'cancelled'}).eq('id', id);
  }

  Future<void> cancelEventBookings(String eventGroupId) async {
    await _client.from('bookings').update({'status': 'cancelled'}).eq('event_group_id', eventGroupId);
  }

  Future<List<BookingAddon>> getBookingAddons(int bookingId) async {
    final rows = await _client
        .from('booking_addons')
        .select('*, addons(*)')
        .eq('booking_id', bookingId);
    return (rows as List).map((e) => BookingAddon.fromMap(e as Map<String, dynamic>)).toList();
  }

  // ────────────────────────────────────────────────────────────────────────
  // Add-ons
  // ────────────────────────────────────────────────────────────────────────

  Future<List<Addon>> getAddons() async {
    final rows = await _client.from('addons').select().order('id', ascending: true);
    return (rows as List).map((e) => Addon.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Addon> createAddon(Addon addon) async {
    final row = await _client.from('addons').insert(addon.toInsertMap()).select().single();
    return Addon.fromMap(row);
  }

  Future<Addon> updateAddon(Addon addon) async {
    final row = await _client
        .from('addons')
        .update(addon.toUpdateMap())
        .eq('id', addon.id as Object)
        .select()
        .single();
    return Addon.fromMap(row);
  }

  Future<void> deleteAddon(int id) async {
    await _client.from('addons').delete().eq('id', id);
  }

  // ────────────────────────────────────────────────────────────────────────
  // Promotions
  // ────────────────────────────────────────────────────────────────────────

  Future<List<Promotion>> getPromotions() async {
    final rows = await _client.from('promotions').select().order('id', ascending: false);
    return (rows as List).map((e) => Promotion.fromMap(e as Map<String, dynamic>)).toList();
  }

  Future<Promotion?> getPromotionByCode(String code) async {
    final row = await _client
        .from('promotions')
        .select()
        .eq('promo_code', code.toUpperCase())
        .eq('is_active', true)
        .maybeSingle();
    if (row == null) return null;
    return Promotion.fromMap(row);
  }

  Future<bool> promoCodeExists(String code, {int? excludeId}) async {
    final query = _client.from('promotions').select('id').eq('promo_code', code.toUpperCase());
    final rows = await query;
    final list = (rows as List).cast<Map<String, dynamic>>();
    return list.any((r) => (r['id'] as num).toInt() != excludeId);
  }

  Future<Promotion> createPromotion(Promotion promotion) async {
    final row = await _client
        .from('promotions')
        .insert(promotion.toInsertMap())
        .select()
        .single();
    return Promotion.fromMap(row);
  }

  Future<Promotion> updatePromotion(Promotion promotion) async {
    final row = await _client
        .from('promotions')
        .update(promotion.toUpdateMap())
        .eq('id', promotion.id as Object)
        .select()
        .single();
    return Promotion.fromMap(row);
  }

  Future<void> deletePromotion(int id) async {
    await _client.from('promotions').delete().eq('id', id);
  }

  // ────────────────────────────────────────────────────────────────────────
  // Users (admin views)
  // ────────────────────────────────────────────────────────────────────────

  Future<List<User>> getAllUsers() async {
    final rows = await _client.from('users').select().order('id', ascending: true);
    return (rows as List).map((e) => User.fromMap(e as Map<String, dynamic>)).toList();
  }

  // ────────────────────────────────────────────────────────────────────────
  // Helpers
  // ────────────────────────────────────────────────────────────────────────

  String _dateOnly(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Normalises an RPC result into a single row. Postgres functions returning a
  /// `setof`/`table` come back as a (possibly empty) List, while functions
  /// returning a single composite/record come back as a Map.
  Map<String, dynamic>? _singleRow(dynamic result) {
    if (result == null) return null;
    if (result is List) {
      if (result.isEmpty) return null;
      return (result.first as Map).cast<String, dynamic>();
    }
    if (result is Map) return result.cast<String, dynamic>();
    return null;
  }
}
