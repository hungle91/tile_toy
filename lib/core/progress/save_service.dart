import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../features/shell/shell_style.dart';
import '../analytics/analytics_event.dart';
import '../analytics/analytics_service.dart';
import '../config.dart';
import 'file_store.dart';
import 'settings.dart';

/// A way to reach a Puzzle from Home. Each keeps at most one unfinished Game.
enum Mode { quickPlay, journey, daily, myPhotos }

/// [levelId] is the Level a Journey Game plays; [date] is the date of the
/// Daily Puzzle a Daily Game plays; [photoId] is the Photo a My Photos Game
/// plays.
typedef UnfinishedGame = ({
  Mode mode,
  Game game,
  String? levelId,
  String? date,
  String? photoId,
});

/// Where the Hint being used comes from: today's free allowance, a rewarded
/// ad, or the Full Version.
enum HintSource { free, rewarded, premium }

/// The first solve of a Daily Puzzle.
typedef DailyRecord = ({int moves, Duration time});

/// The best results on a solved Level, each kept on its own.
typedef LevelRecord = ({int stars, int moves, Duration time});

/// The best Moves and the best time on a Photo at one board size, each kept
/// on its own.
typedef PhotoRecord = ({int moves, Duration time});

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

  /// The Photo of the unfinished My Photos Game, or null.
  String? get photoGameId;

  /// Keeps [game] as the unfinished Game of [mode], replacing any other.
  /// A Journey Game comes with the id of its Level, a Daily Game with the
  /// date of its Puzzle, a My Photos Game with the id of its Photo.
  Future<void> saveGame(
    Mode mode,
    Game game, {
    String? levelId,
    String? date,
    String? photoId,
  });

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

  /// Adds one Streak freeze. Nothing happens with [maxStreakFreezes] held.
  Future<void> grantStreakFreeze();

  /// Hints left in today's allowance, or null when they are unlimited.
  int? get hintsLeft;

  /// Where the next Hint comes from.
  HintSource get hintSource;

  /// Spends one Hint of today's allowance. Unlimited Hints are not spent.
  Future<void> useHint();

  /// Adds [AppConfig.rewardedHints] to today's allowance.
  Future<void> grantHints();

  /// The ids of the Photos in My Collection, newest first. Each names the
  /// Photo's file.
  List<String> get photos;

  /// New Photos My Collection still takes today, or null when it takes any
  /// number. The only place the free allowance is checked.
  int? get photosLeftToday;

  /// Adds one Photo to today's allowance.
  Future<void> grantPhoto();

  /// Adds the Photo [id] to My Collection. False, and nothing added, when
  /// today's allowance is spent.
  Future<bool> addPhoto(String id);

  /// The best results on Photo [id] at [size], or null before a solve.
  PhotoRecord? photoRecord(String id, int size);

  /// Counts a solved Game on Photo [id] at [size]. Bests only ever get
  /// better.
  Future<void> recordPhoto(
    String id,
    int size, {
    required int moves,
    required Duration time,
  });

  /// Takes Photo [id] out of My Collection with its records and its
  /// unfinished Game. Today's allowance stays spent.
  Future<void> removePhoto(String id);

  /// The ids of the Photos solved at least once, kept after a Photo is
  /// removed.
  Set<String> get solvedPhotoIds;

  /// The shells the player owns. Yellow always, the rest for good.
  Set<ShellStyle> get unlockedShells;

  /// Unlocked shells the player has not been told about yet.
  Set<ShellStyle> get unannouncedShells;

  /// Unlocks [style]. Nothing happens when it is already unlocked.
  Future<void> unlockShell(ShellStyle style);

  Future<void> markShellAnnounced(ShellStyle style);

  /// Whether the player owns the Full Version. Once true, it stays true.
  bool get fullVersion;

  /// Grants the Full Version and unlocks the Transparent shell with it.
  Future<void> grantFullVersion();

  /// Whether the player has won the First Game. Once true, it stays
  /// true.
  bool get firstGameDone;

  Future<void> finishFirstGame();

  /// Whether the tip for the first 5x5 has been shown. Once true, it stays
  /// true.
  bool get fiveByFiveTipSeen;

  Future<void> markFiveByFiveTipSeen();

  /// Whether the player has ever opened the enlarged preview. Until then a
  /// tip points at it. Once true, it stays true.
  bool get previewOpened;

  Future<void> markPreviewOpened();

  /// Whether the player has answered the offer of Reminders, or turned them
  /// on in Settings. Once true, it stays true.
  bool get reminderAsked;

  Future<void> markReminderAsked();

  /// When the app first ran on this device, or on the device whose save was
  /// restored.
  DateTime get firstLaunch;
}

