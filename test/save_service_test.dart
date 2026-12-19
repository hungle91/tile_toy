import 'dart:convert';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/progress/settings.dart';
import 'package:tile_toy/features/settings/language.dart';
import 'package:tile_toy/features/shell/shell_style.dart';

import 'fake_file_store.dart';

Game playedGame({int seed = 7}) {
  final game = Game.start(size: 3, seed: seed, shuffleMoves: 40);
  for (var n = 0; n < 3; n++) {
    game.slide(
      List.generate(9, (i) => i).firstWhere((i) => game.board.canSlide(i)),
    );
  }
  game.undo();
  game.elapsed = const Duration(seconds: 75, milliseconds: 250);
  return game;
}

void main() {
  test('a Game saved mid-play restores its board, Moves, elapsed time and '
      'Undo history exactly', () async {
    final files = FakeFileStore();
    final game = playedGame();
    final before = game.toJson();
    await (await FileSaveService.load(files)).saveGame(Mode.quickPlay, game);

    // The app is killed; a new process reads the file.
    final restored = (await FileSaveService.load(files))
        .unfinished(Mode.quickPlay)!;
    expect(restored.board.tiles, game.board.tiles);
    expect(restored.moves, game.moves);
    expect(restored.elapsed, const Duration(seconds: 75, milliseconds: 250));
    expect(restored.toJson(), before);
    while (game.canUndo) {
      expect(restored.undo(), game.undo());
      expect(restored.board.tiles, game.board.tiles);
    }
    expect(restored.canUndo, isFalse);
  });

  test('the save is written to a temp file, then renamed into place', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
    await save.saveGame(Mode.quickPlay, playedGame(seed: 2));
    expect(files.log, [
      // The first launch saves the date the Streak is checked from.
      'write save.json.tmp',
      'rename save.json.tmp save.json',
      'write save.json.bak',
      'write save.json.tmp',
      'rename save.json.tmp save.json',
      'write save.json.bak',
      'write save.json.tmp',
      'rename save.json.tmp save.json',
    ]);
    expect(files.files['save.json.bak'], isNot(files.files['save.json']));
    expect(files.files['save.json'], contains('"version":1'));
    expect(files.files['save.json'], contains('"checksum":'));
  });

  test('a corrupt save falls back to the .bak copy', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
    await save.saveGame(Mode.quickPlay, playedGame(seed: 2));

    // One changed character: still JSON, but the checksum no longer fits.
    files.files['save.json'] = files.files['save.json']!.replaceFirst(
      'moves',
      'mOves',
    );
    final restored = await FileSaveService.load(files);
    expect(restored.unfinished(Mode.quickPlay)!.seed, 1);

    // The good .bak is not replaced by the corrupt file on the next save.
    await restored.saveGame(Mode.quickPlay, playedGame(seed: 3));
    files.files['save.json'] = 'not json';
    expect(
      (await FileSaveService.load(files)).unfinished(Mode.quickPlay)!.seed,
      1,
    );
  });

  test('with no readable save or .bak the app starts fresh', () async {
    final files = FakeFileStore()
      ..files['save.json'] = '{"version":1'
      ..files['save.json.bak'] = '[]';
    final save = await FileSaveService.load(files);
    expect(save.unfinished(Mode.quickPlay), isNull);
    expect(save.latestUnfinished, isNull);
  });

  test('each Mode keeps one unfinished Game; clearing it removes it', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
    await save.saveGame(Mode.quickPlay, playedGame(seed: 2));
    expect(save.unfinished(Mode.quickPlay)!.seed, 2);
    expect(save.latestUnfinished!.mode, Mode.quickPlay);

    var notified = 0;
    save.addListener(() => notified++);
    await save.clearGame(Mode.quickPlay);
    expect(notified, 1);
    expect((await FileSaveService.load(files)).latestUnfinished, isNull);
  });

  test('a write that fails does not break the Game or later saves', () async {
    final files = FakeFileStore()..failWrites = true;
    final save = await FileSaveService.load(files);
    await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
    files.failWrites = false;
    await save.saveGame(Mode.quickPlay, playedGame(seed: 2));
    expect(
      (await FileSaveService.load(files)).unfinished(Mode.quickPlay)!.seed,
      2,
    );
  });

  test('settings start at their defaults and survive a relaunch', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    expect(save.settings, const Settings());
    expect(save.settings.scratches, isTrue);
    expect(save.settings.language, Settings.deviceLanguage);

    var notified = 0;
    save.addListener(() => notified++);
    await save.saveSettings(
      const Settings(
        sound: false,
        haptics: false,
        tileNumbers: true,
        scratches: false,
        language: 'vi',
      ),
    );
    expect(notified, 1);
    await save.saveGame(Mode.quickPlay, playedGame());

    final restored = await FileSaveService.load(files);
    expect(
      restored.settings,
      const Settings(
        sound: false,
        haptics: false,
        tileNumbers: true,
        scratches: false,
        language: 'vi',
      ),
    );
    expect(restored.unfinished(Mode.quickPlay), isNotNull);
  });

  test('the language is stored as a locale code; an unknown one follows the '
      'device', () {
    expect(const Settings(language: 'vi').toJson()['language'], 'vi');
    expect(Settings.fromJson({'language': 'vi'}).language, 'vi');
    expect(Settings.fromJson({}).language, Settings.deviceLanguage);
    expect(
      Settings.fromJson({'language': 3}).language,
      Settings.deviceLanguage,
    );
    expect(localeOfLanguage('vi'), const Locale('vi'));
    expect(localeOfLanguage(Settings.deviceLanguage), isNull);
    expect(localeOfLanguage('klingon'), isNull);
  });

  test('a save written before settings existed keeps its Game and gets '
      'default settings', () async {
    final files = FakeFileStore();
    await (await FileSaveService.load(files))
        .saveGame(Mode.quickPlay, playedGame());
    // Rewrite the file without the settings key, as older builds wrote it.
    final file = jsonDecode(files.files['save.json']!) as Map<String, dynamic>;
    final data = jsonDecode(file['data'] as String) as Map<String, dynamic>
      ..remove('settings');
    final text = jsonEncode(data);
    files.files['save.json'] = jsonEncode({
      'version': 1,
      'checksum': fnv1a32(text),
      'data': text,
    });

    final restored = await FileSaveService.load(files);
    expect(restored.unfinished(Mode.quickPlay), isNotNull);
    expect(restored.settings, const Settings());
  });

  test('the allowance is 3 Hints a day, is saved, and resets on the next '
      'calendar date', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 23, 50);
    final save = await FileSaveService.load(files, now: () => now);
    expect(save.hintsLeft, 3);

    var notified = 0;
    save.addListener(() => notified++);
    await save.useHint();
    await save.useHint();
    expect(notified, 2);
    expect(save.hintsLeft, 1);
    expect((await FileSaveService.load(files, now: () => now)).hintsLeft, 1);

    await save.useHint();
    await save.useHint();
    expect(save.hintsLeft, 0);
    expect(notified, 3);

    now = DateTime(2026, 12, 14, 0, 5);
    expect(save.hintsLeft, 3);
    expect((await FileSaveService.load(files, now: () => now)).hintsLeft, 3);
    await save.useHint();
    expect(save.hintsLeft, 2);
  });

  test('a Level keeps its best stars, Moves and time, each on its own, '
      'across relaunches', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    expect(save.levelRecord('journey_1_01'), isNull);

    await save.recordLevel(
      'journey_1_01',
      stars: 2,
      moves: 40,
      time: const Duration(seconds: 30),
    );
    // Fewer stars and more Moves, but faster.
    await save.recordLevel(
      'journey_1_01',
      stars: 1,
      moves: 70,
      time: const Duration(seconds: 20),
    );
    await save.recordLevel(
      'journey_1_01',
      stars: 3,
      moves: 55,
      time: const Duration(seconds: 90),
    );

    final restored = await FileSaveService.load(files);
    expect(restored.levelRecord('journey_1_01'), (
      stars: 3,
      moves: 40,
      time: const Duration(seconds: 20),
    ));
    expect(restored.levelRecord('journey_1_02'), isNull);
  });

  test('an unfinished Journey Game remembers its Level, beside the Quick '
      'play one', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    expect(save.journeyLevelId, isNull);
    await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
    await save.saveGame(
      Mode.journey,
      playedGame(seed: 2),
      levelId: 'journey_1_03',
    );

    final restored = await FileSaveService.load(files);
    expect(restored.journeyLevelId, 'journey_1_03');
    expect(restored.unfinished(Mode.quickPlay)!.seed, 1);
    final latest = restored.latestUnfinished!;
    expect(latest.mode, Mode.journey);
    expect(latest.levelId, 'journey_1_03');
    expect(latest.game.seed, 2);

    await restored.clearGame(Mode.journey);
    expect(restored.journeyLevelId, isNull);
    expect(restored.latestUnfinished!.levelId, isNull);
  });

  test(
    'only the first solve of a date is saved for the Daily Puzzle',
    () async {
      final files = FakeFileStore();
      final save = await FileSaveService.load(files);
      expect(save.dailyRecord('2026-12-13'), isNull);
      await save.recordDaily(
        '2026-12-13',
        moves: 90,
        time: const Duration(seconds: 200),
      );
      // A replay, even a better one, is not scored.
      await save.recordDaily(
        '2026-12-13',
        moves: 60,
        time: const Duration(seconds: 100),
      );

      final restored = await FileSaveService.load(files);
      expect(restored.dailyRecord('2026-12-13'), (
        moves: 90,
        time: const Duration(seconds: 200),
      ));
      expect(restored.dailyRecord('2026-12-14'), isNull);
    },
  );

  test('an unfinished Daily Game remembers its date, and is discarded when '
      'the app is reopened on another date', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 23, 50);
    final save = await FileSaveService.load(files, now: () => now);
    await save.saveGame(Mode.daily, playedGame(), date: '2026-12-13');
    expect(save.dailyDate, '2026-12-13');
    expect(save.latestUnfinished!.date, '2026-12-13');

    final sameDay = await FileSaveService.load(files, now: () => now);
    expect(sameDay.dailyDate, '2026-12-13');

    // The app stays open past midnight: the Game is still there.
    now = DateTime(2026, 12, 14, 0, 5);
    expect(save.unfinished(Mode.daily), isNotNull);

    final nextDay = await FileSaveService.load(files, now: () => now);
    expect(nextDay.unfinished(Mode.daily), isNull);
    expect(nextDay.dailyDate, isNull);
    expect(nextDay.latestUnfinished, isNull);
  });

  test('solving day after day builds a Streak; a freeze covers a missed '
      'day and is saved; without one the Streak is 0', () async {
    final files = FakeFileStore();
    // A Sunday.
    var now = DateTime(2026, 12, 13, 9);
    Future<void> solveToday(SaveService save) => save.recordDaily(
      dateKey(now),
      moves: 80,
      time: const Duration(seconds: 90),
    );

    var save = await FileSaveService.load(files, now: () => now);
    expect((save.streak, save.streakFreezes), (0, 0));
    await solveToday(save);
    expect(save.streak, 1);

    // Monday adds a freeze; the app stays open into it.
    now = DateTime(2026, 12, 14, 9);
    expect((save.streak, save.streakFreezes), (1, 1));

    // Monday was missed: opened again on Tuesday, the freeze covered it.
    now = DateTime(2026, 12, 15, 9);
    save = await FileSaveService.load(files, now: () => now);
    expect((save.streak, save.streakFreezes), (2, 0));
    expect(save.frozenDates, {'2026-12-14'});
    await solveToday(save);
    expect(save.streak, 3);
    expect(save.solvedDates, {'2026-12-13', '2026-12-15'});
    final data = jsonDecode(
      jsonDecode(files.files['save.json']!)['data'] as String,
    ) as Map<String, dynamic>;
    expect(data['streak'], {
      'freezes': 0,
      'frozen': ['2026-12-14'],
      'checked': '2026-12-15',
    });

    // Wednesday was missed with no freeze left.
    now = DateTime(2026, 12, 17, 9);
    save = await FileSaveService.load(files, now: () => now);
    expect((save.streak, save.streakFreezes), (0, 0));
    expect(save.longestStreak, 3);
  });

  test(
    'a Daily Game solved past midnight is not frozen as a missed day',
    () async {
      var now = DateTime(2026, 12, 13, 9);
      final save = await FileSaveService.load(FakeFileStore(), now: () => now);
      await save.recordDaily('2026-12-13', moves: 1, time: Duration.zero);
      now = DateTime(2026, 12, 14, 23, 59);
      await save.saveGame(Mode.daily, playedGame(), date: '2026-12-14');

      now = DateTime(2026, 12, 15, 0, 5);
      expect((save.streak, save.streakFreezes), (1, 1));
      await save.recordDaily('2026-12-14', moves: 1, time: Duration.zero);
      await save.clearGame(Mode.daily);
      expect((save.streak, save.streakFreezes), (2, 1));
    },
  );

  test('moving the clock backward keeps the Streak data', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 15, 9);
    var save = await FileSaveService.load(files, now: () => now);
    await save.recordDaily('2026-12-15', moves: 1, time: Duration.zero);

    now = DateTime(2026, 12, 1, 9);
    save = await FileSaveService.load(files, now: () => now);
    expect((save.streak, save.streakFreezes), (0, 0));
    await save.recordDaily('2026-12-01', moves: 1, time: Duration.zero);
    expect(save.streak, 1);

    now = DateTime(2026, 12, 15, 9);
    save = await FileSaveService.load(files, now: () => now);
    expect(save.streak, 1);
    expect(save.dailyRecord('2026-12-15'), isNotNull);
    expect(save.dailyRecord('2026-12-01'), isNotNull);
  });

  test('the first launch marks its date, so the next Monday adds a freeze '
      'even when nothing else was saved', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 9);
    expect(
      (await FileSaveService.load(files, now: () => now)).streakFreezes,
      0,
    );
    now = DateTime(2026, 12, 14, 9);
    expect(
      (await FileSaveService.load(files, now: () => now)).streakFreezes,
      1,
    );
  });

  test('a save with a damaged Streak still loads', () async {
    final files = FakeFileStore();
    final save = await FileSaveService.load(files);
    await save.saveGame(Mode.quickPlay, playedGame());
    final file = jsonDecode(files.files['save.json']!) as Map<String, dynamic>;
    final data = jsonDecode(file['data'] as String) as Map<String, dynamic>;
    data['streak'] = {
      'freezes': 9,
      'frozen': [1, '2026-12-01'],
      'checked': 'never',
    };
    final text = jsonEncode(data);
    files.files['save.json'] = jsonEncode({
      'version': 1,
      'checksum': fnv1a32(text),
      'data': text,
    });

    final restored = await FileSaveService.load(files);
    expect(restored.unfinished(Mode.quickPlay), isNotNull);
    expect(restored.streakFreezes, 2);
  });

  group('an unfinished Game that cannot be read', () {
    Future<void> rewriteGames(
      FakeFileStore files,
      void Function(Map<String, dynamic> games) change,
    ) async {
      final file =
          jsonDecode(files.files['save.json']!) as Map<String, dynamic>;
      final data = jsonDecode(file['data'] as String) as Map<String, dynamic>;
      change(data['inProgress'] as Map<String, dynamic>);
      final text = jsonEncode(data);
      files.files['save.json'] = jsonEncode({
        'version': FileSaveService.version,
        'checksum': fnv1a32(text),
        'data': text,
      });
    }

    Future<FakeFileStore> savedProgress() async {
      final files = FakeFileStore();
      final now = DateTime(2026, 12, 13, 9);
      final save = await FileSaveService.load(files, now: () => now);
      await save.recordLevel(
        'journey_1_01',
        stars: 3,
        moves: 30,
        time: const Duration(seconds: 40),
      );
      await save.recordDaily('2026-12-13', moves: 80, time: Duration.zero);
      await save.unlockShell(ShellStyle.dots);
      await save.saveGame(Mode.quickPlay, playedGame(seed: 1));
      await save.saveGame(
        Mode.journey,
        playedGame(seed: 2),
        levelId: 'journey_1_03',
      );
      return files;
    }

    test('is left out and the rest of the save loads', () async {
      final files = await savedProgress();
      await rewriteGames(
        files,
        (games) =>
            (games['quickPlay'] as Map<String, dynamic>)['shuffleVersion'] = 99,
      );

      final restored = await FileSaveService.load(
        files,
        now: () => DateTime(2026, 12, 13, 9),
      );
      expect(restored.unfinished(Mode.quickPlay), isNull);
      expect(restored.unfinished(Mode.journey)!.seed, 2);
      expect(restored.latestUnfinished!.mode, Mode.journey);
      expect(restored.journeyLevelId, 'journey_1_03');
      expect(restored.levelRecord('journey_1_01')!.stars, 3);
      expect(restored.solvedDates, {'2026-12-13'});
      expect(restored.streak, 1);
      expect(restored.unlockedShells, {ShellStyle.yellow, ShellStyle.dots});
    });

    test('is left out when its entry is not even a Game', () async {
      final files = await savedProgress();
      await rewriteGames(files, (games) => games['quickPlay'] = 'broken');

      final restored = await FileSaveService.load(
        files,
        now: () => DateTime(2026, 12, 13, 9),
      );
      expect(restored.unfinished(Mode.quickPlay), isNull);
      expect(restored.unfinished(Mode.journey)!.seed, 2);
      expect(restored.levelRecord('journey_1_01')!.stars, 3);
    });
  });

  test('My Collection lists the newest Photo first and keeps its records '
      'per board size after a relaunch', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 9);
    var save = await FileSaveService.load(files, now: () => now);
    expect(await save.addPhoto('a'), isTrue);
    now = DateTime(2026, 12, 14, 9);
    expect(await save.addPhoto('b'), isTrue);
    await save.recordPhoto(
      'a',
      3,
      moves: 40,
      time: const Duration(seconds: 50),
    );
    await save.recordPhoto(
      'a',
      3,
      moves: 30,
      time: const Duration(seconds: 70),
    );
    await save.recordPhoto(
      'a',
      3,
      moves: 45,
      time: const Duration(seconds: 60),
    );
    await save.recordPhoto('a', 4, moves: 90, time: const Duration(minutes: 2));

    save = await FileSaveService.load(files, now: () => now);
    expect(save.photos, ['b', 'a']);
    expect(save.photoRecord('a', 3), (
      moves: 30,
      time: const Duration(seconds: 50),
    ));
    expect(save.photoRecord('a', 4)?.moves, 90);
    expect(save.photoRecord('a', 5), isNull);
    expect(save.photoRecord('b', 3), isNull);
  });

  test('the free version adds one new Photo per calendar date, and removing '
      'one does not give it back', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 9);
    var save = await FileSaveService.load(files, now: () => now);
    expect(save.photosLeftToday, 1);
    expect(await save.addPhoto('a'), isTrue);
    expect(save.photosLeftToday, 0);
    expect(await save.addPhoto('b'), isFalse);
    await save.removePhoto('a');
    expect(save.photosLeftToday, 0);

    now = DateTime(2026, 12, 13, 23, 59);
    save = await FileSaveService.load(files, now: () => now);
    expect(save.photosLeftToday, 0);
    now = DateTime(2026, 12, 14, 0, 1);
    expect(save.photosLeftToday, 1);
    expect(await save.addPhoto('b'), isTrue);
    expect(save.photos, ['b']);
  });

  test('an unfinished Game on a Photo keeps its Photo, and removing the '
      'Photo removes its records and that Game', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 13, 9);
    var save = await FileSaveService.load(files, now: () => now);
    await save.addPhoto('a');
    await save.recordPhoto('a', 3, moves: 30, time: Duration.zero);
    await save.saveGame(Mode.myPhotos, playedGame(), photoId: 'a');

    save = await FileSaveService.load(files, now: () => now);
    expect(save.photoGameId, 'a');
    expect(save.latestUnfinished?.photoId, 'a');
    expect(save.unfinished(Mode.myPhotos), isNotNull);

    await save.removePhoto('a');
    save = await FileSaveService.load(files, now: () => now);
    expect(save.photos, isEmpty);
    expect(save.photoRecord('a', 3), isNull);
    expect(save.unfinished(Mode.myPhotos), isNull);
    expect(save.photoGameId, isNull);
  });

  test('removing a Photo keeps the unfinished Game of another Photo', () async {
    var now = DateTime(2026, 12, 13, 9);
    final save = await FileSaveService.load(FakeFileStore(), now: () => now);
    await save.addPhoto('a');
    now = DateTime(2026, 12, 14, 9);
    await save.addPhoto('b');
    await save.saveGame(Mode.myPhotos, playedGame(), photoId: 'b');
    await save.removePhoto('a');
    expect(save.photoGameId, 'b');
  });

  group('shells', () {
    test('Yellow is always unlocked and never announced', () async {
      final save = await FileSaveService.load(FakeFileStore());
      expect(save.unlockedShells, {ShellStyle.yellow});
      expect(save.unannouncedShells, isEmpty);
      expect(save.settings.shellStyle, ShellStyle.yellow);
    });

    test('an unlock is saved, announced once and never taken back', () async {
      final files = FakeFileStore();
      var save = await FileSaveService.load(files);
      await save.unlockShell(ShellStyle.dots);
      expect(save.unlockedShells, {ShellStyle.yellow, ShellStyle.dots});
      expect(save.unannouncedShells, {ShellStyle.dots});

      save = await FileSaveService.load(files);
      expect(save.unlockedShells, contains(ShellStyle.dots));
      expect(save.unannouncedShells, {ShellStyle.dots});

      await save.markShellAnnounced(ShellStyle.dots);
      await save.unlockShell(ShellStyle.dots);
      expect(save.unannouncedShells, isEmpty);
      save = await FileSaveService.load(files);
      expect(save.unannouncedShells, isEmpty);
      expect(save.unlockedShells, contains(ShellStyle.dots));
    });

    test('a locked shell cannot be chosen; an unlocked one can', () async {
      final files = FakeFileStore();
      final save = await FileSaveService.load(files);
      await save.saveSettings(
        const Settings(shellStyle: ShellStyle.stripes, sound: false),
      );
      expect(save.settings.shellStyle, ShellStyle.yellow);
      expect(save.settings.sound, isFalse);

      await save.unlockShell(ShellStyle.stripes);
      await save.saveSettings(
        save.settings.copyWith(shellStyle: ShellStyle.stripes),
      );
      expect(save.settings.shellStyle, ShellStyle.stripes);
      final again = await FileSaveService.load(files);
      expect(again.settings.shellStyle, ShellStyle.stripes);
    });

    test('a saved shell that is not unlocked falls back to Yellow', () async {
      final files = FakeFileStore();
      final save = await FileSaveService.load(files);
      await save.unlockShell(ShellStyle.checks);
      await save.saveSettings(
        save.settings.copyWith(shellStyle: ShellStyle.checks),
      );
      final data = jsonDecode(
        jsonDecode(files.files['save.json']!)['data'] as String,
      ) as Map<String, dynamic>;
      data['shells'] = {'unlocked': <String>[], 'unannounced': <String>[]};
      final text = jsonEncode(data);
      files.files['save.json'] = jsonEncode({
        'version': FileSaveService.version,
        'checksum': fnv1a32(text),
        'data': text,
      });
      expect(
        (await FileSaveService.load(files)).settings.shellStyle,
        ShellStyle.yellow,
      );
    });

    test('a stored shell name the app no longer has falls back to Yellow', () {
      expect(
        Settings.fromJson({'shellStyle': 'waves'}).shellStyle,
        ShellStyle.waves,
      );
      for (final stored in ['pink', 'blue', 'green', 'orange', 7, null]) {
        expect(
          Settings.fromJson({'shellStyle': stored}).shellStyle,
          ShellStyle.yellow,
          reason: '$stored',
        );
      }
      expect(
        Settings.fromJson({'shellColor': 'transparent'}).shellStyle,
        ShellStyle.yellow,
      );
    });

    test('a damaged shell list keeps the rest of the save', () async {
      final files = FakeFileStore();
      final save = await FileSaveService.load(files);
      await save.unlockShell(ShellStyle.dots);
      final data = jsonDecode(
        jsonDecode(files.files['save.json']!)['data'] as String,
      ) as Map<String, dynamic>;
      data['shells'] = {
        'unlocked': ['dots', 'pink', 7, 'nope'],
        'unannounced': 'oops',
      };
      final text = jsonEncode(data);
      files.files['save.json'] = jsonEncode({
        'version': FileSaveService.version,
        'checksum': fnv1a32(text),
        'data': text,
      });
      final loaded = await FileSaveService.load(files);
      expect(loaded.unlockedShells, {ShellStyle.yellow, ShellStyle.dots});
      expect(loaded.unannouncedShells, isEmpty);
    });

    test('a solved Photo counts for good, even after it is removed', () async {
      final files = FakeFileStore();
      var save = await FileSaveService.load(files);
      await save.addPhoto('a');
      await save.recordPhoto(
        'a',
        3,
        moves: 40,
        time: const Duration(seconds: 50),
      );
      await save.recordPhoto(
        'a',
        4,
        moves: 90,
        time: const Duration(seconds: 80),
      );
      expect(save.solvedPhotoIds, {'a'});

      await save.removePhoto('a');
      expect(save.photoRecord('a', 3), isNull);
      expect(save.solvedPhotoIds, {'a'});
      save = await FileSaveService.load(files);
      expect(save.solvedPhotoIds, {'a'});
    });
  });

  test('the First Game is done for good once finished', () async {
    final files = FakeFileStore();
    var save = await FileSaveService.load(files);
    expect(save.firstGameDone, isFalse);

    var notified = 0;
    save.addListener(() => notified++);
    await save.finishFirstGame();
    await save.finishFirstGame();
    expect(notified, 1);
    expect(save.firstGameDone, isTrue);

    save = await FileSaveService.load(files);
    expect(save.firstGameDone, isTrue);
  });

  test('the first launch is kept from the first load on', () async {
    final files = FakeFileStore();
    var now = DateTime(2026, 12, 1, 9);
    var save = await FileSaveService.load(files, now: () => now);
    expect(save.firstLaunch, DateTime(2026, 12, 1, 9));

    now = DateTime(2026, 12, 5);
    save = await FileSaveService.load(files, now: () => now);
    expect(save.firstLaunch, DateTime(2026, 12, 1, 9));
  });

  test('a save written before the first launch was kept starts it at the '
      'next load', () async {
    final files = FakeFileStore();
    await FileSaveService.load(files, now: () => DateTime(2026, 12, 1));
    final file = jsonDecode(files.files['save.json']!) as Map<String, dynamic>;
    final data = jsonDecode(file['data'] as String) as Map<String, dynamic>
      ..remove('firstLaunch');
    final text = jsonEncode(data);
    files.files['save.json'] = jsonEncode({
      'version': 1,
      'checksum': fnv1a32(text),
      'data': text,
    });

    await FileSaveService.load(files, now: () => DateTime(2026, 12, 3));
    final save = await FileSaveService.load(
      files,
      now: () => DateTime(2026, 12, 9),
    );
    expect(save.firstLaunch, DateTime(2026, 12, 3));
  });

  test('the 5x5 tip is seen for good once marked', () async {
    final files = FakeFileStore();
    var save = await FileSaveService.load(files);
    expect(save.fiveByFiveTipSeen, isFalse);

    var notified = 0;
    save.addListener(() => notified++);
    await save.markFiveByFiveTipSeen();
    await save.markFiveByFiveTipSeen();
    expect(notified, 1);
    expect(save.fiveByFiveTipSeen, isTrue);

    save = await FileSaveService.load(files);
    expect(save.fiveByFiveTipSeen, isTrue);
  });

  test('the preview is opened for good once marked', () async {
    final files = FakeFileStore();
    var save = await FileSaveService.load(files);
    expect(save.previewOpened, isFalse);

    var notified = 0;
    save.addListener(() => notified++);
    await save.markPreviewOpened();
    await save.markPreviewOpened();
    expect(notified, 1);
    expect(save.previewOpened, isTrue);

    save = await FileSaveService.load(files);
    expect(save.previewOpened, isTrue);
  });

  group('rewards', () {
    test('add 3 Hints and 1 Photo for today only, and are saved', () async {
      final files = FakeFileStore();
      var now = DateTime(2026, 12, 13, 9);
      var save = await FileSaveService.load(files, now: () => now);
      for (var n = 0; n < 3; n++) {
        await save.useHint();
      }
      await save.addPhoto('a');

      await save.grantHints();
      await save.grantPhoto();
      expect(save.hintsLeft, 3);
      expect(save.photosLeftToday, 1);
      await save.useHint();
      expect(await save.addPhoto('b'), isTrue);

      save = await FileSaveService.load(files, now: () => now);
      expect(save.hintsLeft, 2);
      expect(save.photosLeftToday, 0);

      now = DateTime(2026, 12, 14, 0, 1);
      expect(save.hintsLeft, 3);
      expect(save.photosLeftToday, 1);
    });

    test('unused ones are gone the next day', () async {
      var now = DateTime(2026, 12, 13, 9);
      final save = await FileSaveService.load(FakeFileStore(), now: () => now);
      await save.grantHints();
      await save.grantPhoto();
      expect(save.hintsLeft, 6);
      expect(save.photosLeftToday, 2);
      now = DateTime(2026, 12, 14, 0, 1);
      expect(save.hintsLeft, 3);
      expect(save.photosLeftToday, 1);
    });

    test('add a Streak freeze, up to 2, that is saved', () async {
      final files = FakeFileStore();
      // A Sunday: no freeze comes by itself.
      final now = DateTime(2026, 12, 13);
      var save = await FileSaveService.load(files, now: () => now);
      expect(save.streakFreezes, 0);
      await save.grantStreakFreeze();
      expect(save.streakFreezes, 1);
      await save.grantStreakFreeze();
      await save.grantStreakFreeze();
      expect(save.streakFreezes, 2);
      save = await FileSaveService.load(files, now: () => now);
      expect(save.streakFreezes, 2);
    });
  });

  test('an allowance saved before rewarded ads keeps what was used', () async {
    final files = FakeFileStore();
    final now = DateTime(2026, 12, 13, 9);
    final data = jsonEncode({
      'inProgress': <String, dynamic>{},
      'hints': {'day': '2026-12-13', 'used': 2},
      'photosAdded': {'day': '2026-12-13', 'added': 1},
    });
    files.files['save.json'] = jsonEncode({
      'version': 1,
      'checksum': fnv1a32(data),
      'data': data,
    });
    final save = await FileSaveService.load(files, now: () => now);
    expect(save.hintsLeft, 1);
    expect(save.photosLeftToday, 0);
  });

  group('Full Version', () {
    test('is granted for good and unlocks the Transparent shell', () async {
      final files = FakeFileStore();
      var save = await FileSaveService.load(files);
      expect(save.fullVersion, isFalse);

      var notified = 0;
      save.addListener(() => notified++);
      await save.grantFullVersion();
      expect(notified, 1);
      expect(save.fullVersion, isTrue);
      expect(save.unlockedShells, contains(ShellStyle.transparent));
      expect(save.unannouncedShells, {ShellStyle.transparent});

      await save.grantFullVersion();
      expect(notified, 1);

      save = await FileSaveService.load(files);
      expect(save.fullVersion, isTrue);
      expect(save.unlockedShells, contains(ShellStyle.transparent));
    });

    test('a save written before the Full Version existed loads without '
        'it', () async {
      final files = FakeFileStore();
      final old = await FileSaveService.load(files);
      await old.saveGame(Mode.quickPlay, playedGame());
      await old.grantFullVersion();
      final file =
          jsonDecode(files.files['save.json']!) as Map<String, dynamic>;
      final data = jsonDecode(file['data'] as String) as Map<String, dynamic>
        ..remove('fullVersion');
      final text = jsonEncode(data);
      files.files['save.json'] = jsonEncode({
        'version': 1,
        'checksum': fnv1a32(text),
        'data': text,
      });

      final restored = await FileSaveService.load(files);
      expect(restored.fullVersion, isFalse);
      expect(restored.unfinished(Mode.quickPlay), isNotNull);
    });

    test('Hints are unlimited and never spent', () async {
      final files = FakeFileStore();
      final save = await FileSaveService.load(files);
      await save.useHint();
      await save.grantFullVersion();
      expect(save.hintsLeft, isNull);

      var notified = 0;
      save.addListener(() => notified++);
      for (var i = 0; i < 5; i++) {
        await save.useHint();
      }
      expect(notified, 0);
      expect(save.hintsLeft, isNull);
      expect((await FileSaveService.load(files)).hintsLeft, isNull);
    });

    test('My Collection takes any number of new Photos a day', () async {
      final save = await FileSaveService.load(FakeFileStore());
      expect(await save.addPhoto('a'), isTrue);
      await save.grantFullVersion();
      expect(save.photosLeftToday, isNull);
      expect(await save.addPhoto('b'), isTrue);
      expect(await save.addPhoto('c'), isTrue);
      expect(await save.addPhoto('c'), isFalse);
      expect(save.photos, ['c', 'b', 'a']);
      expect(save.photosLeftToday, isNull);
    });
  });
}
