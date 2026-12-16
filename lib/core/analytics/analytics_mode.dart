import '../progress/save_service.dart';

extension ModeAnalytics on Mode {
  String get analyticsName => switch (this) {
    Mode.quickPlay => 'quick_play',
    Mode.journey => 'journey',
    Mode.daily => 'daily',
    Mode.myPhotos => 'my_photos',
  };
}
