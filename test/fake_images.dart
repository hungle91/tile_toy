import 'dart:async';
import 'dart:ui' as ui;

import 'package:tile_toy/core/images/puzzle_images.dart';

/// Gives every picture as [picture], or never when there is none, and
/// records the ids asked for.
class FakeImages extends PuzzleImages {
  FakeImages([this.picture]) : super((_) => throw UnimplementedError());

  final ui.Image? picture;
  final fullIds = <String>[];
  final thumbIds = <String>[];

  Future<ui.Image> _give() =>
      picture == null ? Completer<ui.Image>().future : Future.value(picture);

  @override
  Future<ui.Image> full(String id) {
    fullIds.add(id);
    return _give();
  }

  @override
  Future<ui.Image> thumb(String id) {
    thumbIds.add(id);
    return _give();
  }
}
