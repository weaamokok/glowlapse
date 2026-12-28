import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:photo_zone_app/core/storage/photo_file_store.dart';
import 'package:photo_zone_app/core/storage/photo_shrinker.dart';

/// The shrinker runs on the phone's own decoder, so it is checked here
/// rather than in unit tests.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory temp;
  late PhotoFileStore store;

  setUp(() async {
    temp = await Directory.systemTemp.createTemp('photo_store');
    store = PhotoFileStore(
      root: Directory('${temp.path}/photos'),
      shrinker: const PhotoShrinker(),
    );
  });
  tearDown(() => temp.delete(recursive: true));

  Future<File> jpeg(int width, int height) async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(
      ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
      ui.Paint()..color = const ui.Color(0xFFE8A0B4),
    );
    final image = await recorder.endRecording().toImage(width, height);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = await FlutterImageCompress.compressWithList(
      png!.buffer.asUint8List(),
      minWidth: width,
      minHeight: height,
      quality: 95,
    );
    return File('${temp.path}/source.jpg')..writeAsBytesSync(bytes);
  }

  Future<ui.Size> sizeOf(File file) async {
    final codec = await ui.instantiateImageCodec(await file.readAsBytes());
    final frame = await codec.getNextFrame();
    return ui.Size(
      frame.image.width.toDouble(),
      frame.image.height.toDouble(),
    );
  }

  testWidgets('shrinks a full-sensor photo to 1800 on its short side',
      (tester) async {
    final source = await jpeg(3024, 4032);
    final name = await store.import(source);

    expect(name, endsWith('.jpg'));
    expect(await sizeOf(store.fileFor(name)), const ui.Size(1800, 2400));
    expect(
      await store.fileFor(name).length(),
      lessThan(await source.length()),
    );
  });

  testWidgets('never enlarges a small photo', (tester) async {
    final name = await store.import(await jpeg(600, 800));
    expect(await sizeOf(store.fileFor(name)), const ui.Size(600, 800));
  });

  testWidgets('keeps a file the phone cannot read rather than refusing it',
      (tester) async {
    final source = File('${temp.path}/odd.dat')..writeAsStringSync('not a photo');
    final name = await store.import(source);

    expect(name, endsWith('.dat'));
    expect(await store.fileFor(name).readAsString(), 'not a photo');
    expect(store.root.listSync(), hasLength(1));
  });
}
