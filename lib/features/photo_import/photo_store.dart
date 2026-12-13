import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';

/// The files of the Photos in My Collection, one per Photo id.
abstract interface class PhotoStore {
  /// Ids of the Photos that have a file.
  Future<Set<String>> ids();

  Future<void> write(String id, ui.Image photo);

  /// The Photo, decoded. Throws when it has no file.
  Future<ui.Image> read(String id);

  /// The Photo for an [Image] widget.
  ImageProvider image(String id);

  Future<void> delete(String id);
}

/// JPEG files in the app's private folder, left out of the OS backup.
class FilePhotoStore implements PhotoStore {
  FilePhotoStore._(this.directory);

  static const _backup = MethodChannel('tile_toy/backup');

  final Directory directory;

  /// The store in the folder `photos` of [support]. On Android the backup
  /// rules leave that folder out; on iOS it is marked here at each launch.
  static Future<FilePhotoStore> open(Directory support) async {
    final directory = Directory('${support.path}/photos');
    await directory.create(recursive: true);
    // A write that never finished.
    for (final entry in directory.listSync()) {
      if (entry.path.endsWith('.tmp')) await entry.delete();
    }
    if (Platform.isIOS) {
      try {
        await _backup.invokeMethod<void>('exclude', directory.path);
      } on PlatformException catch (error, stack) {
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'photos',
          ),
        );
      }
    }
    return FilePhotoStore._(directory);
  }

  File _file(String id) => File('${directory.path}/$id.jpg');

  @override
  Future<Set<String>> ids() async => {
    for (final entry in directory.listSync())
      if (entry is File && entry.path.endsWith('.jpg'))
        entry.uri.pathSegments.last.replaceFirst(RegExp(r'\.jpg$'), ''),
  };

  @override
  Future<void> write(String id, ui.Image photo) async {
    final pixels = await photo.toByteData(format: ui.ImageByteFormat.rawRgba);
    final jpeg = await compute(_encodeJpeg, (
      width: photo.width,
      height: photo.height,
      rgba: pixels!.buffer.asUint8List(),
    ));
    // Renamed into place, so a Photo file is never half written.
    final temp = File('${_file(id).path}.tmp');
    await temp.writeAsBytes(jpeg, flush: true);
    await temp.rename(_file(id).path);
  }

  @override
  Future<ui.Image> read(String id) async {
    final codec = await ui.instantiateImageCodec(await _file(id).readAsBytes());
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  @override
  ImageProvider image(String id) => FileImage(_file(id));

  @override
  Future<void> delete(String id) async {
    try {
      await _file(id).delete();
    } on FileSystemException {
      // Already gone.
    }
  }
}

Uint8List _encodeJpeg(({int width, int height, Uint8List rgba}) photo) =>
    img.encodeJpg(
      img.Image.fromBytes(
        width: photo.width,
        height: photo.height,
        bytes: photo.rgba.buffer,
        numChannels: 4,
      ),
      quality: AppConfig.photoJpegQuality,
    );
