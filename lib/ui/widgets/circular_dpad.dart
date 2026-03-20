import 'package:flutter/material.dart';

import 'remote_button.dart';

/// A circular D-pad: ring of directional arrows with a central OK/Enter button.
class CircularDpad extends StatelessWidget {
  const CircularDpad({
    super.key,
    required this.onUp,
    required this.onDown,
    required this.onLeft,
    required this.onRight,
    required this.onEnter,
  });

  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final VoidCallback? onEnter;

  static const double _ringRadius = 72;
  static const double _arrowSize = 44;
  static const double _okSize = 52;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final ringColor = isDark ? const Color(0xFF2A2A32) : const Color(0xFFE0E0E6);
    final ringBorder = isDark ? const Color(0xFF404048) : const Color(0xFFB8B8C0);

    return SizedBox(
      width: _ringRadius * 2 + _arrowSize,
      height: _ringRadius * 2 + _arrowSize,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Circular ring background (D-pad plate)
          Container(
            width: _ringRadius * 2,
            height: _ringRadius * 2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  ringColor,
                  Color.lerp(ringColor, Colors.black, isDark ? 0.2 : 0.1)!,
                ],
              ),
              border: Border.all(color: ringBorder, width: 2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.5 : 0.2),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
          // Up
          Positioned(
            top: 0,
            child: _DpadArrowButton(
              icon: Icons.keyboard_arrow_up,
              onPressed: onUp,
              size: _arrowSize,
            ),
          ),
          // Down
          Positioned(
            bottom: 0,
            child: _DpadArrowButton(
              icon: Icons.keyboard_arrow_down,
              onPressed: onDown,
              size: _arrowSize,
            ),
          ),
          // Left
          Positioned(
            left: 0,
            child: _DpadArrowButton(
              icon: Icons.keyboard_arrow_left,
              onPressed: onLeft,
              size: _arrowSize,
            ),
          ),
          // Right
          Positioned(
            right: 0,
            child: _DpadArrowButton(
              icon: Icons.keyboard_arrow_right,
              onPressed: onRight,
              size: _arrowSize,
            ),
          ),
          // Center OK
          RemoteButton(
            icon: Icons.check,
            label: 'OK',
            size: _okSize,
            primary: true,
            onPressed: onEnter,
          ),
        ],
      ),
    );
  }
}

class _DpadArrowButton extends StatelessWidget {
  const _DpadArrowButton({
    required this.icon,
    required this.onPressed,
    required this.size,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF32323A) : const Color(0xFFD8D8DE);
    final border = isDark ? const Color(0xFF45454D) : const Color(0xFFB0B0B8);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(size / 2),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: bg,
            border: Border.all(color: border, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 3,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Icon(icon, size: size * 0.5, color: theme.colorScheme.onSurface.withValues(alpha: 0.85)),
        ),
      ),
    );
  }
}
