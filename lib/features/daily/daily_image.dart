import 'dart:ui' as ui;

import '../board/placeholder_image.dart';

Future<ui.Image>? _standIn;

/// The picture of the Daily Puzzle of [date], a yyyy-MM-dd. Every date shows
/// the stand-in until the 30-image pool of issue #21 exists.
Future<ui.Image> dailyImage(String date) =>
    _standIn ??= paintPlaceholderImage(size: 128);
