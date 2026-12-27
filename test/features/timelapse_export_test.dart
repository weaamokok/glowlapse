import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frame_video/frame_video.dart';
import 'package:photo_zone_app/domain/domain.dart';
import 'package:photo_zone_app/features/timelapse/export/frame_renderer.dart';
import 'package:photo_zone_app/features/timelapse/export/timelapse_exporter.dart';
import 'package:photo_zone_app/features/timelapse/export/video_script.dart';
import 'package:photo_zone_app/features/timelapse/playback_options.dart';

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
}
