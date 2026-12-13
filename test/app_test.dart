import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/features/board/board_view.dart';
import 'package:tile_toy/features/game/game_controller.dart';

void main() {
  // The picture never arrives in these tests; tiles then show numbers.
  Future<void> pumpApp(WidgetTester tester) async {
    // A phone in portrait.
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      TileToyApp(router: buildRouter(picture: Completer<ui.Image>().future)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Home opens a Game; a Slide counts Moves; Undo counts again', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Quick play'), findsOneWidget);
    expect(find.text('Toy Box'), findsOneWidget);

    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    // The tab bar is hidden on the Game screen.
    expect(find.text('Toy Box'), findsNothing);
    expect(find.text('0:00'), findsOneWidget);

    final view = tester.widget<BoardView>(find.byType(BoardView));
    final cell = List.generate(
      9,
      (i) => i,
    ).firstWhere((i) => view.board.slideLength(i) == 1);
    expect(view.onSlide(cell), 1);
    await tester.pump();
    expect(find.text('1'), findsWidgets);

    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('2'), findsWidgets);

    // Leave through the pause menu, which also stops the clock's timer.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Paused'), findsOneWidget);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Quick play'), findsOneWidget);
  });

  testWidgets('the interface is in Vietnamese on a Vietnamese device', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('vi')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester);
    expect(find.text('Chơi nhanh'), findsOneWidget);
    expect(find.text('Hộp đồ chơi'), findsOneWidget);
  });

  testWidgets('tabs that are not built yet say so', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Journey'));
    await tester.pumpAndSettle();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  test('formatElapsed shows minutes and two-digit seconds', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 75)), '1:15');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
  });
}
