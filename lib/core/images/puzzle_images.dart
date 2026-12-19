import 'dart:typed_data';
import 'dart:ui' as ui;

/// Decodes the bundled pictures of Levels, Daily Puzzles, Quick play and the
/// First Game.
///
/// A picture's id names its file, in the folder named by the id's first
/// part: `journey_07` is `assets/images/journey/journey_07.webp`. Decoded pictures are kept, so a
/// picture is read once per size.
class PuzzleImages {
  PuzzleImages(this._load);

  final Future<ByteData> Function(String asset) _load;
  final _cache = <(String, int?), Future<ui.Image>>{};

  static const thumbWidth = 256;

  /// The picture at its bundled size, for playing.
  Future<ui.Image> full(String id) => _decode(id, null);

  /// A small copy, for grids of pictures.
  Future<ui.Image> thumb(String id) => _decode(id, thumbWidth);

  Future<ui.Image> _decode(String id, int? width) =>
      _cache[(id, width)] ??= _read(id, width);

  Future<ui.Image> _read(String id, int? width) async {
    final data = await _load(assetPath(id));
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      targetWidth: width,
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  }
}

String assetPath(String id) => 'assets/images/${id.split('_').first}/$id.webp';
