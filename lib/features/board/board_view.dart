import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/art_icon.dart';

/// Draws a [board] as plastic tiles cut from [image] and turns taps, drags
/// and swipes into Slides. The Parked tile waits in the Parking slot, in a
/// row above the grid's last column.
///
/// The board state changes as soon as an input is accepted; the animation
/// follows, so a new input is never blocked while tiles are still sliding.
/// The parent must rebuild this widget whenever [board] changes.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.board,
    required this.onSlide,
    this.image,
    this.onStuck,
    this.onBounce,
    this.solved = false,
    this.pressFeedback = false,
    this.jitterSeed = 0,
    this.tileNumbers = false,
    this.hintCell,
    this.pointerCell,
    this.semanticLabel,
  });

  final BoardState board;

  /// Asks for a Slide started at a cell. Returns the number of Moves made,
  /// 0 when the Slide was not legal.
  final int Function(int index) onSlide;

  /// The picture on the tiles. Without one, tiles show their number.
  final ui.Image? image;

  /// Called when the player taps a tile that cannot move.
  final VoidCallback? onStuck;

  /// Called when a tile is let go halfway and springs back.
  final VoidCallback? onBounce;

  /// When true the Parked tile slides home, the gaps close and input is
  /// ignored.
  final bool solved;

  /// Sinks the tile under the finger, and the line being dragged. For
  /// boards that can be played.
  final bool pressFeedback;

  /// Seeds the small per-tile offset, chosen once per Game.
  final int jitterSeed;

  /// Shows each tile's number in its top-left corner over the picture.
  final bool tileNumbers;

  /// The cell of the tile a Hint asks the player to Slide. Its outline
  /// blinks, or stays lit when the device asks for reduced motion.
  final int? hintCell;

  /// The cell the Pointer shows, in the First Game. Its hand taps, and
  /// moves from cell to cell, unless the device asks for
  /// reduced motion.
  final int? pointerCell;

  /// What a screen reader calls the grid.
  final String? semanticLabel;

  @override
  State<BoardView> createState() => BoardViewState();
}

/// One tile's offset from its cell, in pixels, decaying to zero.
class _TileAnimation {
  _TileAnimation(this.from, this.start, this.duration, {this.bump = false});

  final Offset from;
  final Duration start;
  final Duration duration;

  /// A bump goes out to [from] and comes back, instead of decaying from it.
  final bool bump;

  bool isDone(Duration now) => now - start >= duration;

  Offset valueAt(Duration now) {
    final t = ((now - start).inMicroseconds / duration.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    if (bump) return from * math.sin(math.pi * t);
    return from * (1 - AppMotion.slideCurve.transform(t));
  }
}

/// A line of tiles following the finger toward the empty space.
class _Drag {
  _Drag(this.index, this.tiles, this.direction);

  final int index;
  final Set<int> tiles;
  final Offset direction;
  double distance = 0;
}

@visibleForTesting
class BoardViewState extends State<BoardView> with TickerProviderStateMixin {
  late List<int> _shown = widget.board.tiles;
  late List<Offset> _jitter = _makeJitter();
  final Map<int, _TileAnimation> _animations = {};
  _Drag? _drag;
  double _cell = 0;

  /// The tiles sunk under the finger, kept until they have risen again.
  Set<int> _pressed = const {};
  int? _pressPointer;
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: AppMotion.tilePressIn,
    reverseDuration: AppMotion.tilePressOut,
  )..addStatusListener(_onPressStatus);

  /// How far the pressed tiles have sunk, from 0 to 1.
  @visibleForTesting
  double get pressDepth => _press.value;

  bool get _reducedMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// Whether the Parked tile sits in the top-right cell instead of the
  /// Parking slot. Display only: the board does not change. A solved board
  /// at rest, as on Home, starts that way.
  late bool _parkedHome = widget.board.isSolved;

  late final Ticker _ticker = createTicker(_onTick);
  Duration _now = Duration.zero;

