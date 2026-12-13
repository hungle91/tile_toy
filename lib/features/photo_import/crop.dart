import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import '../../core/config.dart';

/// The largest square of a photo of [size], centered: what the crop screen
/// shows first.
ui.Rect initialCrop(ui.Size size) => ui.Rect.fromCenter(
  center: size.center(ui.Offset.zero),
  width: size.shortestSide,
  height: size.shortestSide,
);

/// The square of the photo the frame shows after a drag or a pinch.
///
/// [crop] and the result are in photo pixels; [pan], [focal] and [frame],
/// the side of the frame, are in screen pixels, with [focal] measured from
/// the frame's top-left corner. The photo point under [focal] stays there
/// while [scale] zooms. The result never leaves the photo, so the frame
/// never shows a gap, and never zooms past [AppConfig.photoMaxZoom].
ui.Rect moveCrop(
  ui.Rect crop,
  ui.Size photo, {
  required double frame,
  ui.Offset pan = ui.Offset.zero,
  double scale = 1,
  ui.Offset focal = ui.Offset.zero,
}) {
  final side = (crop.width / scale).clamp(
    photo.shortestSide / AppConfig.photoMaxZoom,
    photo.shortestSide,
  );
  final fixed = crop.topLeft + focal * (crop.width / frame);
  final topLeft = fixed - focal * (side / frame) - pan * (side / frame);
  return ui.Rect.fromLTWH(
    topLeft.dx.clamp(0, photo.width - side),
    topLeft.dy.clamp(0, photo.height - side),
    side,
    side,
  );
}

/// The [crop] square of [photo] as a Photo, scaled down to
/// [AppConfig.photoSide] when it is larger and never scaled up.
ui.Image cropPhoto(ui.Image photo, ui.Rect crop) {
  final side = crop.width.round().clamp(1, AppConfig.photoSide);
  final recorder = ui.PictureRecorder();
  ui.Canvas(recorder).drawImageRect(
    photo,
    crop,
    ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
    ui.Paint()..filterQuality = ui.FilterQuality.medium,
  );
  final picture = recorder.endRecording();
  final image = picture.toImageSync(side, side);
  picture.dispose();
  return image;
}

/// Decodes a photo file, turned upright, with its long side scaled down to
/// [AppConfig.photoDecodeMaxSide] when it is longer. Throws when [bytes] is
/// not a photo the device can read.
Future<ui.Image> decodePhoto(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(bytes),
    getTargetSize: (width, height) {
      final longSide = math.max(width, height);
      if (longSide <= AppConfig.photoDecodeMaxSide) {
        return ui.TargetImageSize(width: width, height: height);
      }
      final ratio = AppConfig.photoDecodeMaxSide / longSide;
      return ui.TargetImageSize(
        width: math.max(1, (width * ratio).round()),
        height: math.max(1, (height * ratio).round()),
      );
    },
  );
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}
