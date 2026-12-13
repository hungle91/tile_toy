import 'dart:async';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/core/widgets/raised_button.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/board/board_view.dart';
import 'package:tile_toy/features/shell/toy_shell.dart';
import 'package:tile_toy/features/game/game_controller.dart';

import 'fake_file_store.dart';

void main() {
  // The picture never arrives in these tests; tiles then show numbers.
  Future<void> pumpApp(
    WidgetTester tester, {
    FakeFileStore? files,
    // A phone in portrait.
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = await FileSaveService.load(files ?? FakeFileStore());
    await tester.pumpWidget(
      TileToyApp(
        // A new key each time: a new launch of the app.
        key: UniqueKey(),
        save: save,
        router: buildRouter(picture: Completer<ui.Image>().future, save: save),
      ),
    );
    await tester.pumpAndSettle();
  }

  BoardView boardView(WidgetTester tester) =>
      tester.widget<BoardView>(find.byType(BoardView));

  /// Makes one Slide of one Move on the Game screen.
  Future<void> slideOnce(WidgetTester tester) async {
    final view = boardView(tester);
    final cells = view.board.tiles.length;
    final cell = List.generate(
      cells,
      (i) => i,
    ).firstWhere((i) => view.board.slideLength(i) == 1);
    expect(view.onSlide(cell), 1);
    await tester.pump();
  }

  Future<void> leaveThroughPauseMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
  }

  testWidgets('an unfinished Game survives an app kill and continues from '
      'Home', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files);
    expect(find.text('Continue'), findsNothing);

    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await slideOnce(tester);
    await slideOnce(tester);
    final tiles = List.of(boardView(tester).board.tiles);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();

    // Killed mid-Game: the next launch starts from the file alone.
    await pumpApp(tester, files: files);
    expect(find.text('3x3 · 2 Moves · 0:00'), findsOneWidget);
    await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, tiles);
    expect(find.text('2'), findsWidgets);

    // Undo history came back too: two Slides to step back, then none.
    await tester.tap(find.text('Undo'));
    await tester.pump();
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(find.text('4'), findsWidgets);
    expect(
      tester.widget<RaisedButton>(find.byType(RaisedButton)).onPressed,
      isNull,
    );
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('starting a new Game over an unfinished one asks first', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await slideOnce(tester);
    await leaveThroughPauseMenu(tester);
    expect(find.text('3x3 · 1 Move · 0:00'), findsOneWidget);

    await tester.tap(find.text('4x4'));
    await tester.pumpAndSettle();
    expect(find.text('Start a new Game?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('3x3 · 1 Move · 0:00'), findsOneWidget);

    await tester.tap(find.text('4x4'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Game'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, hasLength(16));
    await leaveThroughPauseMenu(tester);
    expect(find.text('Continue'), findsNothing);
  });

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
    expect(find.text('Hộp đồ'), findsOneWidget);
  });

  testWidgets('tabs that are not built yet say so', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Journey'));
    await tester.pumpAndSettle();
    expect(find.text('Coming soon'), findsOneWidget);
  });

  bool switchValue(WidgetTester tester, String label) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, label))
      .value;

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('Settings opens from Home, its choices survive a relaunch, '
      'and Back returns Home', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files);
    await openSettings(tester);
    expect(switchValue(tester, 'Sound'), isTrue);
    expect(switchValue(tester, 'Haptics'), isTrue);
    expect(switchValue(tester, 'Tile numbers'), isFalse);
    expect(switchValue(tester, 'Shell scratches'), isTrue);

    for (final label in [
      'Sound',
      'Haptics',
      'Tile numbers',
      'Shell scratches',
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await pumpApp(tester, files: files);
    await openSettings(tester);
    expect(switchValue(tester, 'Sound'), isFalse);
    expect(switchValue(tester, 'Haptics'), isFalse);
    expect(switchValue(tester, 'Tile numbers'), isTrue);
    expect(switchValue(tester, 'Shell scratches'), isFalse);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Quick play'), findsOneWidget);
  });

  testWidgets('the chosen language replaces the device language and is '
      'remembered', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files);
    await openSettings(tester);
    await tester.tap(find.text('Tiếng Việt'));
    await tester.pumpAndSettle();
    expect(find.text('Cài đặt'), findsOneWidget);

    await pumpApp(tester, files: files);
    expect(find.text('Chơi nhanh'), findsOneWidget);
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theo thiết bị'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
  });

  testWidgets('tile numbers and shell scratches reach the Game', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    expect(boardView(tester).tileNumbers, isFalse);
    expect(tester.widget<ToyShell>(find.byType(ToyShell)).scratches, isTrue);
    await leaveThroughPauseMenu(tester);

    await openSettings(tester);
    await tester.tap(find.text('Tile numbers'));
    await tester.tap(find.text('Shell scratches'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(tester.widget<ToyShell>(find.byType(ToyShell)).scratches, isFalse);

    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    expect(boardView(tester).tileNumbers, isTrue);
    expect(tester.widget<ToyShell>(find.byType(ToyShell)).scratches, isFalse);
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('Settings works on a tablet in landscape beside the tab rail', (
    tester,
  ) async {
    await pumpApp(tester, size: const Size(1280, 800));
    await openSettings(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Toy Box'), findsOneWidget);
    expect(find.text('Shell scratches'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Quick play'), findsOneWidget);
  });

  test('formatElapsed shows minutes and two-digit seconds', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 75)), '1:15');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
  });
}
