import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Offers [png] on the system share sheet. [origin] is where the sheet points
/// on an iPad.
typedef ShareImage = Future<void> Function(Uint8List png, Rect origin);

const _fileName = 'tile-toy.png';

/// The sheet takes a file, so the image is written to the temporary directory
/// and deleted once the sheet closes.
ShareImage shareThroughSheet({
  Future<Directory> Function() directory = getTemporaryDirectory,
  Future<void> Function(String path, Rect origin) send = _send,
}) => (png, origin) async {
  final file = File('${(await directory()).path}/$_fileName');
  await file.writeAsBytes(png);
  try {
    await send(file.path, origin);
  } finally {
    await _discard(file);
  }
};

Future<void> _send(String path, Rect origin) => SharePlus.instance.share(
  ShareParams(files: [XFile(path)], sharePositionOrigin: origin),
);

/// Deletes images an earlier launch left in [temporary]. On Android share_plus
/// keeps a copy of what it shares, so the app drops it at the next launch: the
/// app receiving it may still be reading while this one runs.
Future<void> clearSharedImages(Directory temporary) async {
  for (final entry in [
    Directory('${temporary.path}/share_plus'),
    File('${temporary.path}/$_fileName'),
  ]) {
    await _discard(entry);
  }
}

/// What cannot be deleted stays for the next launch: it fails neither a share
/// that worked nor the launch.
Future<void> _discard(FileSystemEntity entry) async {
  try {
    if (await entry.exists()) await entry.delete(recursive: true);
  } on FileSystemException catch (error) {
    debugPrint('Shared image not deleted: $error');
  }
}
