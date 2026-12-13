import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/features/board/board_view.dart';

void main() {
  late BoardState board;
  late int moves;
  late int stuck;

  /// A 300 px board of 3x3, so each cell is 100 px and cell (row, column)
  /// has its center at (column * 100 + 50, row * 100 + 50). A taller
  /// [height] adds room above the grid, as the Parking slot row does.
  Future<void> pumpBoard(WidgetTester tester, {double height = 300}) async {
    board = BoardState.solved(3);
    moves = 0;
    stuck = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: height,
            child: StatefulBuilder(
              builder: (context, setState) => BoardView(
                board: board,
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
    );
  }

  testWidgets('tapping a tile in line with the empty space slides the line', (
    tester,
  ) async {
    await pumpBoard(tester);
    await tester.tapAt(const Offset(50, 50));
    await tester.pumpAndSettle();
    expect(moves, 2);
    expect(board.tiles, [2, 0, 1, 3, 4, 5, 6, 7, 8]);
    expect(stuck, 0);
  });

  testWidgets('in a rect taller than the grid, the grid sits at the bottom '
      'and the row above it takes no taps', (tester) async {
    await pumpBoard(tester, height: 400);
    await tester.tapAt(const Offset(50, 50));
    await tester.tapAt(const Offset(250, 50));
    await tester.pumpAndSettle();
    expect(moves, 0);
    expect(stuck, 0);

    await tester.tapAt(const Offset(50, 150));
    await tester.pumpAndSettle();
    expect(moves, 2);
    expect(board.tiles, [2, 0, 1, 3, 4, 5, 6, 7, 8]);
  });

  testWidgets('a screen reader finds the board on the grid only, so the '
      'empty row above it leaves the preview under it reachable', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpBoard(tester, height: 400);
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
    await tester.tapAt(const Offset(50, 250));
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
    var gesture = await tester.startGesture(const Offset(250, 150));
    await gesture.moveBy(const Offset(0, -25));
    await gesture.moveBy(const Offset(0, -30));
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(moves, 0);

    gesture = await tester.startGesture(const Offset(250, 150));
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
    await tester.dragFrom(const Offset(250, 150), const Offset(0, 90));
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
