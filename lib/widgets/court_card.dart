import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/court_model.dart';
import '../theme/app_colors.dart';

class CourtCard extends StatefulWidget {
  final Court court;
  final VoidCallback? onTap;
  final String ctaLabel;
  final bool selected;
  final bool unavailable;

  const CourtCard({
    super.key,
    required this.court,
    this.onTap,
    this.ctaLabel = 'Book Now',
    this.selected = false,
    this.unavailable = false,
  });

  @override
  State<CourtCard> createState() => _CourtCardState();
}

class _CourtCardState extends State<CourtCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final card = AnimatedScale(
      scale: _pressed ? 0.98 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: widget.selected ? AppColors.lineLimeBright : AppColors.courtLine,
            width: widget.selected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              offset: Offset(0, _pressed ? 2 : 4),
              blurRadius: _pressed ? 6 : 12,
              color: Colors.black.withValues(alpha: 0.06),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.courtGreen,
                borderRadius: BorderRadius.circular(12),
                border: const Border(
                  bottom: BorderSide(color: AppColors.lineLime, width: 2),
                ),
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.sports_tennis, color: AppColors.shuttleWhite, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.court.courtName,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                color: AppColors.courtInk,
                                fontWeight: FontWeight.w700,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.selected)
                        const Icon(Icons.check_circle, color: AppColors.courtGreenLight, size: 22),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.court.courtType,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _MetaChip(icon: Icons.payments_outlined, label: 'RM ${widget.court.pricePerHour.toStringAsFixed(2)}/hr'),
                      const SizedBox(width: 6),
                      _MetaChip(icon: Icons.group_outlined, label: '${widget.court.capacity} players'),
                    ],
                  ),
                  if (widget.court.facilities.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      widget.court.facilities,
                      style: Theme.of(context).textTheme.bodySmall,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (widget.onTap != null && !widget.unavailable) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.courtGreen,
                        borderRadius: BorderRadius.circular(8),
                        border: const Border(bottom: BorderSide(color: AppColors.lineLime, width: 2)),
                      ),
                      child: Text(
                        widget.ctaLabel,
                        style: GoogleFonts.outfit(
                          color: AppColors.shuttleWhite,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final overlay = widget.unavailable
        ? Stack(
            children: [
              Opacity(opacity: 0.5, child: card),
              Positioned.fill(
                child: Container(
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.courtShadow,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'UNAVAILABLE',
                      style: GoogleFonts.outfit(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          )
        : card;

    return GestureDetector(
      onTapDown: widget.unavailable || widget.onTap == null ? null : (_) => setState(() => _pressed = true),
      onTapUp: widget.unavailable || widget.onTap == null ? null : (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.unavailable ? null : widget.onTap,
      child: overlay,
    );
  }
}

class _MetaChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MetaChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.courtChalk,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.courtGreen),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.courtInk,
            ),
          ),
        ],
      ),
    );
  }
}
