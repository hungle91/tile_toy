/// One event of the spec's Analytics events table. Parameters are never
/// null: an absent value is left out. No event carries a Photo's name, path
/// or contents.
class AnalyticsEvent {
  const AnalyticsEvent._(this.name, [this.params = const {}]);

  final String name;
  final Map<String, Object> params;

  factory AnalyticsEvent.tutorialComplete({required int durationS}) =>
      AnalyticsEvent._('tutorial_complete', {'duration_s': durationS});

  factory AnalyticsEvent.levelStart({
    required String mode,
    required int size,
    String? levelId,
  }) => AnalyticsEvent._('level_start', {
    'mode': mode,
    'size': size,
    'level_id': ?levelId,
  });

  factory AnalyticsEvent.levelComplete({
    required String mode,
    required int size,
    String? levelId,
    required int moves,
    required int timeS,
    int? stars,
    required int hintsUsed,
    required int undos,
  }) => AnalyticsEvent._('level_complete', {
    'mode': mode,
    'size': size,
    'level_id': ?levelId,
    'moves': moves,
    'time_s': timeS,
    'stars': ?stars,
    'hints_used': hintsUsed,
    'undos': undos,
  });

  factory AnalyticsEvent.levelQuit({
    required String mode,
    required int size,
    String? levelId,
    required int moves,
    required int timeS,
  }) => AnalyticsEvent._('level_quit', {
    'mode': mode,
    'size': size,
    'level_id': ?levelId,
    'moves': moves,
    'time_s': timeS,
  });

  /// [source] is free, rewarded or premium.
  factory AnalyticsEvent.hintUsed({
    required String mode,
    required int size,
    required String source,
  }) => AnalyticsEvent._('hint_used', {
    'mode': mode,
    'size': size,
    'source': source,
  });

  factory AnalyticsEvent.dailyComplete({
    required String date,
    required int size,
    required int moves,
    required int timeS,
    required int streak,
  }) => AnalyticsEvent._('daily_complete', {
    'date': date,
    'size': size,
    'moves': moves,
    'time_s': timeS,
    'streak': streak,
  });

  factory AnalyticsEvent.streakLost({required int streakLength}) =>
      AnalyticsEvent._('streak_lost', {'streak_length': streakLength});

  /// [source] is gallery or camera.
  factory AnalyticsEvent.photoImport({
    required int size,
    required String source,
  }) => AnalyticsEvent._('photo_import', {'size': size, 'source': source});

  factory AnalyticsEvent.shareResult({
    required String mode,
    required int size,
  }) => AnalyticsEvent._('share_result', {'mode': mode, 'size': size});

  factory AnalyticsEvent.shellChange({required String style}) =>
      AnalyticsEvent._('shell_change', {'style': style});

  /// [type] is interstitial or rewarded.
  factory AnalyticsEvent.adShown({
    required String type,
    required String placement,
  }) => AnalyticsEvent._('ad_shown', {'type': type, 'placement': placement});

  factory AnalyticsEvent.iapPurchase({required String productId}) =>
      AnalyticsEvent._('iap_purchase', {'product_id': productId});

  @override
  String toString() => '$name $params';
}
