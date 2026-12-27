import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'database/app_database.dart';
import 'storage/photo_file_store.dart';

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

  static final photoFileStore = Provider<PhotoFileStore>(
    (ref) => PhotoFileStore(root: ref.watch(photosDirectory)),
    name: 'photoFileStore',
  );

  /// The current time; tests pin it.
  static final clock = Provider<DateTime Function()>(
    (ref) => DateTime.now,
    name: 'clock',
  );
}
