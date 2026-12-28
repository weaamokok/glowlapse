import 'dart:io';

import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/widgets.dart';
import 'package:image_picker/image_picker.dart';

/// Where a new photo comes from. Add a source by adding a value here and
/// handling it in [PhotoSource.pick].
enum CaptureSource {
  camera('Take a photo', EneftyIcons.camera_outline),
  library('Choose from library', EneftyIcons.gallery_outline);

  const CaptureSource(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// Gets an image file from the device. The file may be temporary; the
/// repository shrinks a copy of it into app storage.
class PhotoSource {
  PhotoSource(this._picker);

  final ImagePicker _picker;

  Future<File?> pick(CaptureSource source) async {
    final image = await _picker.pickImage(
      source: switch (source) {
        CaptureSource.camera => ImageSource.camera,
        CaptureSource.library => ImageSource.gallery,
      },
      requestFullMetadata: false,
    );
    return image == null ? null : File(image.path);
  }
}
