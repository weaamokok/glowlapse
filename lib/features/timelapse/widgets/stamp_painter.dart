import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../../../core/format/dates.dart';
import '../../../core/theme/app_theme.dart';

/// The "Week 6" box in a frame's bottom corner. The player and the saved
/// video both draw it here, sized to the frame, so they look the same.
abstract final class StampPainter {
  /// Frame width the sizes below are written for; the player's frame on a
  /// phone is about this wide.
  static const _designWidth = 400.0;

  static void paint(
    Canvas canvas,
    Size frame, {
    required String label,
    required DateTime date,
    TextDirection direction = TextDirection.ltr,
  }) {
    final unit = frame.width / _designWidth;
    final title = _text(
      label,
      TextStyle(
        fontSize: 22 * unit,
        fontWeight: FontWeight.bold,
        height: 1.1,
        color: const Color(0xFFFFFFFF),
      ),
      direction,
    );
    final subtitle = _text(
      formatDay(date),
      TextStyle(fontSize: 13 * unit, color: const Color(0xE6FFFFFF)),
      direction,
    );

    final padding = EdgeInsets.fromLTRB(12, 8, 14, 8) * unit;
    final size = Size(
      math.max(title.width, subtitle.width) + padding.horizontal,
      title.height + subtitle.height + padding.vertical,
    );
    final margin = 12 * unit;
    final left = direction == TextDirection.ltr
        ? margin
        : frame.width - margin - size.width;
    final box = Offset(left, frame.height - margin - size.height) & size;

    canvas.drawRRect(
      RRect.fromRectAndRadius(box, Radius.circular(12 * unit)),
      Paint()..color = const Color(0x99000000),
    );
    final textLeft = direction == TextDirection.ltr
        ? box.left + padding.left
        : box.right - padding.left;
    title.paint(canvas, Offset(_start(textLeft, title.width, direction), box.top + padding.top));
    subtitle.paint(
      canvas,
      Offset(
        _start(textLeft, subtitle.width, direction),
        box.top + padding.top + title.height,
      ),
    );
    title.dispose();
    subtitle.dispose();
  }

  static double _start(double edge, double width, TextDirection direction) =>
      direction == TextDirection.ltr ? edge : edge - width;

  static TextPainter _text(String text, TextStyle style, TextDirection direction) =>
      TextPainter(
        text: TextSpan(
          text: text,
          style: style.copyWith(fontFamily: AppTheme.fontFamily),
        ),
        textDirection: direction,
        maxLines: 1,
      )..layout();
}
