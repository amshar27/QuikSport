import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/booking_qr_code.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../../widgets/status_badge.dart';
import 'edit_booking_screen.dart';

class BookingDetailScreen extends StatefulWidget {
  final User user;
  final Booking booking;
  final List<Booking>? eventBookings;

  const BookingDetailScreen({
    super.key,
    required this.user,
    required this.booking,
    this.eventBookings,
  });

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  late Booking _booking;
  List<Booking>? _eventBookings;
  List<BookingAddon> _addons = [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _booking = widget.booking;
    _eventBookings = widget.eventBookings;
    _loadAddons();
  }

  Future<void> _loadAddons() async {
    try {
      final list = await SupabaseService.instance.getBookingAddons(_booking.id!);
      if (!mounted) return;
      setState(() {
        _addons = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  bool get _isEvent => _eventBookings != null && _eventBookings!.length > 1;

  bool get _isFuture {
    final now = DateTime.now();
    return _booking.bookingDate.isAfter(DateTime(now.year, now.month, now.day - 1));
  }

  bool get _canEdit => !_isEvent && _booking.status == 'confirmed' && _isFuture;

  bool get _canCancel => _booking.status == 'confirmed' && _isFuture;

  Future<void> _cancel() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(_isEvent ? 'Cancel event?' : 'Cancel booking?'),
        content: Text(_isEvent
            ? 'All courts in this event will be cancelled. This cannot be undone.'
            : 'This booking will be cancelled. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel Booking'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    setState(() => _busy = true);
    try {
      if (_isEvent) {
        await SupabaseService.instance.cancelEventBookings(_booking.eventGroupId!);
      } else {
        await SupabaseService.instance.cancelBooking(_booking.id!);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.courtGreen,
          content: Text('Booking cancelled.'),
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Failed to cancel: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEE, d MMM yyyy').format(_booking.bookingDate);
    return Scaffold(
      appBar: AppBar(title: Text(_isEvent ? 'Event Details' : 'Booking Details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.courtGreen))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _headerCard(dateStr),
                    const SizedBox(height: 14),
                    _detailsCard(dateStr),
                    if (_addons.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      _addonsCard(),
                    ],
                    const SizedBox(height: 14),
                    BookingQrCode(qrData: _buildQrData()),
                    const SizedBox(height: 24),
                    if (_canEdit)
                      PrimaryButton(
                        label: 'Edit Booking',
                        icon: Icons.edit_outlined,
                        onPressed: _busy
                            ? null
                            : () async {
                                final updated = await Navigator.push<Booking>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => EditBookingScreen(
                                      user: widget.user,
                                      booking: _booking,
                                    ),
                                  ),
                                );
                                if (updated != null) {
                                  setState(() => _booking = updated);
                                  await _loadAddons();
                                }
                              },
                      ),
                    if (_canEdit) const SizedBox(height: 12),
                    if (_canCancel)
                      PrimaryButton(
                        label: _isEvent ? 'Cancel Event' : 'Cancel Booking',
                        icon: Icons.cancel_outlined,
                        variant: PrimaryButtonVariant.destructive,
                        loading: _busy,
                        onPressed: _busy ? null : _cancel,
                      ),
                    if (!_canCancel && !_canEdit)
                      SecondaryButton(
                        label: 'Back',
                        onPressed: () => Navigator.pop(context),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _headerCard(String dateStr) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.courtGreen, AppColors.courtGreenDark],
        ),
        borderRadius: BorderRadius.circular(16),
        border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (_isEvent && _booking.eventName != null)
                Expanded(
                  child: Text(
                    _booking.eventName!,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.shuttleWhite),
                  ),
                )
              else
                Expanded(
                  child: Text(
                    _booking.courtName ?? 'Court #${_booking.courtId}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.shuttleWhite),
                  ),
                ),
              StatusBadge.forBookingStatus(_booking.status),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _isEvent
                ? '${_eventBookings!.length} courts · $dateStr'
                : (_booking.courtType ?? ''),
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.shuttleWhite.withValues(alpha: 0.85)),
          ),
        ],
      ),
    );
  }

  Widget _detailsCard(String dateStr) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _row('Booking ID', '#${_booking.id}'),
          if (_isEvent)
            _row('Courts', _eventBookings!.map((b) => b.courtName ?? 'Court #${b.courtId}').join(', '))
          else
            _row('Court', _booking.courtName ?? 'Court #${_booking.courtId}'),
          _row('Date', dateStr),
          _row('Time', '${_booking.startTime} – ${_booking.endTime}'),
          _row('Duration', _formatHours(_booking.durationHours)),
          const Divider(height: 20),
          _row('Base', 'RM ${_booking.basePrice.toStringAsFixed(2)}'),
          if (_booking.addonsTotal > 0)
            _row('Add-ons', 'RM ${_booking.addonsTotal.toStringAsFixed(2)}'),
          if (_booking.discountAmount > 0)
            _row('Discount', '- RM ${_booking.discountAmount.toStringAsFixed(2)}', valueColor: AppColors.success),
          Row(
            children: [
              Text('Total', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(
                'RM ${(_isEvent ? _eventBookings!.fold<double>(0, (s, b) => s + b.totalAmount) : _booking.totalAmount).toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.courtGreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _addonsCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Add-ons', style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          for (final a in _addons)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.courtGreen, size: 16),
                  const SizedBox(width: 8),
                  Expanded(child: Text(a.addon?.addonName ?? 'Add-on #${a.addonId}', style: Theme.of(context).textTheme.bodyMedium)),
                  Text('RM ${a.subtotal.toStringAsFixed(2)}', style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w600)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  String _buildQrData() {
    if (_isEvent && _eventBookings != null) {
      return jsonEncode({
        'event_group_id': _booking.eventGroupId,
        'event_name': _booking.eventName,
        'user_id': _booking.userId,
        'courts': _eventBookings!.map((b) => b.courtName ?? 'Court #${b.courtId}').toList(),
        'date': _booking.bookingDate.toIso8601String().substring(0, 10),
        'start_time': _booking.startTime,
        'end_time': _booking.endTime,
        'total': _eventBookings!.fold<double>(0, (s, b) => s + b.totalAmount),
      });
    }
    return jsonEncode({
      'booking_id': _booking.id,
      'user_id': _booking.userId,
      'court': _booking.courtName ?? 'Court #${_booking.courtId}',
      'date': _booking.bookingDate.toIso8601String().substring(0, 10),
      'start_time': _booking.startTime,
      'end_time': _booking.endTime,
      'total': _booking.totalAmount,
    });
  }

  Widget _row(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 110, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: valueColor)),
          ),
        ],
      ),
    );
  }

  String _formatHours(double h) {
    if (h <= 0) return '—';
    if (h.truncateToDouble() == h) return '${h.toInt()} hr${h == 1 ? '' : 's'}';
    final hours = h.floor();
    final mins = ((h - hours) * 60).round();
    return '${hours}h ${mins}m';
  }
}
