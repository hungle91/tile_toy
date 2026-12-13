import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:path_provider/path_provider.dart';

import 'crop.dart';

/// Why a photo did not arrive.
enum PhotoProblem { cameraUnavailable, unreadable }

class PhotoImportException implements Exception {
  const PhotoImportException(this.problem);

  final PhotoProblem problem;
}

/// Where the player's photos come from. Each call gives the decoded photo,
/// or null when the player cancelled, and throws [PhotoImportException]
/// when there is no photo to give.
abstract interface class PhotoSource {
  Future<ui.Image?> pickFromGallery();

  Future<ui.Image?> takePhoto();
}

/// The system photo picker and the system camera. Neither asks for access
/// to the whole photo library.
class ImagePickerPhotoSource implements PhotoSource {
  /// On Android the plugin only uses the system photo picker when asked to,
  /// and opens the file browser otherwise.
  ImagePickerPhotoSource() {
    final platform = ImagePickerPlatform.instance;
    if (platform is ImagePickerAndroid) platform.useAndroidPhotoPicker = true;
  }

  /// Deletes the photo the picker saved for an app that Android stopped
  /// while the camera or the picker was open. Call it once at launch.
  static Future<void> discardLostPhoto() async {
    if (!Platform.isAndroid) return;
    try {
      final lost = await ImagePicker().retrieveLostData();
      for (final file in lost.files ?? const <XFile>[]) {
        await _delete(File(file.path));
      }
    } on PlatformException {
      // Nothing to clean up must not stop the launch.
    }
  }

  static Future<void> _delete(FileSystemEntity entry) async {
    try {
      await entry.delete(recursive: true);
    } on FileSystemException {
      // Already gone.
    }
  }

  static Set<String> _entries(Directory directory) => directory.existsSync()
      ? {for (final entry in directory.listSync()) entry.path}
      : {};

  @override
  Future<ui.Image?> pickFromGallery() =>
      _photo(ImageSource.gallery, PhotoProblem.unreadable);

  @override
  Future<ui.Image?> takePhoto() =>
      _photo(ImageSource.camera, PhotoProblem.cameraUnavailable);

  Future<ui.Image?> _photo(ImageSource source, PhotoProblem onRefused) async {
    // The picker writes into the app's cache: a copy of the picked photo in
    // a folder of its own, or the camera's file, which stays even when the
    // player cancels. Nothing may stay on disk, so whatever appears there
    // while the picker is open is deleted.
    final cache = await getTemporaryDirectory();
    final before = _entries(cache);
    try {
      final XFile? file;
      try {
        file = await ImagePicker().pickImage(
          source: source,
          // Full metadata would ask for the photo library on iOS.
          requestFullMetadata: false,
        );
      } on PlatformException {
        throw PhotoImportException(onRefused);
      }
      if (file == null) return null;
      try {
        return await decodePhoto(await file.readAsBytes());
      } on Exception {
        throw const PhotoImportException(PhotoProblem.unreadable);
      }
    } finally {
      for (final entry in cache.existsSync() ? cache.listSync() : const []) {
        if (!before.contains(entry.path)) await _delete(entry);
      }
    }
  }
}
