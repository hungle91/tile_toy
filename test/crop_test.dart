import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/photo_import/crop.dart';

void main() {
  const photo = ui.Size(400, 300);
  // A 150 px frame shows the 300 px square: one screen pixel is two photo
  // pixels.
  const frame = 150.0;

  test('the crop starts as the largest centered square', () {
    expect(initialCrop(photo), const ui.Rect.fromLTWH(50, 0, 300, 300));
    expect(
      initialCrop(const ui.Size(300, 400)),
      const ui.Rect.fromLTWH(0, 50, 300, 300),
    );
  });

  test('dragging moves the photo under the frame', () {
    // The photo follows the finger 10 px to the right: the frame sees a
    // square 20 photo pixels further left.
    expect(
      moveCrop(
        initialCrop(photo),
        photo,
        frame: frame,
        pan: const ui.Offset(10, 0),
      ),
      const ui.Rect.fromLTWH(30, 0, 300, 300),
    );
  });

  test('the photo can never leave a gap inside the frame', () {
    for (final pan in const [
      ui.Offset(900, 900),
      ui.Offset(-900, -900),
      ui.Offset(900, -900),
    ]) {
      for (final scale in [0.1, 1.0, 2.0, 50.0]) {
        final crop = moveCrop(
          initialCrop(photo),
          photo,
          frame: frame,
          pan: pan,
          scale: scale,
          focal: const ui.Offset(75, 75),
        );
        expect(crop.width, crop.height);
        expect(crop.left, greaterThanOrEqualTo(0));
        expect(crop.top, greaterThanOrEqualTo(0));
        expect(crop.right, lessThanOrEqualTo(400));
        expect(crop.bottom, lessThanOrEqualTo(300));
      }
    }
  });

  test('pinching zooms between covering the frame and 4 times that', () {
    ui.Rect pinch(double scale) => moveCrop(
      initialCrop(photo),
      photo,
      frame: frame,
      scale: scale,
      focal: const ui.Offset(75, 75),
    );
    expect(pinch(2), const ui.Rect.fromLTWH(125, 75, 150, 150));
    expect(pinch(50).width, 75);
    expect(pinch(0.2), initialCrop(photo));
  });

  test('the photo point under the fingers stays there while zooming', () {
    // The frame's top-left corner shows photo point (50, 0) before and after.
    expect(
      moveCrop(initialCrop(photo), photo, frame: frame, scale: 2).topLeft,
      const ui.Offset(50, 0),
    );
  });

  test('a crop is scaled down to 1024 px and never scaled up', () async {
    final large = await createTestImage(width: 3000, height: 2000);
    final cropped = cropPhoto(
      large,
      const ui.Rect.fromLTWH(500, 0, 2000, 2000),
    );
    expect((cropped.width, cropped.height), (1024, 1024));

    final small = await createTestImage(width: 400, height: 300);
    final kept = cropPhoto(small, const ui.Rect.fromLTWH(50, 0, 300, 300));
    expect((kept.width, kept.height), (300, 300));
  });

  test('a photo is decoded with its long side at 4096 px at most', () async {
    Future<Uint8List> png(int width, int height) async {
      final image = await createTestImage(width: width, height: height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    }

    final small = await decodePhoto(await png(40, 30));
    expect((small.width, small.height), (40, 30));

    final large = await decodePhoto(await png(8192, 16));
    expect((large.width, large.height), (4096, 8));
  });

  test('a file that is not a picture cannot be decoded', () {
    expect(
      decodePhoto(Uint8List.fromList(List.filled(64, 7))),
      throwsA(anything),
    );
  });
}
