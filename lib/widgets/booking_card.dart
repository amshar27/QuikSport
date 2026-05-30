import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/booking_model.dart';
import '../theme/app_colors.dart';
import 'status_badge.dart';

class BookingCard extends StatefulWidget {
  final Booking booking;
  final VoidCallback? onTap;
  final int? eventCourtCount;
  final String? userName;

  const BookingCard({
    super.key,
    required this.booking,
    this.onTap,
    this.eventCourtCount,
    this.userName,
  });

  @override
  State<BookingCard> createState() => _BookingCardState();
}

class _BookingCardState extends State<BookingCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final isEvent = widget.eventCourtCount != null && widget.eventCourtCount! > 1;
    final dateStr = DateFormat('EEE, d MMM yyyy').format(b.bookingDate);
    final timeStr = '${b.startTime} – ${b.endTime}';

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.courtLine),
            boxShadow: [
              BoxShadow(
                offset: Offset(0, _pressed ? 2 : 4),
                blurRadius: _pressed ? 6 : 12,
                color: Colors.black.withValues(alpha: 0.06),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: isEvent ? AppColors.shuttleAmber : AppColors.courtGreen,
                      borderRadius: BorderRadius.circular(10),
                      border: Border(
                        bottom: BorderSide(
                          color: isEvent ? AppColors.shuttleAmberDark : AppColors.lineLime,
                          width: 2,
                        ),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isEvent ? Icons.celebration_outlined : Icons.sports_tennis,
                      color: isEvent ? AppColors.courtInk : AppColors.shuttleWhite,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEvent
                              ? 'Event: ${b.eventName ?? 'Untitled'}'
                              : (b.courtName ?? 'Court #${b.courtId}'),
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isEvent
                              ? '${widget.eventCourtCount} courts'
                              : (b.courtType ?? ''),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  StatusBadge.forBookingStatus(b.status),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.event_outlined, size: 15, color: AppColors.courtShadow),
                  const SizedBox(width: 4),
                  Text(dateStr, style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(width: 12),
                  const Icon(Icons.schedule_outlined, size: 15, color: AppColors.courtShadow),
                  const SizedBox(width: 4),
                  Text(timeStr, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  if (widget.userName != null) ...[
                    const Icon(Icons.person_outline, size: 15, color: AppColors.courtShadow),
                    const SizedBox(width: 4),
                    Text(widget.userName!, style: Theme.of(context).textTheme.bodySmall),
                    const Spacer(),
                  ] else
                    const Spacer(),
                  Text(
                    'RM ${b.totalAmount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.courtGreen,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
