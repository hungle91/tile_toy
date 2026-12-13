import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../config.dart';
import 'file_store.dart';
import 'settings.dart';

/// A way to reach a Puzzle from Home. Each keeps at most one unfinished Game;
/// My Photos keeps none until Photos are saved to files.
enum Mode { quickPlay, journey, daily, myPhotos }

/// [levelId] is the Level a Journey Game plays; [date] is the date of the
/// Daily Puzzle a Daily Game plays.
typedef UnfinishedGame = ({
  Mode mode,
  Game game,
  String? levelId,
  String? date,
});

/// The first solve of a Daily Puzzle.
typedef DailyRecord = ({int moves, Duration time});

/// The best results on a solved Level, each kept on its own.
typedef LevelRecord = ({int stars, int moves, Duration time});

/// What the app remembers between launches. Listeners hear every change.
abstract interface class SaveService implements Listenable {
  /// A fresh copy of the unfinished Game of [mode], or null.
  Game? unfinished(Mode mode);

  /// The unfinished Game saved last, across all Modes.
  UnfinishedGame? get latestUnfinished;

  /// The Level of the unfinished Journey Game, or null.
  String? get journeyLevelId;

  /// The date of the unfinished Daily Game, or null.
  String? get dailyDate;

  /// Keeps [game] as the unfinished Game of [mode], replacing any other.
  /// A Journey Game comes with the id of its Level, a Daily Game with the
  /// date of its Puzzle.
  Future<void> saveGame(Mode mode, Game game, {String? levelId, String? date});

  Future<void> clearGame(Mode mode);

  Settings get settings;

  Future<void> saveSettings(Settings settings);

  /// The best results on a Level, or null while it has no star.
  LevelRecord? levelRecord(String levelId);

  /// Counts a solved Game on a Level. Bests only ever get better.
  Future<void> recordLevel(
    String levelId, {
    required int stars,
    required int moves,
    required Duration time,
  });

  /// The first solve of the Daily Puzzle of [date], or null.
  DailyRecord? dailyRecord(String date);

  /// Counts a solved Game on the Daily Puzzle of [date]. Only the first
  /// solve of a date is kept.
  Future<void> recordDaily(
    String date, {
    required int moves,
    required Duration time,
  });

  /// The dates whose Daily Puzzle was solved, as yyyy-MM-dd.
  Set<String> get solvedDates;

  /// The dates a Streak freeze covered, as yyyy-MM-dd.
  Set<String> get frozenDates;

  /// The Streak today: the dates in a row whose Daily Puzzle was solved or
  /// covered by a Streak freeze.
  int get streak;

  int get longestStreak;

  /// Streak freezes held today.
  int get streakFreezes;

  /// Hints left in today's allowance.
  int get hintsLeft;

  /// Spends one Hint of today's allowance.
  Future<void> useHint();
}

/// The Hints used on one calendar day, written as yyyy-mm-dd.
typedef _HintsUsed = ({String day, int used});

typedef _SaveData = ({
  Map<String, Map<String, dynamic>> inProgress,
  Settings settings,
  _HintsUsed? hints,
  Map<String, LevelRecord> levels,
  Map<String, DailyRecord> daily,
  StreakState streak,
});

/// Keeps the save as one JSON file with a version and a checksum, next to a
/// `.bak` copy of the last good save.
class FileSaveService extends ChangeNotifier implements SaveService {
  FileSaveService._(this._files, _SaveData data, this._lastGood, this._now)
    : _inProgress = data.inProgress,
      _settings = data.settings,
      _hints = data.hints,
      _levels = data.levels,
      _daily = data.daily,
      _streak = data.streak;

  static const version = 1;
  static const _main = 'save.json';
  static const _temp = '$_main.tmp';
  static const _backup = '$_main.bak';

  /// Reads the save, falling back to the `.bak` copy, then to a fresh start.
  /// [now] is the device's clock; the Hint allowance resets on its date.
  static Future<FileSaveService> load(
    FileStore files, {
    DateTime Function() now = DateTime.now,
  }) async {
    final text = await files.read(_main);
    final main = _decode(text);
    final data = main ?? _decode(await files.read(_backup));
    // The unfinished Daily Game of another date is not played any more.
    if (data?.inProgress[Mode.daily.name]?['date'] != dateKey(now())) {
      data?.inProgress.remove(Mode.daily.name);
    }
    final save = FileSaveService._(
      files,
      data ??
          (
            inProgress: {},
            settings: const Settings(),
            hints: null,
            levels: {},
            daily: {},
            streak: noStreak,
          ),
      main == null ? null : text,
      now,
    );
    // The first run marks today, so the next Monday adds a Streak freeze.
    if (save._streak.checked == null) await save._changed();
    return save;
  }

