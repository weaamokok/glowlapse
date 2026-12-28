import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'features.dart';
import 'storage/photo_file_store.dart';
import 'storage/photo_shrinker.dart';

/// App-wide infrastructure. Tests override any of these.
abstract final class CoreDeps {
  /// Where photo files live. `main` resolves it before the app starts and
  /// overrides this provider.
  static final photosDirectory = Provider<Directory>(
    (ref) => throw UnimplementedError(
      'CoreDeps.photosDirectory must be overridden at startup',
    ),
    name: 'photosDirectory',
  );

  /// Where files made to be shared, such as a timelapse video, are written
  /// until they are shared. `main` points it at the OS cache, which may be
  /// cleared at any time; that's fine once the file has been shared.
  static final exportsDirectory = Provider<Directory>(
    (ref) => Directory('${Directory.systemTemp.path}/exports'),
    name: 'exportsDirectory',
  );

  static final database = Provider<AppDatabase>((ref) {
    final db = AppDatabase.onDevice();
    ref.onDispose(db.close);
    return db;
  }, name: 'database');

  /// Shrinks every photo as it is stored. Unit tests, which have no phone
  /// decoder, override it with null to keep photos as they are.
  static final photoShrinker = Provider<PhotoShrinker?>(
    (ref) => const PhotoShrinker(),
    name: 'photoShrinker',
  );

  static final photoFileStore = Provider<PhotoFileStore>(
    (ref) => PhotoFileStore(
      root: ref.watch(photosDirectory),
      shrinker: ref.watch(photoShrinker),
    ),
    name: 'photoFileStore',
  );

  static final features = Provider<Features>(
    (ref) => const Features(),
    name: 'features',
  );

  /// The current time; tests pin it.
  static final clock = Provider<DateTime Function()>(
    (ref) => DateTime.now,
    name: 'clock',
  );
}
