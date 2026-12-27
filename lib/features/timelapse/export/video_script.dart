import 'dart:math' as math;

import '../playback_options.dart';

/// A stretch of the video: one photo held, or one fading into the next.
sealed class VideoShot {
  const VideoShot(this.frames);

  final int frames;
}

final class Still extends VideoShot {
  const Still(this.photo, super.frames);

  /// Position in the timeline, oldest first.
  final int photo;
}

final class Blend extends VideoShot {
  const Blend(this.from, this.to, super.frames);

  final int from;
  final int to;
}

/// The frames of a saved timelapse, timed like the player: each photo gets
/// one frame's time and the latest the hold, and a fade takes the start of
/// the incoming photo's time. It plays once and ends on the latest.
abstract final class VideoScript {
  static const fps = 30;

  static List<VideoShot> plan(
    int count, {
    required PlaybackSpeed speed,
    required FrameTransition transition,
    int fps = fps,
  }) {
    int framesOf(Duration duration) =>
        (duration.inMicroseconds * fps / Duration.microsecondsPerSecond).round();
    final fade = framesOf(transition.duration(speed));
    return [
      for (var i = 0; i < count; i++)
        ..._slot(
          i,
          framesOf(i == count - 1 ? speed.hold : speed.frame),
          fade: i == 0 ? 0 : fade,
        ),
    ];
  }

  static List<VideoShot> _slot(int photo, int frames, {required int fade}) {
    // A fade never takes the whole slot, so every photo is seen on its own.
    final blend = math.min(fade, frames - 1);
    return [
      if (blend > 0) Blend(photo - 1, photo, blend),
      Still(photo, frames - blend),
    ];
  }

  static int frameCount(List<VideoShot> shots) =>
      shots.fold(0, (total, shot) => total + shot.frames);
}
