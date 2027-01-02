import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/widgets.dart';

/// What Pro adds, in the order the paywall lists it. Move something into
/// Pro by adding a value here and checking it in [ProGate].
enum ProFeature {
  albums(
    EneftyIcons.folder_2_outline,
    'Unlimited albums',
    'Track your skin, the gym and the garden at once.',
  ),
  cleanVideo(
    EneftyIcons.video_play_outline,
    'Videos without the mark',
    'Share your timelapse without the Glowlapse mark.',
  );

  const ProFeature(this.icon, this.title, this.detail);

  final IconData icon;
  final String title;
  final String detail;
}

/// The one thing for sale, and what free keeps.
class ProOffer {
  const ProOffer({
    this.productId = 'com.glowlapse.pro',
    this.freeAlbums = 2,
  });

  /// The same id in App Store Connect and the Play Console.
  final String productId;
  final int freeAlbums;
}
