import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/features/board/board_view.dart';

void main() {
  late BoardState board;
  late int moves;
  late int stuck;

  /// A 3x3 board of 100 px cells under one row for the Parking slot, so
  /// grid cell (row, column) has its center at (column * 100 + 50,
  /// row * 100 + 150) and the Parking slot at (250, 50). It counts as won
  /// once a Slide solves it.
  Future<void> pumpBoard(
    WidgetTester tester, {
    BoardState? start,
    ui.Image? image,
    bool reducedMotion = false,
  }) async {
    board = start ?? BoardState.solved(3);
    moves = 0;
    stuck = 0;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(disableAnimations: reducedMotion),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 300,
              height: 400,
              child: StatefulBuilder(
                builder: (context, setState) => BoardView(
                  board: board,
                  image: image,
                  solved: moves > 0 && board.isSolved,
                  semanticLabel: 'Board',
                  onStuck: () => stuck++,
                  onSlide: (index) {
                    final made = board.slide(index);
                    setState(() => moves += made);
                    return made;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('tapping a tile in line with the empty space slides the line', (
    tester,
  ) async {
    await pumpBoard(tester);
    await tester.tapAt(const Offset(50, 150));
    await tester.pumpAndSettle();
    expect(moves, 2);
    expect(board.tiles, [2, 0, 1, 3, 4, 5, 6, 7, 8]);
    expect(stuck, 0);
  });

  /// Matches a canvas that draws the picture's top-right piece, cut from a
  /// 30 px test image, centered inside [cell].
  PaintPattern drawsParkedTileIn(Rect cell) => paints
    ..something(
      (method, arguments) =>
          method == #drawImageRect &&
          arguments[1] == const Rect.fromLTWH(20, 0, 10, 10) &&
          cell.contains((arguments[2] as Rect).center),
    );

  const slotCell = Rect.fromLTWH(200, 0, 100, 100);
  const cornerCell = Rect.fromLTWH(200, 100, 100, 100);

  testWidgets('while playing, the Parked tile waits in the Parking slot', (
    tester,
  ) async {
    final image = await tester.runAsync(
      () => createTestImage(width: 30, height: 30),
    );
    await pumpBoard(tester, image: image);
    expect(find.byType(CustomPaint), drawsParkedTileIn(slotCell));
    expect(find.byType(CustomPaint), isNot(drawsParkedTileIn(cornerCell)));
  });

  /// One Slide from solved: tile 5 sits in the top-right cell, at
  /// (250, 150), above the empty space.
  BoardState oneSlideFromSolved() => BoardState.solved(3)..slide(5);

  testWidgets('on a win the Parked tile waits for the last Slide, then '
      'slides into the top-right cell', (tester) async {
    final image = await tester.runAsync(
      () => createTestImage(width: 30, height: 30),
    );
    await pumpBoard(tester, start: oneSlideFromSolved(), image: image);
    await tester.tapAt(const Offset(250, 150));
    await tester.pump();
    expect(moves, 1);
    await tester.pump(AppMotion.slide ~/ 2);
    expect(find.byType(CustomPaint), drawsParkedTileIn(slotCell));

    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), drawsParkedTileIn(cornerCell));
    expect(find.byType(CustomPaint), isNot(drawsParkedTileIn(slotCell)));
  });

  testWidgets('with reduced motion the Parked tile is home at once', (
    tester,
  ) async {
    final image = await tester.runAsync(
      () => createTestImage(width: 30, height: 30),
    );
    await pumpBoard(
      tester,
      start: oneSlideFromSolved(),
      image: image,
      reducedMotion: true,
    );
    await tester.tapAt(const Offset(250, 150));
    await tester.pump();
    expect(find.byType(CustomPaint), drawsParkedTileIn(cornerCell));
  });

  testWidgets('a tap or drag on the Parked tile bumps it and moves nothing', (
    tester,
  ) async {
    await pumpBoard(tester);
    await tester.tapAt(const Offset(250, 50));
    await tester.pumpAndSettle();
    expect(stuck, 1);

    await tester.dragFrom(const Offset(250, 50), const Offset(0, 90));
    await tester.pumpAndSettle();
    expect(stuck, 2);
    expect(moves, 0);
  });

  testWidgets('a tap on the row above the grid, outside the Parking slot, '
      'reaches what lies under the board', (tester) async {
    var under = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 400,
            child: Stack(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => under++,
                  child: const SizedBox.expand(),
                ),
                BoardView(
                  board: BoardState.solved(3),
                  onSlide: (_) => fail('no Slide expected'),
                  onStuck: () => fail('no bump expected'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(const Offset(50, 50));
    await tester.tapAt(const Offset(150, 50));
    expect(under, 2);
  });

  testWidgets('a screen reader finds the board on the grid only, so the '
      'empty row above it leaves the preview under it reachable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpBoard(tester);
    expect(
      tester.getRect(find.bySemanticsLabel('Board')),
      const Rect.fromLTWH(0, 100, 300, 300),
    );
    semantics.dispose();
  });

  testWidgets('tapping a tile that cannot move reports it and moves nothing', (
    tester,
  ) async {
    await pumpBoard(tester);
    await tester.tapAt(const Offset(50, 350));
    await tester.pumpAndSettle();
    expect(moves, 0);
    expect(stuck, 1);
    expect(board.isSolved, isTrue);
  });

  testWidgets('a drag past halfway slides; a short one springs back', (
    tester,
  ) async {
    await pumpBoard(tester);
    // Cell 5 is below the empty space. Drag it up slowly, 30 px of travel
    // after the touch slop: not enough.
    var gesture = await tester.startGesture(const Offset(250, 250));
    await gesture.moveBy(const Offset(0, -25));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(moves, 0);

    gesture = await tester.startGesture(const Offset(250, 250));
    await gesture.moveBy(const Offset(0, -25));
    await gesture.moveBy(const Offset(0, -70));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(moves, 1);
    expect(board.blankIndex, 5);
  });

  testWidgets('a drag away from the empty space does nothing', (tester) async {
    await pumpBoard(tester);
    await tester.dragFrom(const Offset(250, 250), const Offset(0, 90));
    await tester.pumpAndSettle();
    expect(moves, 0);
  });

  testWidgets('a solved board ignores input', (tester) async {
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: BoardView(
          board: BoardState.solved(3),
          solved: true,
          onSlide: (_) => fail('no Slide expected'),
        ),
      ),
    );
    await tester.tapAt(const Offset(50, 50));
    await tester.pumpAndSettle();
  });

  Future<void> pumpHinted(
    WidgetTester tester, {
    int? hintCell,
    bool reducedMotion = false,
  }) => tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(disableAnimations: reducedMotion),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: BoardView(
          board: BoardState.solved(3),
          onSlide: (_) => 0,
          hintCell: hintCell,
        ),
      ),
    ),
  );

  PaintPattern hintOutline() => paints
    ..something(
      (method, arguments) =>
          method == #drawRRect &&
          (arguments[1] as Paint).style == PaintingStyle.stroke,
    );

  testWidgets('the hinted tile blinks', (tester) async {
    await pumpHinted(tester);
    expect(find.byType(CustomPaint), isNot(hintOutline()));
    expect(tester.hasRunningAnimations, isFalse);

    await pumpHinted(tester, hintCell: 5);
    expect(find.byType(CustomPaint), hintOutline());
    expect(tester.hasRunningAnimations, isTrue);

    await pumpHinted(tester);
    expect(find.byType(CustomPaint), isNot(hintOutline()));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('with reduced motion the hinted tile is marked without '
      'blinking', (tester) async {
    await pumpHinted(tester, hintCell: 5, reducedMotion: true);
    expect(find.byType(CustomPaint), hintOutline());
    expect(tester.hasRunningAnimations, isFalse);
  });
}
