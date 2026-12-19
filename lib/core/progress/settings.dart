import '../../features/shell/shell_color.dart';

/// The player's choices on the Settings screen.
class Settings {
  /// The [language] that follows the device's language.
  static const deviceLanguage = 'device';

  const Settings({
    this.sound = true,
    this.haptics = true,
    this.tileNumbers = false,
    this.scratches = true,
    this.language = deviceLanguage,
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
      language: switch (json['language']) {
        final String value => value,
        _ => defaults.language,
      },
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

  /// The language tag of a supported locale, or [deviceLanguage]. An unknown
  /// tag also follows the device; see `localeOfLanguage`.
  final String language;

  /// The color of the toy's shell. Only an unlocked color is kept.
  final ShellColor shellColor;

  Settings copyWith({
    bool? sound,
    bool? haptics,
    bool? tileNumbers,
    bool? scratches,
    String? language,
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
    'language': language,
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
