import 'package:flutter/material.dart';

import '../../database/supabase_service.dart';
import '../../models/booking_model.dart';
import '../../models/user_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/booking_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/shimmer_card.dart';
import 'booking_detail_screen.dart';

class MyBookingsScreen extends StatefulWidget {
  final User user;

  const MyBookingsScreen({super.key, required this.user});

  @override
  State<MyBookingsScreen> createState() => MyBookingsScreenState();
}

enum _Filter { all, confirmed, cancelled }

class MyBookingsScreenState extends State<MyBookingsScreen> {
  List<Booking> _bookings = [];
  bool _loading = true;
  _Filter _filter = _Filter.all;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    if (!mounted) return;
    setState(() => _loading = true);
    try {
      final list = await SupabaseService.instance.getBookingsForUser(widget.user.id!);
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

  /// Group event bookings by event_group_id and keep single bookings as-is.
  List<_BookingRow> get _rows {
    final filtered = _bookings.where((b) {
      return switch (_filter) {
        _Filter.all => true,
        _Filter.confirmed => b.status == 'confirmed',
        _Filter.cancelled => b.status == 'cancelled',
      };
    });
    final groups = <String, List<Booking>>{};
    final singles = <Booking>[];
    for (final b in filtered) {
      if (b.eventGroupId != null) {
        groups.putIfAbsent(b.eventGroupId!, () => []).add(b);
      } else {
        singles.add(b);
      }
    }
    final rows = <_BookingRow>[];
    for (final entry in groups.entries) {
      final first = entry.value.first;
      rows.add(_BookingRow(booking: first, eventBookings: entry.value));
    }
    for (final b in singles) {
      rows.add(_BookingRow(booking: b));
    }
    rows.sort((a, b) {
      final dateCompare = b.booking.bookingDate.compareTo(a.booking.bookingDate);
      if (dateCompare != 0) return dateCompare;
      return b.booking.startTime.compareTo(a.booking.startTime);
    });
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: AppColors.courtGreen,
      onRefresh: reload,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text('My Bookings', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 22)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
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
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            sliver: _body(),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (_loading) return const SliverToBoxAdapter(child: ShimmerList(count: 4));
    final rows = _rows;
    if (rows.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.only(top: 24),
          child: EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'No bookings yet',
            message: 'Your court and event bookings will appear here.',
          ),
        ),
      );
    }
    return SliverList.separated(
      itemCount: rows.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) {
        final row = rows[i];
        return BookingCard(
          booking: row.booking,
          eventCourtCount: row.eventBookings?.length,
          onTap: () async {
            final changed = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                builder: (_) => BookingDetailScreen(
                  user: widget.user,
                  booking: row.booking,
                  eventBookings: row.eventBookings,
                ),
              ),
            );
            if (changed == true) reload();
          },
        );
      },
    );
  }
}

class _BookingRow {
  final Booking booking;
  final List<Booking>? eventBookings;

  _BookingRow({required this.booking, this.eventBookings});
}
