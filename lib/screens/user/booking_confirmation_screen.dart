import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../database/session_manager.dart';
import '../../models/booking_model.dart';
import '../../theme/app_colors.dart';
import '../../widgets/booking_qr_code.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/secondary_button.dart';
import '../home_screen.dart';
import 'user_dashboard_screen.dart';

class BookingConfirmationScreen extends StatelessWidget {
  final List<Booking> bookings;
  final bool isEvent;

  const BookingConfirmationScreen({
    super.key,
    required this.bookings,
    required this.isEvent,
  });

  void _goToDashboard(BuildContext context, {required int tab}) {
    final user = SessionManager().currentUser;
    final Widget destination = user != null
        ? UserDashboardScreen(user: user, initialTab: tab)
        : const HomeScreen();
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (_) => false,
    );
  }

  Booking get _first => bookings.first;

  double get _totalAmount =>
      bookings.fold<double>(0, (sum, b) => sum + b.totalAmount);

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('EEE, d MMM yyyy').format(_first.bookingDate);
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              _successHeader(context),
              const SizedBox(height: 20),
              _summaryCard(context, dateStr),
              const SizedBox(height: 20),
              BookingQrCode(qrData: _buildQrData()),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'View My Bookings',
                icon: Icons.event_note_outlined,
                onPressed: () => _goToDashboard(context, tab: 1),
              ),
              const SizedBox(height: 12),
              SecondaryButton(
                label: 'Back to Home',
                onPressed: () => _goToDashboard(context, tab: 0),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _successHeader(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            color: AppColors.lineLime,
            borderRadius: BorderRadius.circular(24),
            border: const Border(bottom: BorderSide(color: AppColors.courtGreen, width: 3)),
          ),
          alignment: Alignment.center,
          child: const Icon(Icons.check_rounded, size: 44, color: AppColors.courtGreen),
        ),
        const SizedBox(height: 16),
        Text(
          'Booking Confirmed!',
          style: Theme.of(context).textTheme.displaySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 6),
        Text(
          isEvent
              ? 'Your event has been booked across ${bookings.length} courts.'
              : 'Your court has been reserved.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.courtShadow),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _summaryCard(BuildContext context, String dateStr) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.courtLine),
        boxShadow: [
          BoxShadow(
            offset: const Offset(0, 4),
            blurRadius: 12,
            color: Colors.black.withValues(alpha: 0.06),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isEvent && _first.eventName != null)
            _row(context, 'Event', _first.eventName!),
          _row(
            context,
            'Booking ID${bookings.length > 1 ? 's' : ''}',
            bookings.map((b) => '#${b.id}').join(', '),
          ),
          if (isEvent)
            _row(
              context,
              'Courts',
              bookings
                  .map((b) => b.courtName ?? 'Court #${b.courtId}')
                  .join(', '),
            )
          else
            _row(context, 'Court', _first.courtName ?? 'Court #${_first.courtId}'),
          _row(context, 'Date', dateStr),
          _row(context, 'Time', '${_first.startTime} – ${_first.endTime}'),
          _row(context, 'Duration', _formatHours(_first.durationHours)),
          const Divider(height: 24),
          Row(
            children: [
              Text('Total', style: Theme.of(context).textTheme.titleMedium),
              const Spacer(),
              Text(
                'RM ${_totalAmount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(color: AppColors.courtGreen),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _buildQrData() {
    if (isEvent) {
      return jsonEncode({
        'event_group_id': _first.eventGroupId,
        'event_name': _first.eventName,
        'user_id': _first.userId,
        'courts': bookings.map((b) => b.courtName ?? 'Court #${b.courtId}').toList(),
        'date': _first.bookingDate.toIso8601String().substring(0, 10),
        'start_time': _first.startTime,
        'end_time': _first.endTime,
        'total': _totalAmount,
      });
    }
    return jsonEncode({
      'booking_id': _first.id,
      'user_id': _first.userId,
      'court': _first.courtName ?? 'Court #${_first.courtId}',
      'date': _first.bookingDate.toIso8601String().substring(0, 10),
      'start_time': _first.startTime,
      'end_time': _first.endTime,
      'total': _first.totalAmount,
    });
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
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
