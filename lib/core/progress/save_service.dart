import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:puzzle_core/puzzle_core.dart';

import 'file_store.dart';
import 'settings.dart';

/// A way to reach a Puzzle from Home. Each keeps at most one unfinished Game.
enum Mode { quickPlay }

typedef UnfinishedGame = ({Mode mode, Game game});

/// What the app remembers between launches. Listeners hear every change.
abstract interface class SaveService implements Listenable {
  /// A fresh copy of the unfinished Game of [mode], or null.
  Game? unfinished(Mode mode);

  /// The unfinished Game saved last, across all Modes.
  UnfinishedGame? get latestUnfinished;

  /// Keeps [game] as the unfinished Game of [mode], replacing any other.
  Future<void> saveGame(Mode mode, Game game);

  Future<void> clearGame(Mode mode);

  Settings get settings;

  Future<void> saveSettings(Settings settings);
}

typedef _SaveData = ({
  Map<String, Map<String, dynamic>> inProgress,
  Settings settings,
});

/// Keeps the save as one JSON file with a version and a checksum, next to a
/// `.bak` copy of the last good save.
class FileSaveService extends ChangeNotifier implements SaveService {
  FileSaveService._(this._files, _SaveData data, this._lastGood)
    : _inProgress = data.inProgress,
      _settings = data.settings;

  static const version = 1;
  static const _main = 'save.json';
  static const _temp = '$_main.tmp';
  static const _backup = '$_main.bak';

  /// Reads the save, falling back to the `.bak` copy, then to a fresh start.
  static Future<FileSaveService> load(FileStore files) async {
    final text = await files.read(_main);
    final main = _decode(text);
    final data = main ?? _decode(await files.read(_backup));
    return FileSaveService._(
      files,
      data ?? (inProgress: {}, settings: const Settings()),
      main == null ? null : text,
    );
  }

  final FileStore _files;

  /// Game JSON by Mode name, least recently saved first.
  final Map<String, Map<String, dynamic>> _inProgress;

  Settings _settings;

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
    return (mode: mode, game: unfinished(mode)!);
  }

  @override
  Future<void> saveGame(Mode mode, Game game) {
    // Removed first, so the Mode moves to the end: the most recent.
    _inProgress.remove(mode.name);
    // Through JSON text, so later Slides cannot reach the saved copy.
    _inProgress[mode.name] =
        jsonDecode(jsonEncode(game.toJson())) as Map<String, dynamic>;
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

  Future<void> _changed() {
    notifyListeners();
    final data = jsonEncode({
      'inProgress': _inProgress,
      'settings': _settings.toJson(),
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
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Map<String, dynamic> _checked(Map<String, dynamic> game) {
    Game.fromJson(game);
    return game;
  }
}
