import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';

/// Makes the copy of a photo the app keeps, using the phone's own decoder.
///
/// Every photo goes through here, from the camera or the library, so the
/// store holds one kind of file: an upright JPEG with no metadata (a
/// library photo can carry where it was taken).
class PhotoShrinker {
  const PhotoShrinker({this.shortestSide = 1800, this.quality = 90});

  /// 1800 keeps a 3:4 photo at 1800×2400: enough to compare skin or a
  /// leaf up close, about a fifth of a full-sensor shot on disk. Smaller
  /// photos are never enlarged.
  final int shortestSide;
  final int quality;

  /// Writes the shrunk copy of [source] to [target], which should end in
  /// `.jpg`. Returns false when the phone can't read [source] this way.
  Future<bool> shrink(File source, File target) async {
    try {
      final result = await FlutterImageCompress.compressAndGetFile(
        source.path,
        target.path,
        minWidth: shortestSide,
        minHeight: shortestSide,
        quality: quality,
        autoCorrectionAngle: true,
        keepExif: false,
      );
      return result != null;
    } catch (_) {
      return false;
    }
  }
}
