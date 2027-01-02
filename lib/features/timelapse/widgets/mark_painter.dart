import 'package:flutter/painting.dart';

import '../../../core/theme/app_theme.dart';

/// The small "Glowlapse" in the corner opposite the stamp, drawn only in
/// videos saved without Pro. Shared videos are how new people hear of the
/// app, so it is quiet but readable.
abstract final class MarkPainter {
  /// The same design width as the stamp, so both scale together.
  static const _designWidth = 400.0;

  static void paint(
    Canvas canvas,
    Size frame, {
    TextDirection direction = TextDirection.ltr,
  }) {
    final unit = frame.width / _designWidth;
    final text = TextPainter(
      text: TextSpan(
        text: 'Glowlapse',
        style: TextStyle(
          fontFamily: AppTheme.fontFamily,
          fontSize: 15 * unit,
          fontWeight: FontWeight.bold,
          letterSpacing: .2 * unit,
          color: const Color(0xD9FFFFFF),
          shadows: [Shadow(blurRadius: 6 * unit, color: const Color(0x99000000))],
        ),
      ),
      textDirection: direction,
    )..layout();

    final margin = 16 * unit;
    final left = direction == TextDirection.ltr
        ? frame.width - margin - text.width
        : margin;
    text.paint(canvas, Offset(left, frame.height - margin - text.height));
    text.dispose();
  }
}
