import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// Paints the stand-in puzzle picture: a sunrise over three hills.
///
/// It is drawn in code so the app is playable before the real images of
/// issue E6-3 exist. Every region shades in two directions, so no two tiles
/// look alike.
Future<ui.Image> paintPlaceholderImage({int size = 768}) {
  final s = size.toDouble();
  final frame = Rect.fromLTWH(0, 0, s, s);
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder, frame);

  Paint gradient(Alignment begin, Alignment end, List<Color> colors) => Paint()
    ..shader = LinearGradient(
      begin: begin,
      end: end,
      colors: colors,
    ).createShader(frame);

  canvas.drawRect(
    frame,
    gradient(Alignment.topLeft, Alignment.bottomRight, const [
      Color(0xFF6DB7F2),
      Color(0xFFFBE19A),
      Color(0xFFF6A15A),
    ]),
  );
  canvas.drawCircle(
    Offset(s * 0.68, s * 0.34),
    s * 0.16,
    Paint()..color = const Color(0xFFFFF9EA),
  );
  canvas.drawCircle(
    Offset(s * 0.68, s * 0.34),
    s * 0.12,
    Paint()..color = const Color(0xFFF7C948),
  );

  // Clouds, each a different size.
  for (final (x, y, r) in [(0.2, 0.18, 0.05), (0.42, 0.1, 0.035)]) {
    for (final shift in [-1.0, 0.0, 1.0]) {
      canvas.drawCircle(
        Offset(s * (x + shift * r * 0.9), s * (y - (shift == 0 ? r * 0.4 : 0))),
        s * r,
        Paint()..color = const Color(0xFFFFFDF6),
      );
    }
  }

  void hill(double peakX, double peakY, List<Color> colors) {
    final path = Path()
      ..moveTo(0, s)
      ..lineTo(0, s * (peakY + 0.22))
      ..quadraticBezierTo(s * peakX, s * (peakY - 0.12), s, s * (peakY + 0.18))
      ..lineTo(s, s)
      ..close();
    canvas.drawPath(
      path,
      gradient(Alignment.centerLeft, Alignment.bottomRight, colors),
    );
  }

  hill(0.3, 0.52, const [Color(0xFFC0E2AE), Color(0xFF73A658)]);
  hill(0.75, 0.66, const [Color(0xFF8CCB6B), Color(0xFF5F8A49)]);
  hill(0.4, 0.84, const [Color(0xFFF59BB7), Color(0xFFA7697C)]);

  final picture = recorder.endRecording();
  return picture.toImage(size, size).whenComplete(picture.dispose);
}
