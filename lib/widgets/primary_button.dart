import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum PrimaryButtonVariant { primary, amber, destructive }

class PrimaryButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final IconData? icon;
  final PrimaryButtonVariant variant;
  final bool fullWidth;

  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.icon,
    this.variant = PrimaryButtonVariant.primary,
    this.fullWidth = true,
  });

  @override
  State<PrimaryButton> createState() => _PrimaryButtonState();
}

class _PrimaryButtonState extends State<PrimaryButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final disabled = widget.onPressed == null || widget.loading;
    final (bg, fg, bottomLine) = switch (widget.variant) {
      PrimaryButtonVariant.primary => (AppColors.courtGreen, AppColors.shuttleWhite, AppColors.lineLime),
      PrimaryButtonVariant.amber => (AppColors.shuttleAmber, AppColors.courtInk, AppColors.shuttleAmberDark),
      PrimaryButtonVariant.destructive => (AppColors.error, Colors.white, Colors.white24),
    };

    final effectiveBg = disabled ? bg.withValues(alpha: 0.4) : bg;
    final effectiveFg = disabled ? fg.withValues(alpha: 0.7) : fg;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: disabled ? null : widget.onPressed,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: Container(
          width: widget.fullWidth ? double.infinity : null,
          decoration: BoxDecoration(
            color: effectiveBg,
            borderRadius: BorderRadius.circular(12),
            border: Border(
              bottom: BorderSide(color: bottomLine, width: 2),
            ),
            boxShadow: widget.variant == PrimaryButtonVariant.amber
                ? [
                    BoxShadow(
                      offset: const Offset(0, 2),
                      blurRadius: 8,
                      color: Colors.black.withValues(alpha: 0.08),
                    ),
                  ]
                : null,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.loading)
                SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2.4, color: effectiveFg),
                )
              else if (widget.icon != null) ...[
                Icon(widget.icon, color: effectiveFg, size: 18),
                const SizedBox(width: 8),
              ],
              if (!widget.loading)
                Text(
                  widget.label,
                  style: TextStyle(
                    color: effectiveFg,
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    letterSpacing: -0.2,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