  final FileStore _files;
  final DateTime Function() _now;

  /// Game JSON by Mode name, least recently saved first.
  final Map<String, Map<String, dynamic>> _inProgress;

  Settings _settings;
  _HintsUsed? _hints;
  final Map<String, LevelRecord> _levels;
  final Map<String, DailyRecord> _daily;

  /// The Streak as last saved; [_streakToday] brings it up to today.
  StreakState _streak;

  /// The text of the save file when it is known to be good.
  String? _lastGood;
  Future<void> _lastWrite = Future.value();

  @override
  Game? unfinished(Mode mode) {
    final json = _inProgress[mode.name];
    return json == null ? null : Game.fromJson(json);
  }

  @override
  UnfinishedGame? get latestUnfinished {
    if (_inProgress.isEmpty) return null;
    final mode = Mode.values.byName(_inProgress.keys.last);
    return (
      mode: mode,
      game: unfinished(mode)!,
      levelId: _inProgress[mode.name]!['levelId'] as String?,
      date: _inProgress[mode.name]!['date'] as String?,
    );
  }

  @override
  String? get journeyLevelId =>
      _inProgress[Mode.journey.name]?['levelId'] as String?;

  @override
  String? get dailyDate => _inProgress[Mode.daily.name]?['date'] as String?;

  @override
  Future<void> saveGame(Mode mode, Game game, {String? levelId, String? date}) {
    // Removed first, so the Mode moves to the end: the most recent.
    _inProgress.remove(mode.name);
    // Through JSON text, so later Slides cannot reach the saved copy.
    _inProgress[mode.name] = jsonDecode(
      jsonEncode({...game.toJson(), 'levelId': ?levelId, 'date': ?date}),
    ) as Map<String, dynamic>;
    return _changed();
  }

  @override
  Future<void> clearGame(Mode mode) {
    if (_inProgress.remove(mode.name) == null) return _lastWrite;
    return _changed();
  }

  @override
  Settings get settings => _settings;

  @override
  Future<void> saveSettings(Settings settings) {
    if (settings == _settings) return _lastWrite;
    _settings = settings;
    return _changed();
  }

  @override
  LevelRecord? levelRecord(String levelId) => _levels[levelId];

  @override
  Future<void> recordLevel(
    String levelId, {
    required int stars,
    required int moves,
    required Duration time,
  }) {
    final old = _levels[levelId];
    final best = old == null
        ? (stars: stars, moves: moves, time: time)
        : (
            stars: max(stars, old.stars),
            moves: min(moves, old.moves),
            time: time < old.time ? time : old.time,
          );
    if (best == old) return _lastWrite;
    _levels[levelId] = best;
    return _changed();
  }

  @override
  DailyRecord? dailyRecord(String date) => _daily[date];

  @override
  Future<void> recordDaily(
    String date, {
    required int moves,
    required Duration time,
  }) {
    if (_daily.containsKey(date)) return _lastWrite;
    _daily[date] = (moves: moves, time: time);
    return _changed();
  }

  StreakState get _streakToday => advanceStreak(
    _streak,
    solved: _daily.keys.toSet(),
    today: _now(),
    playing: dailyDate,
  );

  @override
  Set<String> get solvedDates => Set.unmodifiable(_daily.keys);

  @override
  Set<String> get frozenDates => Set.unmodifiable(_streakToday.frozen);

  Set<String> get _covered => {..._daily.keys, ..._streakToday.frozen};

  // An unfinished Daily Game of an earlier date may still be solved, so
  // the Streak stands as of that date.
  @override
  int get streak =>
      currentStreak(_covered, DateTime.tryParse(dailyDate ?? '') ?? _now());

  @override
  int get longestStreak => longestRun(_covered);

  @override
  int get streakFreezes => _streakToday.freezes;

  String get _today => dateKey(_now());

  int get _hintsUsedToday => switch (_hints) {
    (:final day, :final used) when day == _today => used,
    _ => 0,
  };

