import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/supabase_service.dart';
import '../../models/booking_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';
import '../../widgets/status_badge.dart';

class ManageBookingsScreen extends StatefulWidget {
  const ManageBookingsScreen({super.key});

  @override
  State<ManageBookingsScreen> createState() => _ManageBookingsScreenState();
}

enum _Filter { all, confirmed, cancelled }

class _ManageBookingsScreenState extends State<ManageBookingsScreen> {
  List<Booking> _bookings = [];
  bool _loading = true;
  _Filter _filter = _Filter.all;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getAllBookings();
      if (!mounted) return;
      setState(() {
        _bookings = list;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  List<Booking> get _filtered {
    return _bookings.where((b) {
      final passesStatus = switch (_filter) {
        _Filter.all => true,
        _Filter.confirmed => b.status == 'confirmed',
        _Filter.cancelled => b.status == 'cancelled',
      };
      if (!passesStatus) return false;
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return (b.userName ?? '').toLowerCase().contains(q) ||
          (b.courtName ?? '').toLowerCase().contains(q) ||
          (b.eventName ?? '').toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _viewDetail(Booking b) async {
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.shuttleWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AdminBookingDetail(booking: b),
    );
    if (result == true) _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Manage Bookings')),
      body: RefreshIndicator(
        color: AppColors.courtGreen,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: const InputDecoration(
                hintText: 'Search by user, court, or event',
                prefixIcon: Icon(Icons.search, color: AppColors.courtShadow, size: 20),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                for (final f in _Filter.values)
                  ChoiceChip(
                    label: Text(switch (f) {
                      _Filter.all => 'All',
                      _Filter.confirmed => 'Confirmed',
                      _Filter.cancelled => 'Cancelled',
                    }),
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const ShimmerList(count: 5)
            else if (_filtered.isEmpty)
              const EmptyState(
                icon: Icons.event_busy_outlined,
                title: 'No bookings',
                message: 'Try a different filter or search term.',
              )
            else
              for (final b in _filtered) ...[
                _AdminBookingRow(booking: b, onTap: () => _viewDetail(b)),
                const SizedBox(height: 10),
              ],
          ],
        ),
      ),
    );
  }
}

class _AdminBookingRow extends StatelessWidget {
  final Booking booking;
  final VoidCallback onTap;

  const _AdminBookingRow({required this.booking, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('d MMM yyyy').format(booking.bookingDate);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.courtLine),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    booking.isEvent
                        ? (booking.eventName ?? 'Event')
                        : (booking.courtName ?? 'Court #${booking.courtId}'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                StatusBadge.forBookingStatus(booking.status),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 14, color: AppColors.courtShadow),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    booking.userName ?? 'User #${booking.userId}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Text(
                  'RM ${booking.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(color: AppColors.courtGreen, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.event_outlined, size: 13, color: AppColors.courtShadow),
                const SizedBox(width: 4),
                Text(dateStr, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 10),
                const Icon(Icons.schedule_outlined, size: 13, color: AppColors.courtShadow),
                const SizedBox(width: 4),
                Text('${booking.startTime} – ${booking.endTime}', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminBookingDetail extends StatefulWidget {
  final Booking booking;

  const _AdminBookingDetail({required this.booking});

  @override
  State<_AdminBookingDetail> createState() => _AdminBookingDetailState();
}

class _AdminBookingDetailState extends State<_AdminBookingDetail> {
  bool _busy = false;

  Future<void> _cancel() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: const Text('This will mark the booking as cancelled.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await SupabaseService.instance.cancelBooking(widget.booking.id!);
      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(backgroundColor: AppColors.courtGreen, content: Text('Booking cancelled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.error, content: Text('Failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final dateStr = DateFormat('EEE, d MMM yyyy').format(b.bookingDate);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 16, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36, height: 4,
              decoration: BoxDecoration(color: AppColors.courtLine, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  b.isEvent ? (b.eventName ?? 'Event') : (b.courtName ?? 'Court #${b.courtId}'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              StatusBadge.forBookingStatus(b.status),
            ],
          ),
          const SizedBox(height: 12),
          _row('User', b.userName ?? 'User #${b.userId}'),
          _row('Booking ID', '#${b.id}'),
          _row('Date', dateStr),
          _row('Time', '${b.startTime} – ${b.endTime}'),
          _row('Duration', '${b.durationHours.toStringAsFixed(b.durationHours.truncateToDouble() == b.durationHours ? 0 : 1)} hr'),
          _row('Total', 'RM ${b.totalAmount.toStringAsFixed(2)}'),
          const SizedBox(height: 20),
          if (b.status == 'confirmed')
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _busy ? null : _cancel,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.cancel_outlined),
                label: Text(_busy ? 'Cancelling...' : 'Cancel Booking'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 100, child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
          Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyLarge)),
        ],
      ),
    );
  }
}
