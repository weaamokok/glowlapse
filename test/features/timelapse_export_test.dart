import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frame_video/frame_video.dart';
import 'package:glowlapse/domain/domain.dart';
import 'package:glowlapse/features/timelapse/export/export_controller.dart';
import 'package:glowlapse/features/timelapse/export/frame_renderer.dart';
import 'package:glowlapse/features/timelapse/export/timelapse_exporter.dart';
import 'package:glowlapse/features/timelapse/export/video_script.dart';
import 'package:glowlapse/features/timelapse/playback_options.dart';
import 'package:glowlapse/features/timelapse/timelapse_deps.dart';

import '../support/fake_pro_store.dart';

class RecordingWriter implements FrameVideoWriter {
  String? path;
  (int, int)? size;
  final frames = <(int bytes, int repeat)>[];
  var finished = false;
  var cancelled = false;

  int get frameCount => frames.fold(0, (n, f) => n + f.$2);

  @override
  Future<void> start({
    required String path,
    required int width,
    required int height,
    required int fps,
    int bitRate = 0,
  }) async {
    this.path = path;
    size = (width, height);
  }

  @override
  Future<void> addFrame(Uint8List rgba, {int repeat = 1}) async =>
      frames.add((rgba.length, repeat));

  @override
  Future<void> finish() async => finished = true;

  @override
  Future<void> cancel() async => cancelled = true;
}

