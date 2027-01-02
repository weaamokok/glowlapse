import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/domain.dart';
import '../../pro/pro_deps.dart';
import '../playback_options.dart';
import '../timelapse_deps.dart';
import 'timelapse_exporter.dart';

sealed class ExportPhase {
  const ExportPhase();
}

final class ExportIdle extends ExportPhase {
  const ExportIdle();
}

final class Exporting extends ExportPhase {
  const Exporting(this.progress);

  /// From 0 to 1.
  final double progress;
}

final class ExportReady extends ExportPhase {
  const ExportReady(this.video);

  final File video;
}

final class ExportFailed extends ExportPhase {
  const ExportFailed();
}

/// Makes the video of [scope]'s timeline, one at a time.
class ExportController extends Notifier<ExportPhase> {
  ExportController(this.scope);

  final PhotoScope scope;

  bool _cancelled = false;
  Future<void>? _running;

  @override
  ExportPhase build() {
    ref.onDispose(() => _cancelled = true);
    return const ExportIdle();
  }

  /// Makes the video; one already being made is stopped first, as when
  /// Pro is unlocked halfway and the video is made again without the mark.
  Future<void> start(
    List<ProgressPhoto> timeline, {
    required String name,
    required PlaybackSpeed speed,
    required FrameTransition transition,
  }) async {
    if (_running case final running?) {
      _cancelled = true;
      await running;
    }
    final job = _make(timeline, name: name, speed: speed, transition: transition);
    _running = job;
    await job;
    if (identical(_running, job)) _running = null;
  }

  Future<void> _make(
    List<ProgressPhoto> timeline, {
    required String name,
    required PlaybackSpeed speed,
    required FrameTransition transition,
  }) async {
    _cancelled = false;
    state = const Exporting(0);
    try {
      await ref.read(ProDeps.pro.notifier).ready;
      final video = await ref.read(TimelapseDeps.exporter).export(
            timeline,
            name: name,
            speed: speed,
            transition: transition,
            marked: ref.read(ProDeps.gate).marksVideos,
            isCancelled: () => _cancelled,
            onProgress: (progress) {
              if (!_cancelled) state = Exporting(progress);
            },
          );
      // Stopped after the last frame: the file is whole but no longer
      // wanted, and the sheet may have something over it by now.
      if (_cancelled) {
        if (ref.mounted) state = const ExportIdle();
        return;
      }
      if (ref.mounted) state = ExportReady(video);
    } on ExportCancelled {
      if (ref.mounted) state = const ExportIdle();
    } catch (error, stackTrace) {
      debugPrint('Timelapse export failed: $error\n$stackTrace');
      if (ref.mounted) state = const ExportFailed();
    }
  }

  /// Stops before the next frame; the half-written file is deleted.
  void cancel() => _cancelled = true;
}
