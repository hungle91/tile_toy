import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/core/config.dart';
import 'package:tile_toy/features/shell/shell_style.dart';
import 'package:tile_toy/features/shell/toy_shell.dart';

void main() {
  const boardKey = Key('board');

  setUpAll(() async {
    // Real glyph widths: the test font would hide a label that is too long.
    final baloo = FontLoader('Baloo 2');
    baloo.addFont(rootBundle.load('assets/fonts/Baloo2-Bold.ttf'));
    await baloo.load();
  });

  test('the shell embosses TILE TOY on two lines', () {
    expect(ShellGeometry.labelText, 'TILE\nTOY');
  });

  for (final width in [140.0, 300.0, 600.0]) {
    for (final size in AppConfig.shuffleMovesBySize.keys) {
      test('the label fits its box at width $width, ${size}x$size', () {
        final shell = ShellGeometry(width, size);
        final text = TextPainter(
          text: TextSpan(
            text: ShellGeometry.labelText,
            style: shell.labelStyle(const Color(0xFF000000)),
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
        )..layout();
        expect(text.width, lessThanOrEqualTo(shell.label.width));
        expect(text.height, lessThanOrEqualTo(shell.label.height));
        text.dispose();
      });
    }
  }

  for (final style in ShellStyle.values) {
    testWidgets('the ${style.name} shell paints at every board size', (
      tester,
    ) async {
      for (final size in AppConfig.shuffleMovesBySize.keys) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: SizedBox(
                width: 300,
                child: ToyShell(
                  style: style,
                  size: size,
                  board: const SizedBox(),
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      }
    });
  }

  for (final size in AppConfig.shuffleMovesBySize.keys) {
    testWidgets('at ${size}x$size the board gets the well plus one row for the '
        'Parking slot', (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 400,
              child: ToyShell(
                style: ShellStyle.yellow,
                size: size,
                board: const SizedBox.expand(key: boardKey),
              ),
            ),
          ),
        ),
      );
      final shell = tester.getRect(find.byType(ToyShell));
      final board = tester.getRect(find.byKey(boardKey));

      // The well is 24 px in from the sides and the bottom of a 400 px
      // shell, and the tiles sit 4.8 px further in.
      expect(board.left, closeTo(28.8, 1e-6));
      expect(board.right, closeTo(371.2, 1e-6));
      expect(board.bottom, closeTo(shell.bottom - 28.8, 1e-6));
      expect(board.width / board.height, closeTo(size / (size + 1), 1e-9));
    });

    test('at ${size}x$size the Parking slot holds the Parked tile above the '
        'top-right cell and stays clear of the rest of the shell', () {
      final shell = ShellGeometry(400, size);
      final cell = shell.board.width / size;
      final parked = Rect.fromLTWH(
        shell.board.right - cell,
        shell.board.top,
        cell,
        cell,
      );

      // The Parked tile gets the grid's margin; the slot runs into the well.
      final margin = shell.wellInset;
      expect(
        shell.slot,
        rectMoreOrLessEquals(
          Rect.fromLTRB(
            parked.left - margin,
            parked.top - margin,
            parked.right + margin,
            shell.well.top,
          ),
        ),
      );
      expect(shell.slot.right, shell.well.right);

      expect(shell.slot.top, greaterThanOrEqualTo(shell.body.top + 24));
      expect(shell.slot.overlaps(shell.preview), isFalse);
      expect(shell.slot.overlaps(shell.loop), isFalse);
      expect(shell.slot.overlaps(shell.label), isFalse);
      expect(shell.label.overlaps(shell.preview), isFalse);
      expect(shell.label.overlaps(shell.loop), isFalse);
    });
  }
}