  /// A win plays in three steps: the last Slide lands, the Parked tile
  /// slides home, then the gaps close.
  late final AnimationController _win = AnimationController(
    vsync: this,
    duration: _winLength,
    value: widget.solved ? 1 : 0,
  );
  static final _winLength = AppMotion.slide * 2 + AppMotion.winClose;
  static final _parkHome = Interval(
    _partOfWin(AppMotion.slide),
    _partOfWin(AppMotion.slide * 2),
    curve: AppMotion.slideCurve,
  );
  static final _closeGaps = Interval(
    _partOfWin(AppMotion.slide * 2),
    1,
    curve: AppMotion.slideCurve,
  );
  static double _partOfWin(Duration time) =>
      time.inMicroseconds / _winLength.inMicroseconds;

  /// One run is half a blink: the outline fades in, then back out.
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: AppMotion.hintBlink ~/ 2,
  );

  int get _size => widget.board.size;

  void _syncBlink() {
    final blink =
        widget.hintCell != null &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (blink == _blink.isAnimating) return;
    blink ? _blink.repeat(reverse: true) : _blink.stop();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncBlink();
  }

  List<Offset> _makeJitter() {
    final random = Mulberry32(widget.jitterSeed);
    double next() =>
        (random.nextUint32() / 0xFFFFFFFF * 2 - 1) * ToyTokens.tileJitter;
    return List.generate(_size * _size, (_) => Offset(next(), next()));
  }

  @override
  void didUpdateWidget(BoardView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncBlink();
    if (oldWidget.jitterSeed != widget.jitterSeed ||
        oldWidget.board.size != _size) {
      _jitter = _makeJitter();
    }
    if ((!widget.pressFeedback || widget.solved) && _press.value != 0) {
      _releasePress(instant: true);
    }
    if (widget.solved != oldWidget.solved) {
      if (!widget.solved) {
        _win.value = 0;
      } else if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _win.value = 1;
      } else {
        _win.forward();
      }
    }

    final next = widget.board.tiles;
    if (listEquals(next, _shown)) return;
    if (next.length == _shown.length) {
      // Every tile that changed cell starts from where it was on screen.
      for (var cell = 0; cell < next.length; cell++) {
        final tile = next[cell];
        final oldCell = _shown.indexOf(tile);
        if (tile == widget.board.blank || oldCell == cell) continue;
        final from = _offsetOf(tile) + _cellOrigin(oldCell) - _cellOrigin(cell);
        _animations[tile] = _TileAnimation(from, _now, AppMotion.slide);
      }
      // A tile came back into the top-right cell, as on an Undo.
      if (_parkedHome) {
        _parkedHome = false;
        final parked = widget.board.blank;
        _animations[parked] = _TileAnimation(
          _offsetOf(parked) + Offset(0, _cell),
          _now,
          AppMotion.slide,
        );
      }
      _startTicker();
    } else {
      _animations.clear();
      _parkedHome = widget.board.isSolved;
      _releasePress(instant: true);
    }
    _drag = null;
    _shown = next;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _win.dispose();
    _blink.dispose();
    _press.dispose();
    super.dispose();
  }

  void _onPressStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) _pressed = const {};
  }

  void _onPointerDown(PointerDownEvent event) {
    if (!widget.pressFeedback || widget.solved || _pressPointer != null) return;
    final position = event.localPosition;
    final cell = _cellAt(position);
    final int? tile;
    if (_onParked(position, cell)) {
      tile = widget.board.blank;
    } else if (cell == null || cell == widget.board.blankIndex) {
      return;
    } else {
      tile = _shown[cell];
    }
    _pressPointer = event.pointer;
    _press.value = 0;
    _pressed = {tile};
    if (_reducedMotion) {
      _press.value = 1;
    } else {
      _press.forward();
    }
  }

  void _onPointerEnd(PointerEvent event) {
    if (event.pointer == _pressPointer) _releasePress();
  }

  void _releasePress({bool instant = false}) {
    _pressPointer = null;
    if (instant || _reducedMotion) {
      _press.value = 0;
    } else {
      _press.reverse();
    }
  }

  void _onTick(Duration elapsed) {
    setState(() {
      _now = elapsed;
      _animations.removeWhere((_, animation) => animation.isDone(elapsed));
    });
    if (_animations.isEmpty) {
      _ticker.stop();
      _now = Duration.zero;
    }
  }

  void _startTicker() {
    if (!_ticker.isActive) _ticker.start();
  }

  /// Grid cells sit one row down: the row above holds the Parking slot.
  Offset _cellOrigin(int cell) =>
      Offset((cell % _size) * _cell, (cell ~/ _size + 1) * _cell);

  Offset _offsetOf(int tile) {
    var offset = _animations[tile]?.valueAt(_now) ?? Offset.zero;
    final drag = _drag;
    if (drag != null && drag.tiles.contains(tile)) {
      offset += drag.direction * drag.distance;
    }
    return offset;
  }

  int? _cellAt(Offset position) {
    if (_cell <= 0) return null;
    final column = (position.dx / _cell).floor();
    final row = (position.dy / _cell).floor() - 1;
    if (column < 0 || column >= _size || row < 0 || row >= _size) return null;
    return row * _size + column;
  }

  bool _inSlot(Offset position) =>
      position.dy >= 0 &&
      position.dy < _cell &&
      position.dx >= (_size - 1) * _cell;

  void _onTapUp(TapUpDetails details) {
    if (widget.solved) return;
    final position = details.localPosition;
    final cell = _cellAt(position);
    if (_onParked(position, cell)) return _moveParked();
    if (cell == null || cell == widget.board.blankIndex) return;
    // A full grid, or a tile not in line with the empty space.
    if (_parkedHome || widget.onSlide(cell) == 0) _bump(_shown[cell]);
  }

  bool _onParked(Offset position, int? cell) =>
      _parkedHome ? cell == widget.board.blankIndex : _inSlot(position);

  /// The Parked tile slides down into an empty top-right cell, or back up
  /// into the Parking slot, like on the real toy. Neither is a Move: the
  /// board does not change.
  void _moveParked() {
    final parked = widget.board.blank;
    if (!_parkedHome && widget.board.blankIndex != _size - 1) {
      return _bump(parked);
    }
    setState(() {
      _parkedHome = !_parkedHome;
      _animations[parked] = _TileAnimation(
        _offsetOf(parked) + Offset(0, _parkedHome ? -_cell : _cell),
        _now,
        AppMotion.slide,
      );
    });
    _startTicker();
  }

  /// Bumps [tile] out and back, for a tile that cannot move.
  void _bump(int tile) {
    setState(() {
      _animations[tile] = _TileAnimation(
        const Offset(ToyTokens.tileBump, 0),
        _now,
        AppMotion.snapBack,
        bump: true,
      );
    });
    _startTicker();
    widget.onStuck?.call();
  }

  void _onPanStart(DragStartDetails details) {
    if (widget.solved) return;
    final position = details.localPosition;
    final cell = _cellAt(position);
    if (_onParked(position, cell)) return _moveParked();
    if (cell == null || _parkedHome) return;
    final length = widget.board.slideLength(cell);
    if (length == 0) return;
    final step = (widget.board.blankIndex - cell) ~/ length;
    _drag = _Drag(
      cell,
      {for (var i = 0; i < length; i++) _shown[cell + i * step]},
      // Unit vector from the touched cell toward the empty space.
      (_cellOrigin(cell + step) - _cellOrigin(cell)) / _cell,
    );
    if (_pressPointer != null) setState(() => _pressed = _drag!.tiles);
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final along =
        details.delta.dx * drag.direction.dx +
        details.delta.dy * drag.direction.dy;
    setState(() {
      drag.distance = (drag.distance + along).clamp(0.0, _cell);
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final drag = _drag;
    if (drag == null) return;
    final velocity = details.velocity.pixelsPerSecond;
    final speed =
        velocity.dx * drag.direction.dx + velocity.dy * drag.direction.dy;
    // Past halfway, or a swipe: complete the Slide. didUpdateWidget then
    // animates the rest of the way from where the finger left the tiles.
    final commit = drag.distance > _cell / 2 || speed > 300;
    if (commit && widget.onSlide(drag.index) > 0) return;
    _springBack();
  }

  void _springBack() {
    final drag = _drag;
    if (drag == null) return;
    widget.onBounce?.call();
    setState(() {
      for (final tile in drag.tiles) {
        _animations[tile] = _TileAnimation(
          drag.direction * drag.distance,
          _now,
          AppMotion.snapBack,
        );
      }
      _drag = null;
    });
    _startTicker();
  }

  Widget _pointer(int cell) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final size = _cell * 0.6;
    final center = _cellOrigin(cell) + Offset(_cell / 2, _cell / 2);
    // The fingertip on the middle of the tile; the hand hangs below right.
    return AnimatedPositioned(
      key: const ValueKey('pointer'),
      duration: still ? Duration.zero : AppMotion.slide,
      curve: AppMotion.slideCurve,
      left: center.dx - size * 0.4,
      top: center.dy - size * 0.1,
      child: IgnorePointer(
        child: ExcludeSemantics(child: _TapHand(size: size)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The grid, and one row above it whose last cell is the Parking slot.
        _cell = math.min(
          constraints.maxWidth / _size,
          constraints.maxHeight / (_size + 1),
        );
        final side = _cell * _size;
        return Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: side,
            height: side + _cell,
            child: Stack(
              children: [
                // Only the grid and the Parking slot take touches; the rest
                // of the row above lets them through to the shell.
                Listener(
                  onPointerDown: _onPointerDown,
                  onPointerUp: _onPointerEnd,
                  onPointerCancel: _onPointerEnd,
                  child: GestureDetector(
                    onTapUp: _onTapUp,
                    onPanStart: _onPanStart,
                    onPanUpdate: _onPanUpdate,
                    onPanEnd: _onPanEnd,
                    onPanCancel: _springBack,
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_win, _blink, _press]),
                      builder: (context, _) => CustomPaint(
                        size: Size(side, side + _cell),
                        painter: _BoardPainter(
                          image: widget.image,
                          size: _size,
                          cell: _cell,
                          park: widget.solved
                              ? _parkHome.transform(_win.value)
                              : (_parkedHome ? 1 : 0),
                          tiles: _shown,
                          offsets: [for (final tile in _shown) _offsetOf(tile)],
                          jitter: _jitter,
                          tileNumbers: widget.tileNumbers,
                          hintCell: widget.solved ? null : widget.hintCell,
                          hintOpacity: _blink.isAnimating ? _blink.value : 1,
                          // 1 while playing, 0 once the gaps have closed.
                          open: 1 - _closeGaps.transform(_win.value),
                          pressed: _pressed,
                          press: AppMotion.slideCurve.transform(_press.value),
                        ),
                      ),
                    ),
                  ),
                ),
                if (widget.pointerCell case final cell? when !widget.solved)
                  _pointer(cell),
                if (widget.semanticLabel case final label?)
                  Positioned.fill(
                    top: _cell,
                    child: Semantics(
                      container: true,
                      label: label,
                      child: const SizedBox.expand(),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A tapping hand, its fingertip near the top-left of its box.
class _TapHand extends StatefulWidget {
  const _TapHand({required this.size});

  final double size;

  @override
  State<_TapHand> createState() => _TapHandState();
}

class _TapHandState extends State<_TapHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tap = AnimationController(
    vsync: this,
    duration: AppMotion.pointerTap ~/ 2,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (still) {
      _tap
        ..stop()
        ..value = 0;
    } else if (!_tap.isAnimating) {
      _tap.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _tap.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _tap,
      builder: (context, child) => Transform.translate(
        offset: Offset(
          0,
          widget.size * 0.12 * AppMotion.pointerTapCurve.transform(_tap.value),
        ),
        child: child,
      ),
      child: Stack(
        children: [
          Transform.translate(
            offset: Offset(0, widget.size * 0.04),
            child: ImageFiltered(
              imageFilter: ui.ImageFilter.blur(sigmaX: 3, sigmaY: 3),
              child: ArtIcon(
                Art.hand,
                size: widget.size,
                tint: AppColors.scrim,
              ),
            ),
          ),
          ArtIcon(Art.hand, size: widget.size),
        ],
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.image,
    required this.size,
    required this.cell,
    required this.park,
    required this.tiles,
    required this.offsets,
    required this.jitter,
    required this.tileNumbers,
    required this.hintCell,
    required this.hintOpacity,
    required this.open,
    required this.pressed,
    required this.press,
  });

  final ui.Image? image;
  final int size;
  final double cell;

  /// Where the Parked tile is: 0 in the Parking slot, 1 home in the
  /// top-right cell.
  final double park;
  final List<int> tiles;
  final List<Offset> offsets;
  final List<Offset> jitter;
  final bool tileNumbers;
  final int? hintCell;
  final double hintOpacity;
  final double open;

  /// The tiles under the finger, and how far they have sunk, 0 to 1.
  final Set<int> pressed;
  final double press;

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final parked = size - 1;
    final picture = image;

    for (var index = 0; index < tiles.length; index++) {
      final tile = tiles[index];
      // The empty space's tile is the Parked tile, which waits above the
      // top-right cell until it slides home on a win.
      final origin = tile == parked
          ? Offset((size - 1) * cell, cell * park)
          : Offset((index % size) * cell, (index ~/ size + 1) * cell);

      final sunk = pressed.contains(tile) ? press : 0.0;
      final rect = (origin & Size.square(cell))
          .deflate(
            ToyTokens.tileGap / 2 * open +
                cell * ToyTokens.tilePressDepth / 2 * sunk,
          )
          .shift(offsets[index] + jitter[tile] * open);
      final shape = RRect.fromRectAndRadius(
        rect,
        Radius.circular(cell * ToyTokens.tileCornerRadiusRatio * open),
      );

      canvas.save();
      canvas.clipRRect(shape);
      if (picture != null) {
        final sourceWidth = picture.width / size;
        final sourceHeight = picture.height / size;
        canvas.drawImageRect(
          picture,
          Rect.fromLTWH(
            (tile % size) * sourceWidth,
            (tile ~/ size) * sourceHeight,
            sourceWidth,
            sourceHeight,
          ),
          rect,
          Paint()..filterQuality = FilterQuality.medium,
        );
        if (tileNumbers) {
          _paintCornerNumber(canvas, rect, tile);
        }
      } else {
        canvas.drawRect(rect, Paint()..color = ToyTokens.tileFace);
      }
      // A light top edge and a dark bottom edge give the tile depth.
      if (open > 0) {
        const edge = ToyTokens.tileEdgeWidth;
        // A sunk tile swaps its edges: the light now falls on the bottom.
        final top = Color.lerp(
          ToyTokens.tileEdgeLight,
          ToyTokens.tileEdgeDark,
          sunk,
        )!;
        final bottom = Color.lerp(
          ToyTokens.tileEdgeDark,
          ToyTokens.tileEdgeLight,
          sunk,
        )!;
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top, rect.width, edge),
          Paint()..color = top.withValues(alpha: top.a * open),
        );
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.bottom - edge, rect.width, edge),
          Paint()..color = bottom.withValues(alpha: bottom.a * open),
        );
      }
      canvas.restore();

      if (index == hintCell) {
        const width = ToyTokens.hintOutlineWidth;
        canvas.drawRRect(
          shape.deflate(width / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = ToyTokens.hintBlink.withValues(alpha: hintOpacity),
        );
      }
    }
  }

  void _paintCornerNumber(Canvas canvas, Rect rect, int tile) {
    final number = TextPainter(
      text: TextSpan(
        text: '${tile + 1}',
        style: AppText.label.copyWith(fontSize: rect.width * 0.18, height: 1),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final pad = rect.width * 0.04;
    final badge = Rect.fromLTWH(
      rect.left,
      rect.top,
      number.width + pad * 3,
      number.height + pad * 2,
    );
    canvas.drawRRect(
      RRect.fromRectAndCorners(badge, bottomRight: Radius.circular(pad * 2)),
      Paint()..color = ToyTokens.tileFace.withValues(alpha: 0.85),
    );
    number.paint(canvas, badge.center - number.size.center(Offset.zero));
    number.dispose();
  }

  @override
  bool hitTest(Offset position) =>
      position.dy >= cell || position.dx >= (size - 1) * cell;

  // The tile lists are mutated in place, so there is nothing cheap to compare.
  @override
  bool shouldRepaint(_BoardPainter oldDelegate) => true;
}