/// A free allowance on one calendar day, written as yyyy-mm-dd: how much of
/// it was used, and how much rewarded ads added.
typedef _Allowance = ({String day, int used, int bonus});

typedef _SaveData = ({
  Map<String, Map<String, dynamic>> inProgress,
  Settings settings,
  _Allowance? hints,
  Map<String, LevelRecord> levels,
  Map<String, DailyRecord> daily,
  StreakState streak,
  Map<String, Map<int, PhotoRecord>> photos,
  _Allowance? photosAdded,
  Set<String> solvedPhotos,
  Set<ShellStyle> unlockedShells,
  Set<ShellStyle> unannouncedShells,
  bool fullVersion,
  bool firstGameDone,
  bool fiveByFiveTipSeen,
  bool previewOpened,
  bool reminderAsked,
  DateTime? firstLaunch,
});

/// Keeps the save as one JSON file with a version and a checksum, next to a
/// `.bak` copy of the last good save.
class FileSaveService extends ChangeNotifier implements SaveService {
  FileSaveService._(
    this._files,
    _SaveData data,
    this._lastGood,
    this._now,
    this._analytics,
  ) : _inProgress = data.inProgress,
      _settings = data.settings,
      _hints = data.hints,
      _levels = data.levels,
      _daily = data.daily,
      _streak = data.streak,
      _photos = data.photos,
      _photosAdded = data.photosAdded,
      _solvedPhotos = data.solvedPhotos,
      _unlockedShells = data.unlockedShells,
      _unannouncedShells = data.unannouncedShells,
      _fullVersion = data.fullVersion,
      _firstGameDone = data.firstGameDone,
      _fiveByFiveTipSeen = data.fiveByFiveTipSeen,
      _previewOpened = data.previewOpened,
      _reminderAsked = data.reminderAsked,
      firstLaunch = data.firstLaunch ?? _now();

  static const version = 1;
  static const _main = 'save.json';
  static const _temp = '$_main.tmp';
  static const _backup = '$_main.bak';

  /// The only files the OS backup rules may include.
  static const backedUpFiles = [_main, _backup];

