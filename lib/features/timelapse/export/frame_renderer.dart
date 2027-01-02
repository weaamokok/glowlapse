import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import '../widgets/mark_painter.dart';
import '../widgets/stamp_painter.dart';

/// Draws video frames the way the player shows them: the photo filling a
/// 3:4 frame, the stamp in its corner.
class FrameRenderer {
  const FrameRenderer({this.size = const Size(1080, 1440)});

  final Size size;

  int get width => size.width.round();
  int get height => size.height.round();

  /// Loads a photo through the same image pipeline as the screen, so it
  /// turns the same way, at a size that still covers the frame.
  Future<ui.Image> decode(File file) {
    final longest = (math.max(size.width, size.height) * 4 / 3).round();
    final provider = ResizeImage(
      FileImage(file),
      width: longest,
      height: longest,
      policy: ResizeImagePolicy.fit,
    );
    final loaded = Completer<ui.Image>();
    final stream = provider.resolve(ImageConfiguration.empty);
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        loaded.complete(info.image.clone());
        info.dispose();
        stream.removeListener(listener);
        provider.evict();
      },
      onError: (error, stackTrace) {
        loaded.completeError(error, stackTrace);
        stream.removeListener(listener);
      },
    );
    stream.addListener(listener);
    return loaded.future;
  }

  /// One frame as RGBA bytes: [photo], over [fadingOut] at [opacity] when
  /// the two are crossing.
  Future<Uint8List> render(
    ui.Image photo, {
    ui.Image? fadingOut,
    double opacity = 1,
    required String stamp,
    required DateTime date,
    bool marked = false,
  }) async {
    final recorder = ui.PictureRecorder();
    final frame = Offset.zero & size;
    final canvas = Canvas(recorder, frame)
      ..drawRect(frame, Paint()..color = const Color(0xff161214));
    if (fadingOut != null) _cover(canvas, fadingOut, 1);
    _cover(canvas, photo, fadingOut == null ? 1 : opacity);
    StampPainter.paint(canvas, size, label: stamp, date: date);
    if (marked) MarkPainter.paint(canvas, size);

    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  void _cover(Canvas canvas, ui.Image image, double opacity) => paintImage(
        canvas: canvas,
        rect: Offset.zero & size,
        image: image,
        fit: BoxFit.cover,
        opacity: opacity,
        filterQuality: FilterQuality.medium,
      );
}
