import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A thin diagonal lime accent line at the top-right of its parent
/// — mimics a court boundary line. Stack this on top of hero / empty states.
class CourtLineAccent extends StatelessWidget {
  final double length;
  final double thickness;
  final Color color;
  final double angleDeg;
  final Offset offset;

  const CourtLineAccent({
    super.key,
    this.length = 140,
    this.thickness = 3,
    this.color = AppColors.lineLime,
    this.angleDeg = -30,
    this.offset = const Offset(20, -20),
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: offset.dy,
      right: offset.dx,
      child: IgnorePointer(
        child: Transform.rotate(
          angle: angleDeg * math.pi / 180,
          child: Container(
            width: length,
            height: thickness,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(thickness),
            ),
          ),
        ),
      ),
    );
  }
}