void main() {
  group('video script', () {
    test('lasts as long as one pass of the player and ends on the latest', () {
      for (final speed in PlaybackSpeed.values) {
        for (final transition in FrameTransition.values) {
          final shots = VideoScript.plan(5, speed: speed, transition: transition);
          final frameMs = speed.frame.inMilliseconds * 4 + speed.hold.inMilliseconds;
          expect(
            VideoScript.frameCount(shots),
            closeTo(frameMs * VideoScript.fps / 1000, 3),
            reason: '$speed $transition',
          );
          expect(shots.last, isA<Still>().having((s) => s.photo, 'photo', 4));
        }
      }
    });

    test('a cut has no blends, a fade blends into every photo but the first', () {
      const speed = PlaybackSpeed.normal;
      final cut = VideoScript.plan(4, speed: speed, transition: FrameTransition.cut);
      expect(cut.whereType<Blend>(), isEmpty);
      expect(cut.map((s) => (s as Still).photo), [0, 1, 2, 3]);

      final fade = VideoScript.plan(4, speed: speed, transition: FrameTransition.fade);
      expect(fade.whereType<Blend>().map((b) => (b.from, b.to)), [(0, 1), (1, 2), (2, 3)]);
      expect(fade.first, isA<Still>().having((s) => s.photo, 'photo', 0));
    });

    test('every photo is seen on its own, however short its time', () {
      final shots = VideoScript.plan(
        3,
        speed: PlaybackSpeed.fast,
        transition: FrameTransition.fade,
        fps: 2,
      );
      expect(shots.whereType<Still>().every((s) => s.frames >= 1), isTrue);
      expect(shots.whereType<Still>().map((s) => s.photo), [0, 1, 2]);
    });
  });

  group('exporter', () {
    late Directory temp;
    late List<ProgressPhoto> timeline;
    const renderer = FrameRenderer(size: Size(30, 40));

    Future<File> png(String name, Color color) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(color, BlendMode.src);
      final image = await recorder.endRecording().toImage(6, 8);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return File('${temp.path}/$name.png')..writeAsBytesSync(bytes!.buffer.asUint8List());
    }

    setUp(() async {
      temp = await Directory.systemTemp.createTemp('export');
    });

    tearDown(() => temp.delete(recursive: true));

    Future<TimelapseExporter> exporter(RecordingWriter writer) async {
      final files = [
        await png('a', Colors.red),
        await png('b', Colors.green),
        await png('c', Colors.blue),
      ];
      timeline = [
        for (var i = 0; i < 3; i++)
          ProgressPhoto(
            id: i + 1,
            fileName: '$i.png',
            takenAt: DateTime(2026, 11, 1 + i * 7),
          ),
      ];
      return TimelapseExporter(
        writer: writer,
        directory: Directory('${temp.path}/exports'),
        fileFor: (photo) => files[photo.id - 1],
        renderer: renderer,
      );
    }

    testWidgets('writes every frame of the script, whole frames, then finishes',
        (tester) async {
      await tester.runAsync(() async {
        final writer = RecordingWriter();
        final file = await (await exporter(writer)).export(
          timeline,
          name: 'Skin/face',
          speed: PlaybackSpeed.normal,
          transition: FrameTransition.fade,
        );
        final shots = VideoScript.plan(
          3,
          speed: PlaybackSpeed.normal,
          transition: FrameTransition.fade,
        );
        expect(writer.size, (30, 40));
        expect(writer.frameCount, VideoScript.frameCount(shots));
        expect(writer.frames.every((f) => f.$1 == 30 * 40 * 4), isTrue);
        expect((writer.finished, writer.cancelled), (true, false));
        expect(file.path, endsWith('/Skin face timelapse.mp4'));
        expect(writer.path, file.path);
      });
    });

    testWidgets('stopping it cancels the file instead of finishing it',
        (tester) async {
      await tester.runAsync(() async {
        final writer = RecordingWriter();
        final export = (await exporter(writer)).export(
          timeline,
          name: 'Skin',
          speed: PlaybackSpeed.normal,
          transition: FrameTransition.fade,
          isCancelled: () => writer.frames.length >= 2,
        );
        await expectLater(export, throwsA(isA<ExportCancelled>()));
        expect((writer.finished, writer.cancelled), (false, true));
        expect(writer.frames, hasLength(2));
      });
    });

    testWidgets('a new export clears the last one', (tester) async {
      await tester.runAsync(() async {
        final old = File('${temp.path}/exports/Old timelapse.mp4')
          ..createSync(recursive: true);
        await (await exporter(RecordingWriter())).export(
          timeline,
          name: 'Skin',
          speed: PlaybackSpeed.fast,
          transition: FrameTransition.cut,
        );
        expect(old.existsSync(), isFalse);
      });
    });
  });

  testWidgets('free videos carry the mark in the corner away from the stamp',
      (tester) async {
    await tester.runAsync(() async {
      const renderer = FrameRenderer(size: Size(300, 400));
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawColor(Colors.teal, BlendMode.src);
      final photo = await recorder.endRecording().toImage(30, 40);

      Future<Uint8List> frame({required bool marked}) => renderer.render(
            photo,
            stamp: 'Week 2',
            date: DateTime(2026, 11, 8),
            marked: marked,
          );
      final plain = await frame(marked: false);
      final marked = await frame(marked: true);

      // RGBA rows of the frame's left and right halves, bottom quarter.
      bool differs(int fromX, int toX) {
        for (var y = 300; y < 400; y++) {
          for (var x = fromX; x < toX; x++) {
            final i = (y * 300 + x) * 4;
            if (plain[i] != marked[i] || plain[i + 1] != marked[i + 1]) return true;
          }
        }
        return false;
      }

      expect(differs(150, 300), isTrue, reason: 'the mark is bottom right');
      expect(differs(0, 150), isFalse, reason: 'the stamp side is untouched');
    });
  });

  test('a video that finishes after it was stopped is not handed over',
      () async {
    final exporter = _HeldExporter();
    final container = ProviderContainer(overrides: [
      ...fakePro(),
      TimelapseDeps.exporter.overrideWithValue(exporter),
    ]);
    addTearDown(container.dispose);
    final scope = PhotoScope.album(1);
    final phases = <ExportPhase>[];
    container.listen(TimelapseDeps.export(scope), (_, phase) => phases.add(phase),
        fireImmediately: true);
    final export = container.read(TimelapseDeps.export(scope).notifier);

    final making = export.start(
      [ProgressPhoto(id: 1, fileName: '1.jpg', takenAt: DateTime(2026, 11, 1))],
      name: 'Skin',
      speed: PlaybackSpeed.normal,
      transition: FrameTransition.cut,
    );
    await pumpEventQueue();
    export.cancel();
    exporter.done.complete(File('held.mp4'));
    await making;

    expect(phases.whereType<ExportReady>(), isEmpty);
    expect(phases.last, isA<ExportIdle>());
  });
}

/// Writes every frame at once, then holds the file back until [done].
class _HeldExporter extends TimelapseExporter {
  _HeldExporter()
      : super(
          writer: RecordingWriter(),
          directory: Directory.systemTemp,
          fileFor: (photo) => File(photo.fileName),
        );

  final done = Completer<File>();

  @override
  Future<File> export(
    List<ProgressPhoto> timeline, {
    required String name,
    required PlaybackSpeed speed,
    required FrameTransition transition,
    bool marked = false,
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) =>
      done.future;
}
