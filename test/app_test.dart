import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/core/config.dart';
import 'package:tile_toy/core/widgets/app_card.dart';
import 'package:tile_toy/core/widgets/art_icon.dart';
import 'package:tile_toy/core/widgets/raised_button.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/progress/settings.dart';
import 'package:tile_toy/l10n/app_localizations.dart';
import 'package:tile_toy/features/board/board_view.dart';
import 'package:tile_toy/features/shell/shell_style.dart';
import 'package:tile_toy/features/shell/shell_picker.dart';
import 'package:tile_toy/features/shell/toy_shell.dart';
import 'package:tile_toy/features/game/game_controller.dart';
import 'package:tile_toy/features/journey/journey_screen.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/features/photo_import/crop_screen.dart';
import 'package:tile_toy/features/photo_import/photo_source.dart';
import 'package:tile_toy/core/widgets/star_row.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'fake_analytics_service.dart';
import 'fake_feedback.dart';
import 'fake_file_store.dart';
import 'fake_images.dart';
import 'fake_photo_store.dart';
import 'fake_ad_platform.dart';
import 'fake_store.dart';
import 'fake_legal_loader.dart';

/// Gives [photo], acts as if the player cancelled when it is null, or fails
/// with [problem].
class FakePhotoSource implements PhotoSource {
  FakePhotoSource({this.photo, this.problem});

  final ui.Image? photo;
  final PhotoProblem? problem;

  Future<ui.Image?> _give() async {
    if (problem case final problem?) throw PhotoImportException(problem);
    return photo;
  }

  @override
  Future<ui.Image?> pickFromGallery() => _give();

  @override
  Future<ui.Image?> takePhoto() => _give();
}

