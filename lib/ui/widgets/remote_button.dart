import 'package:flutter/material.dart';

/// Style for remote buttons: circular (default) or rounded pill/capsule.
enum RemoteButtonShape { circle, pill }

/// A physical-looking remote control button with icon and optional label.
class RemoteButton extends StatelessWidget {
  const RemoteButton({
    super.key,
    required this.icon,
    this.label,
    this.onPressed,
    this.size = 56,
    this.primary = false,
    this.shape = RemoteButtonShape.circle,
    this.accent = false,
  });

  final IconData icon;
  final String? label;
  final VoidCallback? onPressed;
  final double size;
  final bool primary;
  final RemoteButtonShape shape;
  /// Red/accent style (e.g. for power).
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final baseBg = isDark
        ? const Color(0xFF2D2D35)
        : const Color(0xFFE8E8EC);
    final borderColor = isDark
        ? const Color(0xFF3D3D45)
        : const Color(0xFFC0C0C8);
    final shadowColor = isDark ? Colors.black : Colors.black26;
    Color iconColor = theme.colorScheme.onSurface.withValues(alpha: 0.9);
    if (primary) iconColor = theme.colorScheme.primary;
    if (accent) iconColor = const Color(0xFFE53935);

    final borderRadius = shape == RemoteButtonShape.pill
        ? BorderRadius.circular(size / 2)
        : null;
    final boxShape = shape == RemoteButtonShape.circle
        ? BoxShape.circle
        : BoxShape.rectangle;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: shape == RemoteButtonShape.circle
            ? BorderRadius.circular(size / 2)
            : BorderRadius.circular(12),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: boxShape,
            // Only apply borderRadius when using a rectangular shape.
            borderRadius:
                boxShape == BoxShape.rectangle ? (borderRadius ?? BorderRadius.circular(size / 2)) : null,
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                baseBg,
                Color.lerp(baseBg, Colors.black, isDark ? 0.15 : 0.08)!,
              ],
            ),
            border: Border.all(color: borderColor, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: shadowColor.withValues(alpha: 0.25),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: isDark ? 0.03 : 0.4),
                blurRadius: 0,
                offset: const Offset(0, -1),
              ),
            ],
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(icon, size: size * (shape == RemoteButtonShape.pill ? 0.5 : 0.45), color: iconColor),
              if (label != null)
                Positioned(
                  bottom: 6,
                  child: Text(
                    label!,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: iconColor.withValues(alpha: 0.85),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