  @override
  int get hintsLeft => (AppConfig.freeHintsPerDay - _hintsUsedToday).clamp(
    0,
    AppConfig.freeHintsPerDay,
  );

  @override
  Future<void> useHint() {
    if (hintsLeft == 0) return _lastWrite;
    _hints = (day: _today, used: _hintsUsedToday + 1);
    return _changed();
  }

  Future<void> _changed() {
    _streak = _streakToday;
    notifyListeners();
    final data = jsonEncode({
      'inProgress': _inProgress,
      'settings': _settings.toJson(),
      if (_hints case (:final day, :final used))
        'hints': {'day': day, 'used': used},
      'journey': {
        for (final MapEntry(:key, :value) in _levels.entries)
          key: {
            'stars': value.stars,
            'moves': value.moves,
            'timeMs': value.time.inMilliseconds,
          },
      },
      'daily': {
        for (final MapEntry(:key, :value) in _daily.entries)
          key: {'moves': value.moves, 'timeMs': value.time.inMilliseconds},
      },
      'streak': {
        'freezes': _streak.freezes,
        'frozen': _streak.frozen.toList(),
        'checked': _streak.checked,
      },
    });
    final text = jsonEncode({
      'version': version,
      'checksum': fnv1a32(data),
      'data': data,
    });
    // One write at a time, in order; each carries the state of its own call.
    return _lastWrite = _lastWrite.then((_) => _write(text));
  }

  Future<void> _write(String text) async {
    try {
      // Only a save known to be good may replace the last good one. It is
      // copied, not moved, so the save file itself is never missing.
      if (_lastGood case final good?) await _files.write(_backup, good);
      await _files.write(_temp, text);
      await _files.rename(_temp, _main);
      _lastGood = text;
    } on Exception catch (error, stack) {
      // A full disk must not stop the Game; the next Slide tries again.
      FlutterError.reportError(
        FlutterErrorDetails(exception: error, stack: stack, library: 'save'),
      );
    }
  }

  /// The contents of a save file, or null when it is missing, corrupt or
  /// from another version.
  static _SaveData? _decode(String? text) {
    if (text == null) return null;
    try {
      final file = jsonDecode(text) as Map<String, dynamic>;
      final data = file['data'] as String;
      if (file['version'] != version || file['checksum'] != fnv1a32(data)) {
        return null;
      }
      final decoded = jsonDecode(data) as Map<String, dynamic>;
      final games = decoded['inProgress'] as Map<String, dynamic>;
      return (
        inProgress: {
          for (final MapEntry(:key, :value) in games.entries)
            if (Mode.values.asNameMap().containsKey(key))
              key: _checked(value as Map<String, dynamic>),
        },
        // Saves from before Settings existed have none.
        settings: Settings.fromJson(
          decoded['settings'] as Map<String, dynamic>? ?? const {},
        ),
        hints: switch (decoded['hints']) {
          {'day': final String day, 'used': final int used} => (
            day: day,
            used: used,
          ),
          _ => null,
        },
        levels: {
          if (decoded['journey'] case final Map<String, dynamic> journey)
            for (final MapEntry(:key, :value) in journey.entries)
              if (value case {
                'stars': final int stars,
                'moves': final int moves,
                'timeMs': final int timeMs,
              })
                key: (
                  stars: stars,
                  moves: moves,
                  time: Duration(milliseconds: timeMs),
                ),
        },
        daily: {
          if (decoded['daily'] case final Map<String, dynamic> daily)
            for (final MapEntry(:key, :value) in daily.entries)
              if (value case {
                'moves': final int moves,
                'timeMs': final int timeMs,
              })
                key: (moves: moves, time: Duration(milliseconds: timeMs)),
        },
        streak: switch (decoded['streak']) {
          {
            'freezes': final int freezes,
            'frozen': final List<dynamic> frozen,
            'checked': final String? checked,
          } =>
            (
              freezes: freezes.clamp(0, maxStreakFreezes),
              frozen: frozen.whereType<String>().toSet(),
              checked: checked,
            ),
          _ => noStreak,
        },
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Map<String, dynamic> _checked(Map<String, dynamic> game) {
    Game.fromJson(game);
    game['levelId'] as String?;
    game['date'] as String?;
    return game;
  }
}
