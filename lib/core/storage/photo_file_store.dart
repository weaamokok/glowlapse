import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'photo_shrinker.dart';

/// Keeps photo files in a directory the app owns.
///
/// Photos are copied in on import and referred to by file name only, so the
/// app keeps working when the OS moves its container (iOS does this on every
/// update) or clears the camera cache.
class PhotoFileStore {
  PhotoFileStore({
    required this.root,
    this.shrinker,
    String Function()? newId,
  }) : _newId = newId ?? const Uuid().v4;

  final Directory root;

  /// Makes the stored copy smaller; without one, photos are kept as they are.
  final PhotoShrinker? shrinker;
  final String Function() _newId;

  /// Copies [source] into the store and returns its new file name.
  Future<String> import(File source) async {
    await root.create(recursive: true);
    final id = _newId();

    final shrunk = fileFor('$id.jpg');
    if (await shrinker?.shrink(source, shrunk) ?? false) return '$id.jpg';

    // A photo the phone can't shrink is kept whole rather than refused.
    if (await shrunk.exists()) await shrunk.delete();
    final extension = p.extension(source.path).toLowerCase();
    final fileName = '$id${extension.isEmpty ? '.jpg' : extension}';
    await source.copy(fileFor(fileName).path);
    return fileName;
  }

  File fileFor(String fileName) => File(p.join(root.path, fileName));

  /// Deletes a stored file; a file that is already gone is not an error.
  Future<void> delete(String fileName) async {
    final file = fileFor(fileName);
    if (await file.exists()) await file.delete();
  }
}
