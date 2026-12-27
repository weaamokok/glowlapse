import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../domain/domain.dart';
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

  @override
  ExportPhase build() {
    ref.onDispose(() => _cancelled = true);
    return const ExportIdle();
  }

  Future<void> start(
    List<ProgressPhoto> timeline, {
    required String name,
    required PlaybackSpeed speed,
    required FrameTransition transition,
  }) async {
    if (state is Exporting) return;
    _cancelled = false;
    state = const Exporting(0);
    try {
      final video = await ref.read(TimelapseDeps.exporter).export(
            timeline,
            name: name,
            speed: speed,
            transition: transition,
            isCancelled: () => _cancelled,
            onProgress: (progress) {
              if (!_cancelled) state = Exporting(progress);
            },
          );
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
