import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/app_colors.dart';

enum BadgeStatus { confirmed, cancelled, active, expired, upcoming, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final BadgeStatus status;

  const StatusBadge({super.key, required this.label, required this.status});

  factory StatusBadge.forBookingStatus(String status) {
    final s = status.toLowerCase();
    return StatusBadge(
      label: s.toUpperCase(),
      status: s == 'cancelled' ? BadgeStatus.cancelled : BadgeStatus.confirmed,
    );
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (status) {
      BadgeStatus.confirmed => (AppColors.courtGreenLight, Colors.white),
      BadgeStatus.cancelled => (AppColors.courtShadow, Colors.white),
      BadgeStatus.active => (AppColors.shuttleAmber, AppColors.courtInk),
      BadgeStatus.expired => (AppColors.courtLine, AppColors.courtShadow),
      BadgeStatus.upcoming => (AppColors.lineLime, AppColors.courtGreen),
      BadgeStatus.neutral => (AppColors.courtChalk, AppColors.courtShadow),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label.toUpperCase(),
        style: GoogleFonts.outfit(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: fg,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
