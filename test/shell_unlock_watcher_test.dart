import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/app/toast.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/features/journey/level.dart';
import 'package:tile_toy/features/shell/shell_style.dart';
import 'package:tile_toy/features/shell/shell_unlock_watcher.dart';

import 'fake_feedback.dart';
import 'fake_file_store.dart';
import 'fake_images.dart';
import 'fake_photo_store.dart';
import 'fake_ad_platform.dart';
import 'fake_store.dart';
import 'fake_legal_loader.dart';

void main() {
  late final List<Stage> stages;
  setUpAll(() async {
    stages = await loadStages((asset) async => File(asset).readAsStringSync());
  });

  Future<void> solveLevels(
    SaveService save,
    Stage stage,
    int count, {
    int stars = 3,
  }) async {
    for (final level in stage.levels.take(count)) {
      await save.recordLevel(
        level.id,
        stars: stars,
        moves: 50,
        time: const Duration(seconds: 60),
      );
    }
  }

  // Starts the app with a watcher the way main does, after the first frame.
  Future<ShellUnlockWatcher> launch(
    WidgetTester tester,
    FakeFileStore files, {
    Future<void> Function(SaveService save)? before,
    String locale = 'en',
  }) async {
    tester.platformDispatcher.localesTestValue = [Locale(locale)];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final save = await FileSaveService.load(files);
    await save.finishFirstGame();
    await before?.call(save);
    final key = GlobalKey<ScaffoldMessengerState>();
    final watcher = ShellUnlockWatcher(
      save: save,
      stages: stages,
      announce: (style) => showShellToast(key, style),
    );
    addTearDown(watcher.dispose);
    await tester.pumpWidget(
      TileToyApp(
        key: UniqueKey(),
        save: save,
        messengerKey: key,
        router: buildRouter(
          picture: Completer<ui.Image>().future,
          images: FakeImages(),
          feedback: fakeFeedback(save),
          save: save,
          fullVersion: fakeFullVersion(save),
          ads: fakeAds(save),
          photoStore: FakePhotoStore(),
          legal: offlineLegalLoader(),
          stages: stages,
        ),
      ),
    );
    await tester.pumpAndSettle();
    watcher.check();
    await tester.pump();
    return watcher;
  }

  testWidgets('a new shell is announced once, never again', (tester) async {
    final files = FakeFileStore();
    await launch(
      tester,
      files,
      before: (save) => solveLevels(save, stages[0], 10),
    );

    expect(find.text('New shell: Polka dots'), findsOneWidget);
    final save = await FileSaveService.load(files);
    expect(save.unlockedShells, contains(ShellStyle.dots));
    expect(save.unannouncedShells, isEmpty);

    await launch(tester, files);
    expect(find.text('New shell: Polka dots'), findsNothing);
  });

  testWidgets('shells that unlock together are announced one after another', (
    tester,
  ) async {
    final files = FakeFileStore();
    await launch(
      tester,
      files,
      before: (save) => solveLevels(save, stages[0], stages[0].levels.length),
    );

    expect(find.text('New shell: Polka dots'), findsOneWidget);
    expect(find.text('New shell: Checks'), findsNothing);
    // The first toast finishes sliding in, stays 4 seconds, then slides out.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('New shell: Checks'), findsOneWidget);
  });

  testWidgets('the toast speaks Vietnamese when the device does', (
    tester,
  ) async {
    await launch(
      tester,
      FakeFileStore(),
      locale: 'vi',
      before: (save) => solveLevels(save, stages[0], 10),
    );

    expect(find.text('Vỏ mới: Chấm bi'), findsOneWidget);
  });

  testWidgets('nothing is announced while the app has no toast host yet', (
    tester,
  ) async {
    final save = await FileSaveService.load(FakeFileStore());
    await solveLevels(save, stages[0], 10);
    final key = GlobalKey<ScaffoldMessengerState>();
    ShellUnlockWatcher(
      save: save,
      stages: stages,
      announce: (style) => showShellToast(key, style),
    ).check();

    expect(save.unlockedShells, contains(ShellStyle.dots));
    expect(save.unannouncedShells, {ShellStyle.dots});
  });
}
