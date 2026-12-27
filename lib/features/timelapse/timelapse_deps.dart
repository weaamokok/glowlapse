import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:frame_video/frame_video.dart';

import '../../core/core_deps.dart';
import '../../data/data_deps.dart';
import '../../domain/domain.dart';
import 'export/export_controller.dart';
import 'export/timelapse_exporter.dart';
import 'export/video_sharer.dart';
import 'timelapse_controller.dart';

abstract final class TimelapseDeps {
  static final player = NotifierProvider.autoDispose
      .family<TimelapseController, TimelapseState, PhotoScope>(
    TimelapseController.new,
    name: 'timelapsePlayer',
  );

  static final videoWriter = Provider<FrameVideoWriter>(
    (ref) => FrameVideoWriter(),
    name: 'videoWriter',
  );

  static final exporter = Provider<TimelapseExporter>(
    (ref) => TimelapseExporter(
      writer: ref.watch(videoWriter),
      directory: ref.watch(CoreDeps.exportsDirectory),
      fileFor: ref.watch(DataDeps.photoRepository).fileFor,
    ),
    name: 'timelapseExporter',
  );

  static final sharer = Provider<VideoSharer>(
    (ref) => const VideoSharer(),
    name: 'videoSharer',
  );

  static final export = NotifierProvider.autoDispose
      .family<ExportController, ExportPhase, PhotoScope>(
    ExportController.new,
    name: 'timelapseExport',
  );
}