void main() {
  late final List<Stage> stages;
  late final List<Level> stage1;
  setUpAll(() async {
    stages = await loadStages((asset) async => File(asset).readAsStringSync());
    stage1 = stages.first.levels;
  });

  // Unless a test gives one, the picture never arrives; tiles then show
  // numbers and a solved Game stays on the Game screen.
  Future<void> pumpApp(
    WidgetTester tester, {
    FakeFileStore? files,
    DateTime Function() now = DateTime.now,
    ui.Image? picture,
    List<Stage>? journey,
    PhotoSource? photos,
    FakePhotoStore? photoStore,
    FakeImages? images,
    FakeAudioService? audio,
    FakeHapticService? haptics,
    // A phone in portrait.
    Size size = const Size(390, 844),
    bool firstGameDone = true,
    Duration stuckAfter = AppConfig.stuckAfter,
    // With one, consent is given and rewarded ads load.
    FakeAdPlatform? adPlatform,
    FakeAnalyticsService? analytics,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final save = await FileSaveService.load(
      files ?? FakeFileStore(),
      now: now,
      analytics: analytics ?? FakeAnalyticsService(),
    );
    if (firstGameDone) await save.finishFirstGame();
    final ads = fakeAds(save, adPlatform);
    if (adPlatform != null) await ads.start();
    await tester.pumpWidget(
      TileToyApp(
        // A new key each time: a new launch of the app.
        key: UniqueKey(),
        save: save,
        router: buildRouter(
          picture: picture == null
              ? Completer<ui.Image>().future
              : Future.value(picture),
          images: images ?? FakeImages(picture),
          feedback: fakeFeedback(save, audio: audio, haptics: haptics),
          save: save,
          fullVersion: fakeFullVersion(save),
          ads: ads,
          analytics: analytics ?? FakeAnalyticsService(),
          photoStore: photoStore ?? FakePhotoStore(),
          legal: offlineLegalLoader(),
          stages: journey ?? stages,
          // In the app the solver runs in an isolate, which a widget test
          // cannot wait for.
          solveHint: (board) async => solveForHint(board),
          stuckAfter: stuckAfter,
          now: now,
          photos: photos ?? FakePhotoSource(),
        ),
      ),
    );
    // The hand of the First Game taps forever, so it never settles.
    firstGameDone ? await tester.pumpAndSettle() : await tester.pump();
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
    ).firstWhere((i) => view.board.canSlide(i));
    expect(view.onSlide(cell), isTrue);
    await tester.pump();
  }

  Future<void> leaveThroughPauseMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
  }

  Future<ui.Image> testPicture(WidgetTester tester) async =>
      (await tester.runAsync(() => createTestImage(width: 9, height: 9)))!;

  Future<void> restartThroughPauseMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Pause'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restart'));
    await tester.pumpAndSettle();
  }

  const previewTip = 'Tap the picture to see it large.';

  Future<void> openPreview(WidgetTester tester) async {
    await tester.tap(find.bySemanticsLabel('Preview picture. Tap to enlarge.'));
    await tester.pumpAndSettle();
  }

  testWidgets('tapping the preview enlarges it until Close, the backdrop or '
      'Back closes it', (tester) async {
    await pumpApp(tester, picture: await testPicture(tester));
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    final enlarged = find.bySemanticsLabel('Preview picture, enlarged');
    expect(enlarged, findsNothing);

    await openPreview(tester);
    expect(enlarged, findsOneWidget);
    expect(
      tester.getSize(enlarged).width,
      greaterThan(tester.view.physicalSize.width * 0.8),
    );
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(enlarged, findsNothing);

    await openPreview(tester);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(enlarged, findsNothing);

    await openPreview(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(enlarged, findsNothing);
    expect(find.byType(BoardView), findsOneWidget);
    await leaveThroughPauseMenu(tester);
  });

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

  testWidgets('the toy on Home shows the unfinished Game as it was left', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(boardView(tester).board.tiles, BoardState.solved(4).tiles);

    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await slideOnce(tester);
    final tiles = List.of(boardView(tester).board.tiles);
    await leaveThroughPauseMenu(tester);

    expect(boardView(tester).board.tiles, tiles);
    expect(tester.widget<ToyShell>(find.byType(ToyShell)).size, 3);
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
    ).firstWhere((i) => view.board.canSlide(i));
    expect(view.onSlide(cell), isTrue);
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

  // Level 1 of Stage 1 solved, and the Daily Puzzle of Dec 14.
  final toyBoxDay = DateTime(2026, 12, 14, 10);
  Future<FakeFileStore> toyBoxFiles() async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files, now: () => toyBoxDay);
    await save.recordLevel(
      stage1.first.id,
      stars: 1,
      moves: stage1.first.par,
      time: Duration.zero,
    );
    await save.recordDaily(
      '2026-12-14',
      moves: 80,
      time: const Duration(seconds: 90),
    );
    return files;
  }

  Future<void> openToyBox(WidgetTester tester) async {
    await tester.tap(find.text('Toy Box'));
    await tester.pumpAndSettle();
  }

  testWidgets('the Toy Box shows how much of each album is solved, and the '
      'shells', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, files: await toyBoxFiles(), now: () => toyBoxDay);
    await openToyBox(tester);
    expect(find.bySemanticsLabel('Animals, 1 of 8 solved'), findsOneWidget);
    expect(find.text('1 / 8'), findsOneWidget);
    expect(find.bySemanticsLabel('Food, 0 of 8 solved'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Shell'), 300);
    expect(find.bySemanticsLabel('Daily, 1 of 30 solved'), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) => w is ArtIcon && w.art == Art.lock),
      findsNWidgets(5),
    );
    semantics.dispose();
  });

  final imageLabel = RegExp(r'^Image \d+, ');

  testWidgets('an album shows solved images apart from the others', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpApp(tester, files: await toyBoxFiles(), now: () => toyBoxDay);
    await openToyBox(tester);
    await tester.tap(find.bySemanticsLabel('Animals, 1 of 8 solved'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(imageLabel), findsNWidgets(8));
    expect(find.bySemanticsLabel('Image 1, solved'), findsOneWidget);
    expect(find.bySemanticsLabel('Image 2, not solved yet'), findsOneWidget);
    expect(find.bySemanticsLabel('Image 8, not solved yet'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Albums'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('an album that does not exist goes back to the Toy Box', (
    tester,
  ) async {
    await pumpApp(tester);
    await openToyBox(tester);
    GoRouter.of(tester.element(find.text('Albums'))).go('/toy-box/nope');
    await tester.pumpAndSettle();
    expect(find.text('Albums'), findsOneWidget);
  });

  testWidgets('the Toy Box lists albums in more columns on a tablet', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<bool> sameRow(Size size) async {
      await pumpApp(tester, size: size);
      await openToyBox(tester);
      return tester
              .getTopLeft(find.bySemanticsLabel('Animals, 0 of 8 solved'))
              .dy ==
          tester.getTopLeft(find.bySemanticsLabel('Food, 0 of 8 solved')).dy;
    }

    expect(await sameRow(const Size(390, 844)), isFalse);
    expect(await sameRow(const Size(1024, 768)), isTrue);
    semantics.dispose();
  });

  testWidgets('an album has more columns on a tablet in landscape', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    Future<int> columns(Size size) async {
      await pumpApp(tester, size: size);
      await openToyBox(tester);
      await tester.tap(find.bySemanticsLabel('Animals, 0 of 8 solved'));
      await tester.pumpAndSettle();
      final tiles = find.bySemanticsLabel(imageLabel);
      final top = tester.getTopLeft(tiles.first).dy;
      return [for (var i = 0; i < 8; i++) tester.getTopLeft(tiles.at(i)).dy]
          .where((y) => y == top)
          .length;
    }

    final phone = await columns(const Size(390, 844));
    final tablet = await columns(const Size(1024, 768));
    expect(phone, 3);
    expect(tablet, greaterThan(phone));
    semantics.dispose();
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

  String? selectedLanguage(WidgetTester tester) => tester
      .widget<RadioGroup<String>>(find.byType(RadioGroup<String>))
      .groupValue;

  testWidgets('the Privacy Policy and Terms of Use open inside the app, '
      'and link to each other and their translations', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('Privacy Policy'), 100);
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.text('Tile Toy Privacy Policy'), findsOneWidget);
    expect(find.text('1. Who we are'), findsOneWidget);

    await tester.tapOnText(find.textRange.ofSubstring('Tiếng Việt'));
    await tester.pumpAndSettle();
    expect(find.text('Chính sách quyền riêng tư của Tile Toy'), findsOneWidget);

    final seeAlso = find.textContaining('Xem thêm', findRichText: true);
    await tester.ensureVisible(seeAlso);
    await tester.pumpAndSettle();
    await tester.tapOnText(
      find.textRange
          .ofSubstring('Điều khoản sử dụng', skipOffstage: false)
          .last,
    );
    await tester.pumpAndSettle();
    expect(find.text('Điều khoản sử dụng Tile Toy'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Shell scratches'), findsOneWidget);
  });

  testWidgets('Settings shows one Language row with the current choice, '
      'which opens a screen listing every supported language', (tester) async {
    await pumpApp(tester);
    await openSettings(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.byType(RadioListTile<String>), findsNothing);
    expect(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Language'),
        matching: find.text('Device language'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Language'));
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    final rows = tester
        .widgetList<RadioListTile<String>>(find.byType(RadioListTile<String>))
        .toList();
    expect(rows.length, AppLocalizations.supportedLocales.length + 1);
    expect(rows.first.value, Settings.deviceLanguage);
    expect(selectedLanguage(tester), Settings.deviceLanguage);
    expect(find.text('Device language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Tiếng Việt'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Shell scratches'), findsOneWidget);
  });

  testWidgets('the chosen language replaces the device language and is '
      'remembered', (tester) async {
    final files = FakeFileStore();
    await pumpApp(tester, files: files);
    await openSettings(tester);
    await tester.ensureVisible(find.text('Language'));
    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tiếng Việt'));
    await tester.pumpAndSettle();
    expect(find.text('Ngôn ngữ thiết bị'), findsOneWidget);
    expect(selectedLanguage(tester), 'vi');

    await pumpApp(tester, files: files);
    expect(find.text('Chơi nhanh'), findsOneWidget);
    await tester.tap(find.byTooltip('Cài đặt'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Ngôn ngữ'));
    await tester.tap(find.text('Ngôn ngữ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ngôn ngữ thiết bị'));
    await tester.pumpAndSettle();
    expect(find.text('Device language'), findsOneWidget);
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
      expect(view.board.canSlide(view.hintCell!), isTrue);
      // No second Hint while one is running.
      expect(hintButton(tester, left - 1).onPressed, isNull);

      // Any other Slide ends the Hint.
      final other = List.generate(
        9,
        (i) => i,
      ).firstWhere((i) => i != view.hintCell && view.board.canSlide(i));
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
      expect(view.board.canSlide(view.hintCell!), isTrue);
      expect(hintButton(tester, 2).onPressed, isNull);

      // The blink never settles, so end the Hint before leaving.
      final other = List.generate(
        view.board.tiles.length,
        (i) => i,
      ).firstWhere((i) => i != view.hintCell && view.board.canSlide(i));
      view.onSlide(other);
      await tester.pump();
      await leaveThroughPauseMenu(tester);
    });
  }

  group('tips', () {
    const fiveByFive = 'Tip: solve the bottom row and the left column first.';
    const stuck = 'Stuck? Try the Hint button.';

    testWidgets('the preview tip shows in each Game until the preview is '
        'first opened, and closes on the first Slide', (tester) async {
      final files = FakeFileStore();
      await pumpApp(tester, files: files, picture: await testPicture(tester));
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      expect(find.text(previewTip), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text(previewTip),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await slideOnce(tester);
      expect(find.text(previewTip), findsNothing);

      await restartThroughPauseMenu(tester);
      expect(find.text(previewTip), findsOneWidget);
      await openPreview(tester);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      expect(find.text(previewTip), findsNothing);
      expect((await FileSaveService.load(files)).previewOpened, isTrue);

      await restartThroughPauseMenu(tester);
      expect(find.text(previewTip), findsNothing);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('the 5x5 tip shows on a 5x5 only and closes on the first '
        'Slide', (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('4x4'));
      await tester.pumpAndSettle();
      expect(find.text(fiveByFive), findsNothing);
      await leaveThroughPauseMenu(tester);

      await pumpApp(tester, picture: await testPicture(tester));
      await tester.tap(find.text('5x5'));
      await tester.pumpAndSettle();
      expect(find.text(fiveByFive), findsOneWidget);
      expect(find.text(previewTip), findsNothing);
      // It never takes a tap: the board still answers under it.
      expect(
        find.ancestor(
          of: find.text(fiveByFive),
          matching: find.byType(IgnorePointer),
        ),
        findsWidgets,
      );
      await slideOnce(tester);
      expect(find.text(fiveByFive), findsNothing);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('the 5x5 tip is remembered, even when the 5x5 is left '
        'without a Slide', (tester) async {
      final files = FakeFileStore();
      await pumpApp(tester, files: files);
      await tester.tap(find.text('5x5'));
      await tester.pumpAndSettle();
      expect(find.text(fiveByFive), findsOneWidget);
      await leaveThroughPauseMenu(tester);

      await pumpApp(tester, files: files);
      await tester.tap(find.text('5x5'));
      await tester.pumpAndSettle();
      expect(find.text(fiveByFive), findsNothing);
      await leaveThroughPauseMenu(tester);
    });

    Future<void> playStuck(WidgetTester tester) async {
      await slideOnce(tester);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('a stuck Game is told to try the Hint button until the next '
        'Slide, once', (tester) async {
      await pumpApp(tester, stuckAfter: const Duration(milliseconds: 100));
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      expect(find.text(stuck), findsNothing);

      await playStuck(tester);
      expect(find.text(stuck), findsOneWidget);
      await slideOnce(tester);
      expect(find.text(stuck), findsNothing);

      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 200)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(stuck), findsNothing);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('no stuck tip when no Hint is left', (tester) async {
      final files = FakeFileStore();
      final seed = await FileSaveService.load(files);
      for (var n = 0; n < AppConfig.freeHintsPerDay; n++) {
        await seed.useHint();
      }
      await pumpApp(
        tester,
        files: files,
        stuckAfter: const Duration(milliseconds: 100),
      );
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      await playStuck(tester);
      expect(find.text(stuck), findsNothing);
      await leaveThroughPauseMenu(tester);
    });
  });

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
        ).firstWhere((i) => view.board.canSlide(i)),
      );
    }
    for (final cell in solveRowByRow(view.board)!) {
      view.onSlide(cell);
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Where cell [index] of the board on screen is.
  Offset cellCenter(WidgetTester tester, int index) {
    final size = boardView(tester).board.size;
    final rect = tester.getRect(find.byType(BoardView));
    final cell = math.min(rect.width / size, rect.height / (size + 1));
    final side = cell * size;
    return Offset(
      rect.center.dx - side / 2 + (index % size + 0.5) * cell,
      rect.bottom - side + (index ~/ size + 0.5) * cell,
    );
  }

  Future<(FakeAudioService, FakeHapticService)> playFirstLevel(
    WidgetTester tester,
  ) async {
    final audio = FakeAudioService();
    final haptics = FakeHapticService();
    await pumpApp(tester, audio: audio, haptics: haptics);
    await openJourney(tester);
    await openLevel(tester, 1);
    return (audio, haptics);
  }

  testWidgets('a Slide, a tile that cannot move and a bounce each have their '
      'own sound and vibration', (tester) async {
    final (audio, haptics) = await playFirstLevel(tester);
    final board = boardView(tester).board;
    final cells = List.generate(board.tiles.length, (i) => i);

    final stuck = cells.firstWhere(
      (i) => i != board.blankIndex && !board.canSlide(i),
    );
    await tester.tapAt(cellCenter(tester, stuck));
    await tester.pumpAndSettle();
    expect(audio.calls, ['stuck']);
    expect(haptics.calls, ['medium']);

    final movable = cells.firstWhere((i) => board.canSlide(i));
    final toward =
        cellCenter(tester, board.blankIndex) - cellCenter(tester, movable);
    await tester.timedDragFrom(
      cellCenter(tester, movable),
      toward / toward.distance * 45,
      const Duration(milliseconds: 500),
    );
    await tester.pumpAndSettle();
    expect(audio.calls, ['stuck', 'clack']);
    expect(haptics.calls, ['medium', 'medium']);

    await tester.tapAt(cellCenter(tester, movable));
    await tester.pumpAndSettle();
    expect(audio.calls, ['stuck', 'clack', 'click']);
    expect(haptics.calls, ['medium', 'medium', 'light']);
  });

  group('First Game', () {
    final findHand = find.byWidgetPredicate(
      (w) => w is ArtIcon && w.art == Art.hand && w.tint == null,
    );

    Matrix4 handTransform(WidgetTester tester) => tester
        .widget<Transform>(
          find.ancestor(of: findHand, matching: find.byType(Transform)).first,
        )
        .transform;

    testWidgets(
      'the first launch opens it, with the Pointer on an optimal Slide, '
      'a tip, no Hint and no way Home',
      (tester) async {
        final files = FakeFileStore();
        await pumpApp(
          tester,
          files: files,
          picture: await testPicture(tester),
          firstGameDone: false,
        );
        final save = await FileSaveService.load(files);

        expect(find.text('Toy Box'), findsNothing);
        final view = boardView(tester);
        expect(view.board.tiles, startFirstGame().board.tiles);
        expect(view.pointerCell, solveOptimal(view.board)!.first);
        expect(findHand, findsOneWidget);
        expect(
          find.text('Tap the tile the hand points at to slide it.'),
          findsOneWidget,
        );
        expect(find.textContaining('Hint'), findsNothing);
        expect(find.text(previewTip), findsNothing);

        await tester.tap(find.byTooltip('Pause'));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('Resume'), findsOneWidget);
        expect(find.text('Home'), findsNothing);
        await tester.tap(find.text('Resume'));
        await tester.pump(const Duration(seconds: 1));

        view.onSlide(view.pointerCell!);
        await tester.pump(const Duration(seconds: 1));
        expect(
          find.text('Tap the tile the hand points at to slide it.'),
          findsNothing,
        );
        // Nothing is kept: an app kill starts it over.
        expect(save.latestUnfinished, isNull);
        expect((await FileSaveService.load(files)).latestUnfinished, isNull);
      },
    );

    testWidgets('winning it leads Home only, and it never shows again', (
      tester,
    ) async {
      final files = FakeFileStore();
      await pumpApp(
        tester,
        files: files,
        picture: await testPicture(tester),
        firstGameDone: false,
      );
      for (var n = 0; n < 6; n++) {
        final view = boardView(tester);
        view.onSlide(view.pointerCell!);
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(boardView(tester).board.isSolved, isTrue);
      expect((await FileSaveService.load(files)).firstGameDone, isTrue);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.text('Solved!'), findsOneWidget);
      expect(find.text('Play again'), findsNothing);
      expect(find.byType(StarRow), findsNothing);
      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.text('Toy Box'), findsOneWidget);

      await pumpApp(tester, files: files, firstGameDone: false);
      expect(find.byType(BoardView), findsOneWidget);
      expect(find.text('Toy Box'), findsOneWidget);
      expect(findHand, findsNothing);
    });

    testWidgets('the Pointer taps, and stands still with reduced motion', (
      tester,
    ) async {
      await pumpApp(tester, firstGameDone: false);
      final before = handTransform(tester).clone();
      await tester.pump(AppMotion.pointerTap ~/ 4);
      expect(handTransform(tester), isNot(before));

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pump();
      final still = handTransform(tester).clone();
      await tester.pump(AppMotion.pointerTap ~/ 4);
      expect(handTransform(tester), still);
    });
  });

  testWidgets('winning snaps once the Parked tile is home', (tester) async {
    final (audio, haptics) = await playFirstLevel(tester);
    final view = boardView(tester);
    final moves = solveRowByRow(view.board)!;
    for (final cell in moves.take(moves.length - 1)) {
      view.onSlide(cell);
      await tester.pump();
    }
    audio.calls.clear();
    haptics.calls.clear();
    view.onSlide(moves.last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(audio.calls, ['click']);
    await tester.pump(const Duration(milliseconds: 100));
    expect(audio.calls, ['click', 'snap']);
    expect(haptics.calls, ['light', 'winPattern']);
  });

  testWidgets('winning snaps at once with reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final (audio, _) = await playFirstLevel(tester);
    final view = boardView(tester);
    final moves = solveRowByRow(view.board)!;
    for (final cell in moves) {
      view.onSlide(cell);
      await tester.pump();
    }
    await tester.pump(const Duration(milliseconds: 1));
    expect(audio.calls.last, 'snap');
  });

  testWidgets('the chosen shell is used on Home, Game and Results', (
    tester,
  ) async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.unlockShell(ShellStyle.dots);
    await save.saveSettings(
      save.settings.copyWith(shellStyle: ShellStyle.dots),
    );
    await pumpApp(tester, files: files, picture: await testPicture(tester));
    ShellStyle shown() => tester.widget<ToyShell>(find.byType(ToyShell)).style;
    expect(shown(), ShellStyle.dots);

    await openJourney(tester);
    await openLevel(tester, 1);
    expect(shown(), ShellStyle.dots);
    await solve(tester);
    expect(find.text('Solved!'), findsOneWidget);
    expect(shown(), ShellStyle.dots);
  });

  testWidgets('choosing a shell in Settings changes the toy on Home', (
    tester,
  ) async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.unlockShell(ShellStyle.stripes);
    await pumpApp(tester, files: files);
    await openSettings(tester);

    await tester.tap(find.text('Stripes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ToyShell>(find.byType(ToyShell)).style,
      ShellStyle.stripes,
    );
  });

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

  /// A save where every Level of the first [count] Stages has [stars].
  Future<FakeFileStore> filesWithStages(int count, {int stars = 1}) async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    for (final stage in stages.take(count)) {
      for (final level in stage.levels) {
        await save.recordLevel(
          level.id,
          stars: stars,
          moves: level.par,
          time: Duration.zero,
        );
      }
    }
    return files;
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) =>
      tester.scrollUntilVisible(finder, 300);

  testWidgets('Stages 2 and 3 show locked, with their unlock conditions and '
      'progress', (tester) async {
    await pumpApp(tester);
    await openJourney(tester);

    await scrollTo(tester, find.text('Stage 2 · 4x4'));
    await scrollTo(tester, find.text('Finish Stage 1 · 0 of 20 Levels'));
    final firstOfStage2 = find.byKey(ValueKey(stages[1].levels.first.id));
    await scrollTo(tester, firstOfStage2);
    expect(tester.widget<LevelTile>(firstOfStage2).locked, isTrue);
    await tester.tap(firstOfStage2);
    await tester.pumpAndSettle();
    expect(find.byType(BoardView), findsNothing);

    await scrollTo(tester, find.text('Stage 3 · 5x5'));
    await scrollTo(tester, find.text('Finish Stage 2 · 0 of 30 Levels'));
    await scrollTo(tester, find.text('Earn 90 stars · 0 of 90'));
    final lastOfStage3 = find.byKey(ValueKey(stages[2].levels.last.id));
    await scrollTo(tester, lastOfStage3);
    expect(tester.widget<LevelTile>(lastOfStage3).locked, isTrue);
  });

  testWidgets('finishing Stage 1 opens Stage 2; Stage 3 still waits for '
      'Stage 2 and 90 stars', (tester) async {
    await pumpApp(tester, files: await filesWithStages(1, stars: 2));
    await openJourney(tester);

    await scrollTo(tester, find.text('Stage 3 · 5x5'));
    expect(find.textContaining('Finish Stage 1'), findsNothing);
    await scrollTo(tester, find.text('Finish Stage 2 · 0 of 30 Levels'));
    await scrollTo(tester, find.text('Earn 90 stars · 40 of 90'));

    final firstOfStage2 = find.byKey(ValueKey(stages[1].levels.first.id));
    await tester.scrollUntilVisible(firstOfStage2, -300);
    expect(tester.widget<LevelTile>(firstOfStage2).locked, isFalse);
    await tester.tap(firstOfStage2);
    await tester.pumpAndSettle();
    expect(
      boardView(tester).board.tiles,
      stages[1].levels.first.start().board.tiles,
    );
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('Stage 3 opens once Stage 2 is finished with 90 stars', (
    tester,
  ) async {
    await pumpApp(tester, files: await filesWithStages(2, stars: 2));
    await openJourney(tester);
    final firstOfStage3 = find.byKey(ValueKey(stages[2].levels.first.id));
    await scrollTo(tester, firstOfStage3);
    expect(find.textContaining('Earn 90 stars'), findsNothing);
    expect(tester.widget<LevelTile>(firstOfStage3).locked, isFalse);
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
    await pumpApp(
      tester,
      picture: await testPicture(tester),
      journey: [Stage(number: 1, levels: stage1.take(1).toList())],
    );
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
    expect(find.byKey(ValueKey(stage1.last.id)), findsOneWidget);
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

  testWidgets('a Level and the Daily Puzzle ask for their own picture', (
    tester,
  ) async {
    final images = FakeImages();
    // 2026-12-14 is the 12th day of the Daily pool.
    final now = DateTime(2026, 12, 14, 10);
    await pumpApp(tester, now: () => now, images: images);
    await openJourney(tester);
    expect(images.thumbIds, contains(stage1.first.imageId));
    await openLevel(tester, 1);
    expect(images.fullIds, [stage1.first.imageId]);
    await leaveThroughPauseMenu(tester);

    images.fullIds.clear();
    await openDaily(tester);
    expect(images.thumbIds, isNot(contains('daily_12')));
    await playDaily(tester, 'Play');
    expect(images.fullIds, ['daily_12']);
  });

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

  Future<ui.Image> testPhoto(
    WidgetTester tester,
    int width,
    int height,
  ) async => (await tester.runAsync(
    () => createTestImage(width: width, height: height),
  ))!;

  Future<void> openPhotos(WidgetTester tester) async {
    await tester.tap(find.text('Photos'));
    await tester.pumpAndSettle();
  }

  /// Opens Add photo on the Photos tab and chooses [source] in its sheet.
  Future<void> addPhoto(
    WidgetTester tester, {
    String source = 'Pick a photo',
  }) async {
    await tester.tap(find.text('Add photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(source));
    await tester.pumpAndSettle();
  }

  RaisedButton addPhotoButton(WidgetTester tester) => tester.widget(
    find.ancestor(
      of: find.text('Add photo'),
      matching: find.byType(RaisedButton),
    ),
  );

  testWidgets('a picked photo is cropped to a square, scaled down, and '
      'played at the chosen board size', (tester) async {
    await pumpApp(
      tester,
      photos: FakePhotoSource(photo: await testPhoto(tester, 3000, 2000)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    expect(find.byType(CropScreen), findsOneWidget);
    // The tab bar is hidden while cropping.
    expect(find.text('Toy Box'), findsNothing);

    await tester.tap(find.text('4x4'));
    await tester.pumpAndSettle();
    final view = boardView(tester);
    expect(view.board.tiles, hasLength(16));
    expect((view.image!.width, view.image!.height), (1024, 1024));
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('a Photo is kept in My Collection, and its unfinished Game '
      'continues from Home after an app kill', (tester) async {
    final files = FakeFileStore();
    final store = FakePhotoStore();
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('4x4'));
    await tester.pumpAndSettle();
    expect(store.photos, hasLength(1));
    final photo = store.photos.values.single;
    await slideOnce(tester);
    final tiles = boardView(tester).board.tiles;
    await leaveThroughPauseMenu(tester);

    await pumpApp(tester, files: files, photoStore: store);
    // The toy on Home shows it on the Photo too.
    expect(boardView(tester).board.tiles, tiles);
    expect(boardView(tester).image, same(photo));
    await tester.tap(find.text('Continue').last);
    await tester.pumpAndSettle();
    expect(boardView(tester).board.tiles, tiles);
    expect(boardView(tester).image, same(photo));

    await leaveThroughPauseMenu(tester);
    await openPhotos(tester);
    expect(find.bySemanticsLabel('Photo 1'), findsOneWidget);
  });

  testWidgets('one new Photo a day: Add photo waits for the next calendar '
      'date', (tester) async {
    final files = FakeFileStore();
    final store = FakePhotoStore();
    var now = DateTime(2026, 12, 13, 9);
    final source = FakePhotoSource(photo: await testPhoto(tester, 90, 90));
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      now: () => now,
      photos: source,
    );
    await openPhotos(tester);
    expect(addPhotoButton(tester).onPressed, isNotNull);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await leaveThroughPauseMenu(tester);
    await openPhotos(tester);
    expect(addPhotoButton(tester).onPressed, isNull);
    expect(find.text('You can add a new photo tomorrow.'), findsOneWidget);

    now = DateTime(2026, 12, 14, 0, 1);
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      now: () => now,
      photos: source,
    );
    await openPhotos(tester);
    expect(addPhotoButton(tester).onPressed, isNotNull);
  });

  testWidgets('a Photo keeps its best Moves and time per board size, and '
      'Remove asks first, then deletes its file and records', (tester) async {
    final files = FakeFileStore();
    final store = FakePhotoStore();
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await solve(tester);
    final moves = (tester.widget<Counter>(find.byType(Counter).first)).value;
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    await openPhotos(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();
    // The tab bar stays on the Photo screen.
    expect(find.text('Toy Box'), findsOneWidget);
    expect(find.byType(ShellPicker), findsOneWidget);
    expect(find.textContaining('Best: $moves Moves'), findsOneWidget);
    expect(find.text('—'), findsNWidgets(2));

    await tester.ensureVisible(find.text('Remove photo'));
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.photos, hasLength(1));

    await tester.ensureVisible(find.text('Remove photo'));
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(store.photos, isEmpty);
    expect(find.bySemanticsLabel('Photo 1'), findsNothing);
    expect(find.text('Add photo'), findsOneWidget);
  });

  testWidgets('removing a Photo removes its unfinished Game', (tester) async {
    await pumpApp(
      tester,
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await slideOnce(tester);
    await leaveThroughPauseMenu(tester);
    expect(find.text('Continue'), findsWidgets);

    await openPhotos(tester);
    await tester.tap(find.bySemanticsLabel('Photo 1'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Remove photo'));
    await tester.tap(find.text('Remove photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsNothing);
  });

  testWidgets('a new Photo that cannot be saved keeps the unfinished Game '
      'of another Photo', (tester) async {
    final files = FakeFileStore();
    final store = FakePhotoStore();
    var now = DateTime(2026, 12, 13, 9);
    final source = FakePhotoSource(photo: await testPhoto(tester, 90, 90));
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      now: () => now,
      photos: source,
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await slideOnce(tester);
    await leaveThroughPauseMenu(tester);

    now = DateTime(2026, 12, 14, 9);
    store.failWrites = true;
    await pumpApp(
      tester,
      files: files,
      photoStore: store,
      now: () => now,
      // The crop screen disposed the first photo.
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Game'));
    await tester.pumpAndSettle();
    expect(find.text('The photo could not be saved.'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsWidgets);
  });

  testWidgets('a Photo that cannot be saved stays on the crop screen and '
      'says so', (tester) async {
    await pumpApp(
      tester,
      photoStore: FakePhotoStore()..failWrites = true,
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    expect(find.byType(CropScreen), findsOneWidget);
    expect(find.text('The photo could not be saved.'), findsOneWidget);
  });

  testWidgets('a photo taken with the camera goes to the crop screen '
      'too', (tester) async {
    await pumpApp(
      tester,
      photos: FakePhotoSource(photo: await testPhoto(tester, 300, 400)),
    );
    await openPhotos(tester);
    await addPhoto(tester, source: 'Take a photo');
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    // Smaller than 1024 px: kept as it is, not scaled up.
    expect(boardView(tester).image!.width, 300);
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('dragging and pinching on the crop screen choose the square '
      'that is played', (tester) async {
    final photo = await testPhoto(tester, 400, 300);
    await pumpApp(tester, photos: FakePhotoSource(photo: photo));
    await openPhotos(tester);
    await addPhoto(tester);

    // Pinch out to twice the size around the middle of the photo.
    final center = tester.getCenter(find.byType(CustomPaint).last);
    final one = await tester.startGesture(center - const Offset(40, 0));
    final two = await tester.startGesture(center + const Offset(40, 0));
    await tester.pump();
    await one.moveBy(const Offset(-40, 0));
    await two.moveBy(const Offset(40, 0));
    await tester.pump();
    await one.up();
    await two.up();
    await tester.pumpAndSettle();

    await tester.tap(find.text('5x5'));
    await tester.pumpAndSettle();
    // Half of the 300 px short side, give or take touch slop.
    expect(boardView(tester).image!.width, inInclusiveRange(140, 200));
    expect(boardView(tester).board.tiles, hasLength(25));
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('cancelling the picker or the crop screen returns to the '
      'Photos tab', (tester) async {
    await pumpApp(tester);
    await openPhotos(tester);
    await addPhoto(tester);
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.byType(CropScreen), findsNothing);

    await pumpApp(
      tester,
      photos: FakePhotoSource(photo: await testPhoto(tester, 40, 40)),
    );
    await openPhotos(tester);
    await addPhoto(tester, source: 'Take a photo');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(CropScreen), findsNothing);
    expect(find.text('Add photo'), findsOneWidget);
    expect(find.text('Toy Box'), findsOneWidget);
  });

  testWidgets('a refused camera and an unreadable photo each say so on the '
      'Photos tab', (tester) async {
    await pumpApp(
      tester,
      photos: FakePhotoSource(problem: PhotoProblem.cameraUnavailable),
    );
    await openPhotos(tester);
    await addPhoto(tester, source: 'Take a photo');
    expect(find.text('The camera is not available.'), findsOneWidget);
    expect(find.byType(CropScreen), findsNothing);

    await pumpApp(
      tester,
      photos: FakePhotoSource(problem: PhotoProblem.unreadable),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    expect(find.text('This photo could not be opened.'), findsOneWidget);
  });

  testWidgets('Results for a Game on a Photo offers Play again on the same '
      'Photo from a new seed', (tester) async {
    await pumpApp(
      tester,
      photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    await tester.tap(find.text('3x3'));
    await tester.pumpAndSettle();
    final photo = boardView(tester).image;
    final seed = boardView(tester).jitterSeed;
    await solve(tester);

    expect(find.text('Solved!'), findsOneWidget);
    expect(find.byType(StarRow), findsNothing);
    expect(find.text('Next'), findsNothing);
    await tester.tap(find.text('Play again'));
    await tester.pumpAndSettle();
    expect(boardView(tester).image, same(photo));
    expect(boardView(tester).board.tiles, hasLength(9));
    expect(boardView(tester).jitterSeed, isNot(seed));
    await leaveThroughPauseMenu(tester);
  });

  testWidgets('the crop screen works on a tablet in landscape', (tester) async {
    await pumpApp(
      tester,
      size: const Size(1280, 800),
      photos: FakePhotoSource(photo: await testPhoto(tester, 400, 300)),
    );
    await openPhotos(tester);
    await addPhoto(tester);
    expect(tester.takeException(), isNull);
    expect(find.byType(CropScreen), findsOneWidget);
    await tester.tap(find.text('4x4'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(boardView(tester).board.tiles, hasLength(16));
    await leaveThroughPauseMenu(tester);
  });

  test('formatElapsed shows minutes and two-digit seconds', () {
    expect(formatElapsed(Duration.zero), '0:00');
    expect(formatElapsed(const Duration(seconds: 75)), '1:15');
    expect(formatElapsed(const Duration(minutes: 12, seconds: 5)), '12:05');
  });

  group('rewarded offers', () {
    Future<FakeFileStore> noHintsLeft() async {
      final files = FakeFileStore();
      final seed = await FileSaveService.load(files);
      for (var n = 0; n < AppConfig.freeHintsPerDay; n++) {
        await seed.useHint();
      }
      return files;
    }

    Future<void> watchAd(WidgetTester tester, String offer) async {
      await tester.tap(find.text(offer));
      await tester.pumpAndSettle();
      expect(find.text('Watch an ad?'), findsOneWidget);
      await tester.tap(find.text('Watch ad'));
      await tester.pumpAndSettle();
    }

    const noReward = 'Ad not finished: no reward.';

    testWidgets('at 0 Hints the Hint button offers an ad for 3 '
        'more', (tester) async {
      final platform = FakeAdPlatform();
      await pumpApp(tester, files: await noHintsLeft(), adPlatform: platform);
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      expect(platform.rewardedShows, 0);

      await tester.tap(find.text('+3 Hints'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(platform.rewardedShows, 0);

      await watchAd(tester, '+3 Hints');
      expect(platform.rewardedShows, 1);
      expect(find.text('You got 3 more Hints.'), findsOneWidget);
      expect(hintButton(tester, 3).onPressed, isNotNull);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('a skipped ad grants nothing and says so', (tester) async {
      final platform = FakeAdPlatform()..watched = false;
      await pumpApp(tester, files: await noHintsLeft(), adPlatform: platform);
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      await watchAd(tester, '+3 Hints');
      expect(find.text(noReward), findsOneWidget);
      expect(find.text('+3 Hints'), findsOneWidget);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('without a loaded ad the Hint button at 0 stays '
        'disabled', (tester) async {
      final platform = FakeAdPlatform()..rewardedFills = false;
      await pumpApp(tester, files: await noHintsLeft(), adPlatform: platform);
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      expect(find.text('+3 Hints'), findsNothing);
      expect(hintButton(tester, 0).onPressed, isNull);
      await leaveThroughPauseMenu(tester);
    });

    testWidgets('at the Photo limit Add photo offers an ad for one more '
        'today', (tester) async {
      final files = FakeFileStore();
      await (await FileSaveService.load(files)).addPhoto('a');
      await pumpApp(tester, files: files, adPlatform: FakeAdPlatform());
      await openPhotos(tester);
      expect(find.text('Add photo'), findsNothing);

      await watchAd(tester, '+1 photo');
      expect(find.text('You can add one more photo today.'), findsOneWidget);
      expect(addPhotoButton(tester).onPressed, isNotNull);
    });

    testWidgets('the Daily tab offers a Streak freeze while fewer than 2 are '
        'held', (tester) async {
      // A Sunday: no freeze comes by itself.
      final now = DateTime(2026, 12, 13, 10);
      // Small enough for the offer to sit beside the chips in the test font.
      tester.platformDispatcher.textScaleFactorTestValue = 0.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpApp(
        tester,
        now: () => now,
        adPlatform: FakeAdPlatform(),
        size: const Size(590, 900),
      );
      await openDaily(tester);
      expect(
        tester.getCenter(find.text('+1 freeze')).dy,
        moreOrLessEquals(
          tester.getCenter(find.text('Freezes: 0')).dy,
          epsilon: 4,
        ),
      );

      await watchAd(tester, '+1 freeze');
      expect(find.text('Freezes: 1'), findsOneWidget);
      expect(find.text('You got a Streak freeze.'), findsOneWidget);
      await watchAd(tester, '+1 freeze');
      expect(find.text('Freezes: 2'), findsOneWidget);
      expect(find.text('+1 freeze'), findsNothing);
    });

    testWidgets('the Daily tab hides the offer without a loaded '
        'ad', (tester) async {
      await pumpApp(
        tester,
        adPlatform: FakeAdPlatform()..rewardedFills = false,
      );
      await openDaily(tester);
      expect(find.text('+1 freeze'), findsNothing);
    });

    testWidgets('going offline takes a loaded offer away', (tester) async {
      final platform = FakeAdPlatform();
      await pumpApp(tester, adPlatform: platform);
      await openDaily(tester);
      expect(find.text('+1 freeze'), findsOneWidget);

      platform.online.value = false;
      await tester.pump();
      expect(find.text('+1 freeze'), findsNothing);
      platform.online.value = true;
      await tester.pump();
      expect(find.text('+1 freeze'), findsOneWidget);
    });

    testWidgets('a failed load is tried again when the tab is '
        'opened', (tester) async {
      final platform = FakeAdPlatform()..rewardedFills = false;
      await pumpApp(tester, adPlatform: platform);
      await openDaily(tester);
      expect(find.text('+1 freeze'), findsNothing);

      platform.rewardedFills = true;
      await openPhotos(tester);
      await openDaily(tester);
      expect(find.text('+1 freeze'), findsOneWidget);
    });

    testWidgets('the Full Version sees the Streak freeze offer '
        'only', (tester) async {
      final files = FakeFileStore();
      final seed = await FileSaveService.load(files);
      await seed.grantFullVersion();
      await seed.addPhoto('a');
      await pumpApp(tester, files: files, adPlatform: FakeAdPlatform());
      await openPhotos(tester);
      expect(find.text('+1 photo'), findsNothing);
      expect(addPhotoButton(tester).onPressed, isNotNull);
      await openDaily(tester);
      expect(find.text('+1 freeze'), findsOneWidget);
    });
  });

  group('analytics events', () {
    late FakeAnalyticsService analytics;

    setUp(() => analytics = FakeAnalyticsService());

    testWidgets('a Level logs its start, then its stars, Hints and Undos '
        'when solved', (tester) async {
      await pumpApp(
        tester,
        analytics: analytics,
        picture: await testPicture(tester),
      );
      await openJourney(tester);
      await openLevel(tester, 1);
      expect(analytics.last('level_start').params, {
        'mode': 'journey',
        'size': 3,
        'level_id': stage1.first.id,
      });

      await tester.tap(find.text('Hint · 3'));
      await tester.pump();
      await tester.pump();
      expect(analytics.last('hint_used').params, {
        'mode': 'journey',
        'size': 3,
        'source': 'free',
      });
      await solve(tester);

      final done = analytics.last('level_complete').params;
      expect(done['mode'], 'journey');
      expect(done['level_id'], stage1.first.id);
      expect(done['stars'], 3);
      expect(done['hints_used'], 1);
      expect(done['undos'], 0);
      expect(analytics.names, ['level_start', 'hint_used', 'level_complete']);
    });

    testWidgets('leaving a Game logs level_quit; a restart quits and starts '
        'again; continuing logs no new start', (tester) async {
      final files = FakeFileStore();
      await pumpApp(tester, files: files, analytics: analytics);
      await tester.tap(find.text('3x3'));
      await tester.pumpAndSettle();
      await slideOnce(tester);
      expect(analytics.names, ['level_start']);

      await tester.tap(find.byTooltip('Pause'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restart'));
      await tester.pumpAndSettle();
      expect(analytics.names, ['level_start', 'level_quit', 'level_start']);
      expect(analytics.events[1].params['moves'], 1);

      await slideOnce(tester);
      await leaveThroughPauseMenu(tester);
      expect(analytics.names.last, 'level_quit');
      expect(analytics.events.last.params, {
        'mode': 'quick_play',
        'size': 3,
        'moves': 1,
        'time_s': 0,
      });

      analytics.events.clear();
      await pumpApp(tester, files: files, analytics: analytics);
      await tester.tap(find.widgetWithText(RaisedButton, 'Continue'));
      await tester.pumpAndSettle();
      expect(analytics.events, isEmpty);
      await leaveThroughPauseMenu(tester);
      expect(analytics.names, ['level_quit']);
    });

    testWidgets('the First Game logs tutorial_complete, and no level '
        'events', (tester) async {
      await pumpApp(
        tester,
        analytics: analytics,
        picture: await testPicture(tester),
        firstGameDone: false,
      );
      for (var n = 0; n < 6; n++) {
        final view = boardView(tester);
        view.onSlide(view.pointerCell!);
        await tester.pump(const Duration(milliseconds: 200));
      }
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(analytics.names, ['tutorial_complete']);
      expect(analytics.last('tutorial_complete').params.keys, ['duration_s']);
    });

    testWidgets('a Daily Puzzle logs daily_complete for the first solve '
        'only', (tester) async {
      final now = DateTime(2026, 12, 14, 10);
      await pumpApp(
        tester,
        analytics: analytics,
        now: () => now,
        picture: await testPicture(tester),
      );
      await openDaily(tester);
      await playDaily(tester, 'Play');
      await solve(tester);
      final done = analytics.last('level_complete').params;
      expect(analytics.last('daily_complete').params, {
        'date': '2026-12-14',
        'size': done['size'],
        'moves': done['moves'],
        'time_s': done['time_s'],
        'streak': 1,
      });
      expect(analytics.last('level_complete').params['mode'], 'daily');

      await tester.tap(find.text('Back to Daily'));
      await tester.pumpAndSettle();
      await playDaily(tester, 'Replay');
      await solve(tester);
      expect(analytics.names.where((n) => n == 'daily_complete'), hasLength(1));
      expect(analytics.names.where((n) => n == 'level_complete'), hasLength(2));
    });

    for (final (label, source) in [
      ('Pick a photo', 'gallery'),
      ('Take a photo', 'camera'),
    ]) {
      testWidgets('a photo from the $source logs photo_import once it is '
          'added, not when it is only picked', (tester) async {
        await pumpApp(
          tester,
          analytics: analytics,
          photos: FakePhotoSource(photo: await testPhoto(tester, 90, 90)),
        );
        await openPhotos(tester);
        await addPhoto(tester, source: label);
        expect(find.byType(CropScreen), findsOneWidget);
        expect(analytics.names, isNot(contains('photo_import')));

        await tester.tap(find.text('4x4'));
        await tester.pumpAndSettle();
        expect(analytics.last('photo_import').params, {
          'size': 4,
          'source': source,
        });
        expect(analytics.last('level_start').params, {
          'mode': 'my_photos',
          'size': 4,
        });
        await leaveThroughPauseMenu(tester);
      });
    }

    testWidgets('choosing a shell in Settings logs shell_change', (
      tester,
    ) async {
      final files = FakeFileStore();
      final seed = await FileSaveService.load(files);
      await seed.unlockShell(ShellStyle.dots);
      await pumpApp(tester, files: files, analytics: analytics);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('Polka dots')));
      await tester.pumpAndSettle();
      expect(analytics.last('shell_change').params, {'style': 'dots'});
    });
  });
}
