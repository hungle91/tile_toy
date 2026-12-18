import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/config.dart';

/// The game rules for the website's try-it board, compiled to
/// `website/assets/core.js` by `tool/build_website.dart`. It sets
/// `globalThis.tileToyCore`:
///
/// - `start(size, seed)`: a new Quick play Puzzle; returns its tiles.
/// - `slideLength(cell)`: the Moves a Slide from [cell] would make.
/// - `slide(cell)`: Slides and returns the Moves made, 0 when not legal.
/// - `tiles()`, `moves()`, `isSolved()`: the Game now.
void main() {
  late Game game;
  JSArray<JSNumber> tiles() => [for (final t in game.board.tiles) t.toJS].toJS;

  final core = JSObject()
    ..setProperty(
      'start'.toJS,
      ((int size, int seed) {
        game = Game.start(
          size: size,
          seed: seed,
          shuffleMoves: AppConfig.shuffleMovesBySize[size]!,
        );
        return tiles();
      }).toJS,
    )
    ..setProperty(
      'slideLength'.toJS,
      ((int cell) => game.board.slideLength(cell)).toJS,
    )
    ..setProperty('slide'.toJS, ((int cell) => game.slide(cell)).toJS)
    ..setProperty('tiles'.toJS, tiles.toJS)
    ..setProperty('moves'.toJS, (() => game.moves).toJS)
    ..setProperty('isSolved'.toJS, (() => game.isSolved).toJS);
  globalContext.setProperty('tileToyCore'.toJS, core);
}
