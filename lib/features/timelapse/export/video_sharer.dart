import 'dart:io';
import 'dart:ui';

import 'package:share_plus/share_plus.dart';

/// Hands a video to the system share sheet: Photos, messages, social apps.
class VideoSharer {
  const VideoSharer();

  /// [origin] is where the sheet points from on an iPad, in global
  /// coordinates; phones ignore it.
  Future<void> share(File video, {Rect? origin}) => SharePlus.instance.share(
        ShareParams(
          files: [XFile(video.path, mimeType: 'video/mp4')],
          sharePositionOrigin: origin,
        ),
      );
}
