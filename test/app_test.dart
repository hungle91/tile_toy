import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/core/widgets/app_card.dart';
import 'package:tile_toy/core/widgets/raised_button.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/board/board_view.dart';
import 'package:tile_toy/features/shell/toy_shell.dart';
import 'package:tile_toy/features/game/game_controller.dart';
import 'package:tile_toy/features/journey/journey_screen.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/core/widgets/star_row.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'fake_file_store.dart';

void main() {
  final stage1 = parseLevels(File(stage1Asset).readAsStringSync());

  // Unless a test gives one, the picture never arrives; tiles then show
  // numbers and a solved Game stays on the Game screen.
  Future<void> pumpApp(
    WidgetTester tester, {
    FakeFileStore? files,
    DateTime Function() now = DateTime.now,
    ui.Image? picture,
    int levelCount = 20,
    // A phone in portrait.
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = await FileSaveService.load(files ?? FakeFileStore(), now: now);
    await tester.pumpWidget(
      TileToyApp(
        // A new key each time: a new launch of the app.
        key: UniqueKey(),
        save: save,
        router: buildRouter(
          picture: picture == null
              ? Completer<ui.Image>().future
              : Future.value(picture),
          save: save,
          levels: stage1.take(levelCount).toList(),
          // In the app the solver runs in an isolate, which a widget test
          // cannot wait for.
          solveHint: (board) async => solveForHint(board),
          now: now,
        ),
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
      tester
          .widget<RaisedButton>(find.widgetWithText(RaisedButton, 'Undo'))
          .onPressed,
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

    // The Continue card pushed Quick play below the fold.
    await tester.ensureVisible(find.text('4x4'));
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
    await tester.tap(find.text('Photos'));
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

  RaisedButton hintButton(WidgetTester tester, int left) => tester
      .widget<RaisedButton>(find.widgetWithText(RaisedButton, 'Hint · $left'));

  testWidgets('the Hint button marks the next tile, counts down the 3 Hints '
      'of the day and comes back the next day', (tester) async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 9);
    await pumpApp(tester, files: files, now: () => now);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    expect(boardView(tester).hintCell, isNull);

    for (var left = 3; left > 0; left--) {
      await tester.tap(find.text('Hint · $left'));
      await tester.pump();
      await tester.pump();
      final view = boardView(tester);
      expect(view.board.slideLength(view.hintCell!), 1);
      // No second Hint while one is running.
      expect(hintButton(tester, left - 1).onPressed, isNull);

      // Any other Slide ends the Hint.
      final other = List.generate(
        9,
        (i) => i,
      ).firstWhere((i) => i != view.hintCell && view.board.slideLength(i) > 0);
      view.onSlide(other);
      await tester.pump();
      expect(boardView(tester).hintCell, isNull);
    }
    expect(hintButton(tester, 0).onPressed, isNull);
    await leaveThroughPauseMenu(tester);

    // The allowance is saved, and resets on the next calendar date.
    await pumpApp(tester, files: files, now: () => now);
    await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(hintButton(tester, 0).onPressed, isNull);
    await leaveThroughPauseMenu(tester);

    now = DateTime(2026, 12, 14, 9);
    await pumpApp(tester, files: files, now: () => now);
    await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(hintButton(tester, 3).onPressed, isNotNull);
    await leaveThroughPauseMenu(tester);
  });

  for (final size in ['4x4', '5x5']) {
    testWidgets('a $size Game has Hints too', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text(size));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hint · 3'));
      await tester.pump();
      await tester.pump();
      final view = boardView(tester);
      expect(view.board.slideLength(view.hintCell!), 1);
      expect(hintButton(tester, 2).onPressed, isNull);

      // The blink never settles, so end the Hint before leaving.
      final other = List.generate(
        view.board.tiles.length,
        (i) => i,
      ).firstWhere((i) => i != view.hintCell && view.board.slideLength(i) > 0);
      view.onSlide(other);
      await tester.pump();
      await leaveThroughPauseMenu(tester);
    });
  }

  LevelTile levelTile(WidgetTester tester, int number) =>
      tester.widget<LevelTile>(find.byKey(ValueKey(stage1[number - 1].id)));

  Future<void> openJourney(WidgetTester tester) async {
    await tester.tap(find.text('Journey'));
    await tester.pumpAndSettle();
  }

  Future<void> openLevel(WidgetTester tester, int number) async {
    await tester.tap(find.byKey(ValueKey(stage1[number - 1].id)));
    await tester.pumpAndSettle();
  }

  /// Solves the Game on screen in the fewest Moves, after [extra] wasted
  /// ones, and waits for the Results screen.
  Future<void> solve(WidgetTester tester, {int extra = 0}) async {
    final view = boardView(tester);
    for (var n = 0; n < extra; n++) {
      view.onSlide(
        List.generate(
          view.board.tiles.length,
          (i) => i,
        ).firstWhere((i) => view.board.slideLength(i) == 1),
      );
    }
    for (final cell in solveRowByRow(view.board)!) {
      view.onSlide(cell);
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<ui.Image> testPicture(WidgetTester tester) async =>
      (await tester.runAsync(() => createTestImage(width: 9, height: 9)))!;

  testWidgets('Journey lists the 20 Levels of Stage 1; only the first is '
      'open', (tester) async {
    await pumpApp(tester);
    await openJourney(tester);
    expect(find.text('Stage 1 · 3x3'), findsOneWidget);

    await tester.scrollUntilVisible(find.byKey(ValueKey(stage1.last.id)), 200);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(levelTile(tester, 1).locked, isFalse);
    expect(levelTile(tester, 1).stars, 0);
    // Three columns on a phone: each thumbnail is still square.
    final thumbnail = tester.getSize(
      find.descendant(
        of: find.byKey(ValueKey(stage1.first.id)),
        matching: find.byType(ClipRRect),
      ),
    );
    expect(thumbnail.width, thumbnail.height);
    expect(thumbnail.width, lessThan(120));
    expect(levelTile(tester, 2).locked, isTrue);

    // A locked Level does not open.
    await openLevel(tester, 2);
    expect(find.byType(BoardView), findsNothing);
    await openLevel(tester, 1);
    expect(boardView(tester).board.tiles, stage1.first.start().board.tiles);
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('solving a Level shows its stars, opens the next Level, and '
      'Next plays it', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files, picture: await testPicture(tester));
    await openJourney(tester);
    await openLevel(tester, 1);
    await solve(tester);

    expect(find.text('Solved!'), findsOneWidget);
    expect(tester.widget<StarRow>(find.byType(StarRow)).stars, 3);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Play again'), findsNothing);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, stage1[1].start().board.tiles);
    await leaveThroughPauseMenu(tester);

    // The stars are saved, and Level 2 is open after a relaunch.
    await pumpApp(tester, files: files);
    await openJourney(tester);
    expect(levelTile(tester, 1).stars, 3);
    expect(levelTile(tester, 2).locked, isFalse);
    expect(levelTile(tester, 3).locked, isTrue);
  });

  testWidgets('replaying a Level with more Moves keeps its best stars; '
      'Retry plays it again', (tester) async {
    await pumpApp(tester, picture: await testPicture(tester));
    await openJourney(tester);
    await openLevel(tester, 1);
    await solve(tester);
    expect(tester.widget<StarRow>(find.byType(StarRow)).stars, 3);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, stage1.first.start().board.tiles);
    // Par is 15: 40 wasted Moves leave at most 2 stars.
    await solve(tester, extra: 40);
    expect(tester.widget<StarRow>(find.byType(StarRow)).stars, lessThan(3));

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    await openJourney(tester);
    expect(levelTile(tester, 1).stars, 3);
  });

  testWidgets('Next after the last Level of the Stage opens the map', (
    tester,
  ) async {
    await pumpApp(tester, picture: await testPicture(tester), levelCount: 1);
    await openJourney(tester);
    await openLevel(tester, 1);
    await solve(tester);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Stage 1 · 3x3'), findsOneWidget);
    expect(levelTile(tester, 1).stars, 3);
  });

  testWidgets('an unfinished Journey Game resumes through the Continue '
      'card', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files);
    await openJourney(tester);
    await openLevel(tester, 1);
    await slideOnce(tester);
    final tiles = List.of(boardView(tester).board.tiles);
    await leaveThroughPauseMenu(tester);

    await pumpApp(tester, files: files);
    expect(find.text('3x3 · 1 Move · 0:00'), findsOneWidget);
    await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, tiles);
    await leaveThroughPauseMenu(tester);

    // The map opens the same unfinished Game too.
    await openJourney(tester);
    await openLevel(tester, 1);
    expect(boardView(tester).board.tiles, tiles);
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('the Journey map works on a tablet in landscape', (tester) async {
    await pumpApp(tester, size: const Size(1280, 800));
    await openJourney(tester);
    expect(tester.takeException(), isNull);
    expect(find.text('Toy Box'), findsOneWidget);
    expect(find.byType(LevelTile), findsNWidgets(20));
    await openLevel(tester, 1);
    expect(tester.takeException(), isNull);
    expect(find.byType(BoardView), findsOneWidget);
    await leaveThroughPauseMenu(tester);
  });

  Future<void> openDaily(WidgetTester tester) async {
    await tester.tap(find.text('Daily'));
    await tester.pumpAndSettle();
  }

  Future<void> playDaily(WidgetTester tester, String label) async {
    await tester.tap(find.widgetWithText(RaisedButton, label));
    await tester.pumpAndSettle();
  }

  testWidgets('the Daily tab plays today\'s Puzzle, then shows the first '
      'solve; a replay is not scored', (tester) async {
    final files = FakeFileStore();
    // A Monday.
    final now = DateTime(2026, 12, 14, 10);
    final picture = await testPicture(tester);
    await pumpApp(tester, files: files, now: () => now, picture: picture);
    await openDaily(tester);
    expect(find.text('Next Puzzle in 14:00:00'), findsOneWidget);
    expect(find.text('Solved today'), findsNothing);

    await playDaily(tester, 'Play');
    final start = startDailyGame(now).board.tiles;
    expect(boardView(tester).board.tiles, start);
    await solve(tester);
    final moves = tester.widgetList<Counter>(find.byType(Counter)).first.value;

    expect(find.text('Solved!'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Play again'), findsNothing);
    await tester.tap(find.text('Back to Daily'));
    await tester.pumpAndSettle();
    expect(find.text('Solved today'), findsOneWidget);
    expect(tester.widgetList<Counter>(find.byType(Counter)).first.value, moves);

    await playDaily(tester, 'Replay');
    expect(boardView(tester).board.tiles, start);
    await solve(tester, extra: 2);
    await tester.tap(find.text('Back to Daily'));
    await tester.pumpAndSettle();
    expect(tester.widgetList<Counter>(find.byType(Counter)).first.value, moves);

    await pumpApp(tester, files: files, now: () => now);
    await openDaily(tester);
    expect(tester.widgetList<Counter>(find.byType(Counter)).first.value, moves);
  });

  testWidgets('a Daily Game solved past midnight counts for the date of its '
      'Puzzle', (tester) async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 14, 23, 59);
    final picture = await testPicture(tester);
    await pumpApp(tester, files: files, now: () => now, picture: picture);
    await openDaily(tester);
    await playDaily(tester, 'Play');
    await slideOnce(tester);

    now = DateTime(2026, 12, 15, 0, 1);
    await solve(tester);
    await tester.tap(find.text('Back to Daily'));
    await tester.pumpAndSettle();
    // The new date has its own Puzzle, not solved yet.
    expect(find.text('Solved today'), findsNothing);
    await playDaily(tester, 'Play');
    expect(boardView(tester).board.tiles, startDailyGame(now).board.tiles);
    await leaveThroughPauseMenu(tester);

    await pumpApp(
      tester,
      files: files,
      now: () => DateTime(2026, 12, 14, 23, 59),
    );
    await openDaily(tester);
    expect(find.text('Solved today'), findsOneWidget);
  });

  testWidgets('an unfinished Daily Game continues from Home and from the '
      'Daily tab on its date, and is gone the next day', (tester) async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 14, 10);
    await pumpApp(tester, files: files, now: () => now);
    await openDaily(tester);
    await playDaily(tester, 'Play');
    await slideOnce(tester);
    final tiles = List.of(boardView(tester).board.tiles);
    // No Restart here: it would reset the Moves and time of the first solve.
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    expect(find.text('Restart'), findsNothing);
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await pumpApp(tester, files: files, now: () => now);
    await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, tiles);
    await leaveThroughPauseMenu(tester);
    await openDaily(tester);
    await playDaily(tester, 'Play');
    expect(boardView(tester).board.tiles, tiles);
    await leaveThroughPauseMenu(tester);

    now = DateTime(2026, 12, 15, 10);
    await pumpApp(tester, files: files, now: () => now);
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('the Daily card on Home plays today\'s Puzzle and shows the '
      'Streak; the Daily tab shows the Streak and the freezes', (tester) async {
    // A Monday.
    final now = DateTime(2026, 12, 14, 10);
    final picture = await testPicture(tester);
    await pumpApp(tester, now: () => now, picture: picture);
    expect(find.text('0-day Streak'), findsOneWidget);
    expect(find.text('Next Puzzle in 14:00:00'), findsOneWidget);

    await tester.tap(find.widgetWithText(RaisedButton, 'Play'));
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, startDailyGame(now).board.tiles);
    await solve(tester);
    await tester.tap(find.text('Back to Daily'));
    await tester.pumpAndSettle();
    expect(find.text('1-day Streak'), findsOneWidget);
    expect(find.text('Freezes: 0'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('1-day Streak'), findsOneWidget);
    expect(find.widgetWithText(RaisedButton, 'Play'), findsNothing);
    await tester.tap(find.text('See result'));
    await tester.pumpAndSettle();
    expect(find.text('Solved today'), findsOneWidget);
  });

  testWidgets('a Daily Game solved past midnight extends the Streak without '
      'using a freeze', (tester) async {
    final files = FakeFileStore();
    // A Sunday.
    var now = DateTime(2026, 12, 13, 10);
    final picture = await testPicture(tester);
    await pumpApp(tester, files: files, now: () => now, picture: picture);
    await openDaily(tester);
    await playDaily(tester, 'Play');
    await solve(tester);

    now = DateTime(2026, 12, 14, 23, 59);
    await pumpApp(tester, files: files, now: () => now, picture: picture);
    await openDaily(tester);
    expect(find.text('1-day Streak'), findsOneWidget);
    expect(find.text('Freezes: 1'), findsOneWidget);
    await playDaily(tester, 'Play');
    await slideOnce(tester);

    now = DateTime(2026, 12, 15, 0, 1);
    await solve(tester);
    await tester.tap(find.text('Back to Daily'));
    await tester.pumpAndSettle();
    expect(find.text('2-day Streak'), findsOneWidget);
    expect(find.text('Freezes: 1'), findsOneWidget);
  });

  test('formatElapsed shows minutes and two-digit seconds', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 75)), '1:15');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
  });
}
