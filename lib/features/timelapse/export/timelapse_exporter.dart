import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/animation.dart';
import 'package:frame_video/frame_video.dart';
import 'package:path/path.dart' as p;

import '../../../domain/domain.dart';
import '../playback_options.dart';
import '../progress_stamp.dart';
import 'frame_renderer.dart';
import 'video_script.dart';

/// The person stopped the export.
class ExportCancelled implements Exception {
  const ExportCancelled();
}

/// Turns a timeline into an MP4 that plays like the player.
///
/// Only the latest export is kept: each one clears the folder first, since
/// the file only needs to live until it has been shared.
class TimelapseExporter {
  TimelapseExporter({
    required this.writer,
    required this.directory,
    required this.fileFor,
    this.renderer = const FrameRenderer(),
  });

  final FrameVideoWriter writer;
  final Directory directory;
  final File Function(ProgressPhoto photo) fileFor;
  final FrameRenderer renderer;

  Future<File> export(
    List<ProgressPhoto> timeline, {
    required String name,
    required PlaybackSpeed speed,
    required FrameTransition transition,
    bool marked = false,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final shots = VideoScript.plan(
      timeline.length,
      speed: speed,
      transition: transition,
    );
    final total = VideoScript.frameCount(shots);
    final stamp = ProgressStamp.forTimeline(
      timeline.first.takenAt,
      timeline.last.takenAt,
    );

    if (directory.existsSync()) await directory.delete(recursive: true);
    await directory.create(recursive: true);
    final file = File(p.join(directory.path, '${_fileName(name)}.mp4'));

    // Only the photos on screen are kept decoded: two during a fade.
    final decoded = <int, ui.Image>{};
    Future<ui.Image> photo(int index) async =>
        decoded[index] ??= await renderer.decode(fileFor(timeline[index]));
    void forgetBefore(int index) => decoded.removeWhere((i, image) {
          if (i >= index) return false;
          image.dispose();
          return true;
        });

    Future<void> frame(int index, {int? from, double opacity = 1, int repeat = 1}) async {
      if (isCancelled?.call() ?? false) throw const ExportCancelled();
      final rgba = await renderer.render(
        await photo(index),
        fadingOut: from == null ? null : await photo(from),
        opacity: opacity,
        stamp: stamp.label(timeline[index].takenAt),
        date: timeline[index].takenAt,
        marked: marked,
      );
      await writer.addFrame(rgba, repeat: repeat);
    }

    await writer.start(
      path: file.path,
      width: renderer.width,
      height: renderer.height,
      fps: VideoScript.fps,
    );
    try {
      var written = 0;
      for (final shot in shots) {
        switch (shot) {
          case Still(:final photo, :final frames):
            forgetBefore(photo);
            await frame(photo, repeat: frames);
          case Blend(:final from, :final to, :final frames):
            for (var k = 0; k < frames; k++) {
              final t = Curves.easeInOut.transform((k + 1) / (frames + 1));
              await frame(to, from: from, opacity: t);
            }
        }
        written += shot.frames;
        onProgress?.call(written / total);
      }
      await writer.finish();
      return file;
    } catch (_) {
      await writer.cancel();
      rethrow;
    } finally {
      forgetBefore(timeline.length);
    }
  }

  /// The album's name, safe as a file name everywhere it may be shared to.
  static String _fileName(String name) {
    final safe = name.replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ').trim();
    return '${safe.isEmpty ? 'Progress' : safe} timelapse';
  }
}
