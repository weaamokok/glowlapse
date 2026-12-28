import 'package:flutter/services.dart';

/// The moments the app answers with a tap on the hand. Kept to a few, so
/// each one still means something; add a moment here, not a raw
/// `HapticFeedback` call at the site.
enum Haptic {
  /// The photo is being taken, like a camera's shutter.
  capture,

  /// A second of the self-timer going by.
  tick,

  /// A photo picked for one side of a comparison.
  pick,

  /// Something that took a while is ready, such as the timelapse video.
  done;

  Future<void> play() => switch (this) {
    capture => HapticFeedback.mediumImpact(),
    tick => HapticFeedback.selectionClick(),
    pick => HapticFeedback.selectionClick(),
    done => HapticFeedback.lightImpact(),
  };
}
