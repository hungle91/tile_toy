import '../../features/shell/shell_color.dart';

/// The language of the interface; [device] follows the device's language.
enum AppLanguage { device, vi, en }

/// The player's choices on the Settings screen.
class Settings {
  const Settings({
    this.sound = true,
    this.haptics = true,
    this.tileNumbers = false,
    this.scratches = true,
    this.language = AppLanguage.device,
    this.shellColor = ShellColor.yellow,
  });

  /// Reads what [toJson] wrote; a missing or unknown value keeps its default.
  factory Settings.fromJson(Map<String, dynamic> json) {
    const defaults = Settings();
    bool flag(String key, bool fallback) => switch (json[key]) {
      final bool value => value,
      _ => fallback,
    };
    return Settings(
      sound: flag('sound', defaults.sound),
      haptics: flag('haptics', defaults.haptics),
      tileNumbers: flag('tileNumbers', defaults.tileNumbers),
      scratches: flag('scratches', defaults.scratches),
      language:
          AppLanguage.values.asNameMap()[json['language']] ?? defaults.language,
      shellColor:
          ShellColor.values.asNameMap()[json['shellColor']] ??
          defaults.shellColor,
    );
  }

  final bool sound;
  final bool haptics;

  /// Each tile shows its number in a corner during a Game.
  final bool tileNumbers;

  /// Light scratches on the toy's shell.
  final bool scratches;
  final AppLanguage language;

  /// The color of the toy's shell. Only an unlocked color is kept.
  final ShellColor shellColor;

  Settings copyWith({
    bool? sound,
    bool? haptics,
    bool? tileNumbers,
    bool? scratches,
    AppLanguage? language,
    ShellColor? shellColor,
  }) => Settings(
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    tileNumbers: tileNumbers ?? this.tileNumbers,
    scratches: scratches ?? this.scratches,
    language: language ?? this.language,
    shellColor: shellColor ?? this.shellColor,
  );

  Map<String, dynamic> toJson() => {
    'sound': sound,
    'haptics': haptics,
    'tileNumbers': tileNumbers,
    'scratches': scratches,
    'language': language.name,
    'shellColor': shellColor.name,
  };

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.sound == sound &&
      other.haptics == haptics &&
      other.tileNumbers == tileNumbers &&
      other.scratches == scratches &&
      other.language == language &&
      other.shellColor == shellColor;

  @override
  int get hashCode =>
      Object.hash(sound, haptics, tileNumbers, scratches, language, shellColor);
}