  /// Reads the save, falling back to the `.bak` copy, then to a fresh start.
  /// [now] is the device's clock; the Hint allowance resets on its date.
  static Future<FileSaveService> load(
    FileStore files, {
    DateTime Function() now = DateTime.now,
    AnalyticsService analytics = const NoopAnalyticsService(),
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
            photos: {},
            photosAdded: null,
            solvedPhotos: {},
            unlockedShells: {},
            unannouncedShells: {},
            fullVersion: false,
            firstGameDone: false,
            fiveByFiveTipSeen: false,
            previewOpened: false,
            reminderAsked: false,
            firstLaunch: null,
          ),
      main == null ? null : text,
      now,
      analytics,
    );
    // The first run marks today, so the next Monday adds a Streak freeze.
    // Older saves also get their first launch written.
    if (save._streak.checked == null || data?.firstLaunch == null) {
      await save._changed();
    }
    return save;
  }

  final FileStore _files;
  final DateTime Function() _now;
  final AnalyticsService _analytics;

  /// Game JSON by Mode name, least recently saved first.
  final Map<String, Map<String, dynamic>> _inProgress;

  Settings _settings;
  _Allowance? _hints;
  final Map<String, LevelRecord> _levels;
  final Map<String, DailyRecord> _daily;

  /// The Streak as last saved; [_streakToday] brings it up to today.
  StreakState _streak;

  /// Records by board size, per Photo id, oldest Photo first.
  final Map<String, Map<int, PhotoRecord>> _photos;
  _Allowance? _photosAdded;
  final Set<String> _solvedPhotos;

  /// The unlocked shells besides Yellow.
  final Set<ShellStyle> _unlockedShells;
  final Set<ShellStyle> _unannouncedShells;
  bool _fullVersion;
  bool _firstGameDone;
  bool _fiveByFiveTipSeen;
  bool _previewOpened;
  bool _reminderAsked;

  @override
  final DateTime firstLaunch;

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
      photoId: _inProgress[mode.name]!['photoId'] as String?,
    );
  }

  @override
  String? get journeyLevelId =>
      _inProgress[Mode.journey.name]?['levelId'] as String?;

  @override
  String? get dailyDate => _inProgress[Mode.daily.name]?['date'] as String?;

  @override
  String? get photoGameId =>
      _inProgress[Mode.myPhotos.name]?['photoId'] as String?;

  @override
  Future<void> saveGame(
    Mode mode,
    Game game, {
    String? levelId,
    String? date,
    String? photoId,
  }) {
    // Removed first, so the Mode moves to the end: the most recent.
    _inProgress.remove(mode.name);
    // Through JSON text, so later Slides cannot reach the saved copy.
    _inProgress[mode.name] = jsonDecode(
      jsonEncode({
        ...game.toJson(),
        'levelId': ?levelId,
        'date': ?date,
        'photoId': ?photoId,
      }),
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
    if (!unlockedShells.contains(settings.shellStyle)) {
      settings = settings.copyWith(shellStyle: _settings.shellStyle);
    }
    if (settings == _settings) return _lastWrite;
    if (settings.shellStyle != _settings.shellStyle) {
      _analytics.log(
        AnalyticsEvent.shellChange(style: settings.shellStyle.name),
      );
    }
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

  /// [allowance] as of today: yesterday's use and rewards are gone.
  _Allowance _onToday(_Allowance? allowance) =>
      allowance != null && allowance.day == _today
      ? allowance
      : (day: _today, used: 0, bonus: 0);

  /// What is left of a daily [free] allowance, or null with the Full
  /// Version, which has none.
  int? _left(int free, _Allowance? allowance) {
    if (_fullVersion) return null;
    final (day: _, :used, :bonus) = _onToday(allowance);
    return (free + bonus - used).clamp(0, free + bonus);
  }

  _Allowance _spend(_Allowance? allowance) {
    final (:day, :used, :bonus) = _onToday(allowance);
    return (day: day, used: used + 1, bonus: bonus);
  }

  _Allowance _reward(_Allowance? allowance, int amount) {
    final (:day, :used, :bonus) = _onToday(allowance);
    return (day: day, used: used, bonus: bonus + amount);
  }

  @override
  int? get hintsLeft => _left(AppConfig.freeHintsPerDay, _hints);

  @override
  HintSource get hintSource => _fullVersion
      ? HintSource.premium
      : _onToday(_hints).used < AppConfig.freeHintsPerDay
      ? HintSource.free
      : HintSource.rewarded;

  @override
  Future<void> useHint() {
    if (hintsLeft case null || 0) return _lastWrite;
    _hints = _spend(_hints);
    return _changed();
  }

  @override
  Future<void> grantHints() {
    _hints = _reward(_hints, AppConfig.rewardedHints);
    return _changed();
  }

  @override
  Future<void> grantStreakFreeze() {
    _advanceStreak();
    final (:freezes, :frozen, :checked) = _streak;
    if (freezes >= maxStreakFreezes) return _lastWrite;
    _streak = (freezes: freezes + 1, frozen: frozen, checked: checked);
    return _changed();
  }

  @override
  List<String> get photos => _photos.keys.toList().reversed.toList();

  @override
  int? get photosLeftToday => _left(AppConfig.freePhotosPerDay, _photosAdded);

  @override
  Future<void> grantPhoto() {
    _photosAdded = _reward(_photosAdded, 1);
    return _changed();
  }

  @override
  Future<bool> addPhoto(String id) async {
    if (photosLeftToday == 0 || _photos.containsKey(id)) return false;
    _photos[id] = {};
    _photosAdded = _spend(_photosAdded);
    await _changed();
    return true;
  }

  @override
  PhotoRecord? photoRecord(String id, int size) => _photos[id]?[size];

  @override
  Future<void> recordPhoto(
    String id,
    int size, {
    required int moves,
    required Duration time,
  }) {
    final records = _photos[id];
    if (records == null) return _lastWrite;
    final old = records[size];
    final best = old == null
        ? (moves: moves, time: time)
        : (
            moves: min(moves, old.moves),
            time: time < old.time ? time : old.time,
          );
    if (best == old) return _lastWrite;
    _solvedPhotos.add(id);
    records[size] = best;
    return _changed();
  }

  @override
  Future<void> removePhoto(String id) {
    final removed = _photos.remove(id) != null;
    final playing = photoGameId == id;
    if (playing) _inProgress.remove(Mode.myPhotos.name);
    if (!removed && !playing) return _lastWrite;
    return _changed();
  }

  @override
  Set<String> get solvedPhotoIds => Set.unmodifiable(_solvedPhotos);

  @override
  Set<ShellStyle> get unlockedShells => {ShellStyle.yellow, ..._unlockedShells};

  @override
  Set<ShellStyle> get unannouncedShells => Set.unmodifiable(_unannouncedShells);

  @override
  Future<void> unlockShell(ShellStyle style) {
    if (unlockedShells.contains(style)) return _lastWrite;
    _unlockedShells.add(style);
    _unannouncedShells.add(style);
    return _changed();
  }

  @override
  Future<void> markShellAnnounced(ShellStyle style) {
    if (!_unannouncedShells.remove(style)) return _lastWrite;
    return _changed();
  }

  @override
  bool get fullVersion => _fullVersion;

  @override
  Future<void> grantFullVersion() {
    if (_fullVersion) return _lastWrite;
    _fullVersion = true;
    if (_unlockedShells.add(ShellStyle.transparent)) {
      _unannouncedShells.add(ShellStyle.transparent);
    }
    return _changed();
  }

  @override
  bool get firstGameDone => _firstGameDone;

  @override
  Future<void> finishFirstGame() {
    if (_firstGameDone) return _lastWrite;
    _firstGameDone = true;
    return _changed();
  }

  @override
  bool get fiveByFiveTipSeen => _fiveByFiveTipSeen;

  @override
  Future<void> markFiveByFiveTipSeen() {
    if (_fiveByFiveTipSeen) return _lastWrite;
    _fiveByFiveTipSeen = true;
    return _changed();
  }

  @override
  bool get previewOpened => _previewOpened;

  @override
  Future<void> markPreviewOpened() {
    if (_previewOpened) return _lastWrite;
    _previewOpened = true;
    return _changed();
  }

  @override
  bool get reminderAsked => _reminderAsked;

  @override
  Future<void> markReminderAsked() {
    if (_reminderAsked) return _lastWrite;
    _reminderAsked = true;
    return _changed();
  }

  /// Brings the saved Streak up to today, and reports each Streak it lost on
  /// the way.
  void _advanceStreak() {
    final before = _streak;
    _streak = _streakToday;
    for (final length in _streaksLost(before, _streak, _daily.keys.toSet())) {
      _analytics.log(AnalyticsEvent.streakLost(streakLength: length));
    }
  }

  Future<void> _changed() {
    _advanceStreak();
    notifyListeners();
    final data = jsonEncode({
      'inProgress': _inProgress,
      'settings': _settings.toJson(),
      if (_hints case (:final day, :final used, :final bonus))
        'hints': {'day': day, 'used': used, 'bonus': bonus},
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
      'photos': {
        for (final MapEntry(:key, :value) in _photos.entries)
          key: {
            for (final MapEntry(key: size, value: best) in value.entries)
              '$size': {
                'moves': best.moves,
                'timeMs': best.time.inMilliseconds,
              },
          },
      },
      if (_photosAdded case (:final day, :final used, :final bonus))
        'photosAdded': {'day': day, 'added': used, 'bonus': bonus},
      'solvedPhotos': _solvedPhotos.toList(),
      'shells': {
        'unlocked': [for (final style in _unlockedShells) style.name],
        'unannounced': [for (final style in _unannouncedShells) style.name],
      },
      'fullVersion': _fullVersion,
      'firstGameDone': _firstGameDone,
      'fiveByFiveTipSeen': _fiveByFiveTipSeen,
      'previewOpened': _previewOpened,
      'reminderAsked': _reminderAsked,
      'firstLaunch': firstLaunch.toIso8601String(),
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
      Set<ShellStyle> styles(Object? names) => {
        if (names case final List<dynamic> names)
          for (final name in names) ?ShellStyle.values.asNameMap()[name],
      };
      final shells = decoded['shells'];
      final unlocked = styles(shells is Map ? shells['unlocked'] : null);
      final settings = Settings.fromJson(
        // Saves from before Settings existed have none.
        decoded['settings'] as Map<String, dynamic>? ?? const {},
      );
      final photos = <String, Map<int, PhotoRecord>>{
        if (decoded['photos'] case final Map<String, dynamic> photos)
          for (final MapEntry(:key, :value) in photos.entries)
            if (value case final Map<String, dynamic> records)
              key: {
                for (final MapEntry(key: size, :value) in records.entries)
                  if ((int.tryParse(size), value) case (
                    final int size,
                    {'moves': final int moves, 'timeMs': final int timeMs},
                  ))
                    size: (moves: moves, time: Duration(milliseconds: timeMs)),
              },
      };
      return (
        inProgress: {
          for (final MapEntry(:key, :value) in games.entries)
            if (Mode.values.asNameMap().containsKey(key) && _readable(value))
              key: value as Map<String, dynamic>,
        },
        settings: unlocked.contains(settings.shellStyle)
            ? settings
            : settings.copyWith(shellStyle: ShellStyle.yellow),
        hints: _allowance(decoded['hints'], 'used'),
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
        photos: photos,
        photosAdded: _allowance(decoded['photosAdded'], 'added'),
        // Saves from before solved Photos were kept count the Photos that
        // have a record.
        solvedPhotos: {
          if (decoded['solvedPhotos'] case final List<dynamic> ids)
            ...ids.whereType<String>(),
          for (final MapEntry(:key, :value) in photos.entries)
            if (value.isNotEmpty) key,
        },
        unlockedShells: unlocked,
        unannouncedShells: styles(shells is Map ? shells['unannounced'] : null),
        // Saves from before the Full Version existed have none.
        fullVersion: decoded['fullVersion'] == true,
        firstGameDone: decoded['firstGameDone'] == true,
        fiveByFiveTipSeen: decoded['fiveByFiveTipSeen'] == true,
        previewOpened: decoded['previewOpened'] == true,
        reminderAsked: decoded['reminderAsked'] == true,
        // Saves from before it was kept start it at this load.
        firstLaunch: switch (decoded['firstLaunch']) {
          final String text => DateTime.tryParse(text),
          _ => null,
        },
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  /// A saved allowance. Saves from before rewarded ads have no bonus.
  static _Allowance? _allowance(Object? json, String usedKey) {
    if (json case {'day': final String day}) {
      if (json[usedKey] case final int used) {
        final bonus = json['bonus'];
        return (day: day, used: used, bonus: bonus is int ? bonus : 0);
      }
    }
    return null;
  }

  /// Whether [game] loads. One that does not is dropped on its own, so the
  /// rest of the save survives, for example after the Shuffle version changes.
  static bool _readable(Object? game) {
    try {
      final json = game as Map<String, dynamic>;
      Game.fromJson(json);
      json['levelId'] as String?;
      json['date'] as String?;
      json['photoId'] as String?;
      return true;
    } on FormatException {
      return false;
    } on TypeError {
      return false;
    }
  }
}

/// The length of each Streak that ended between the dates [before] and
/// [after] checked: a date neither solved nor frozen, right after one that
/// was.
List<int> _streaksLost(
  StreakState before,
  StreakState after,
  Set<String> solved,
) {
  final first = DateTime.tryParse(before.checked ?? '');
  final end = after.checked;
  if (first == null || end == null) return const [];
  final covered = {...solved, ...after.frozen};
  final lost = <int>[];
  for (
    var day = first;
    dateKey(day).compareTo(end) < 0;
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    final previous = DateTime(day.year, day.month, day.day - 1);
    if (!covered.contains(dateKey(day)) &&
        covered.contains(dateKey(previous))) {
      lost.add(currentStreak(covered, previous));
    }
  }
  return lost;
}
