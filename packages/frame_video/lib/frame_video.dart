import 'package:flutter/services.dart';

/// Writes RGBA frames into an H.264 MP4, one video at a time.
///
/// Every call waits for the native side, so a caller that awaits each
/// [addFrame] never holds more than one frame in memory.
class FrameVideoWriter {
  FrameVideoWriter({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('frame_video');

  final MethodChannel _channel;

  /// Starts a video at [path], replacing any file there. [width] and
  /// [height] must be even.
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    int bitRate = 8000000,
  }) {
    assert(width.isEven && height.isEven, 'H.264 needs even dimensions');
    return _channel.invokeMethod<void>('start', {
      'path': path,
      'width': width,
      'height': height,
      'fps': fps,
      'bitRate': bitRate,
    });
  }

  /// Adds [rgba] as the next [repeat] frames.
  Future<void> addFrame(Uint8List rgba, {int repeat = 1}) {
    assert(repeat > 0);
    return _channel.invokeMethod<void>('addFrame', {
      'rgba': rgba,
      'repeat': repeat,
    });
  }

  /// Finishes the file; it is complete once this returns.
  Future<void> finish() => _channel.invokeMethod<void>('finish');

  /// Stops and deletes the file being written. Safe to call at any time.
  Future<void> cancel() => _channel.invokeMethod<void>('cancel');
}
