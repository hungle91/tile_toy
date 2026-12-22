import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app/app.dart';
import 'app/router.dart';
import 'app/toast.dart';
import 'core/analytics/analytics_service.dart';
import 'core/analytics/firebase_analytics_service.dart';
import 'core/config.dart';
import 'core/feedback/game_feedback.dart';
import 'core/feedback/platform_haptic_service.dart';
import 'core/feedback/soloud_audio_service.dart';
import 'core/images/puzzle_images.dart';
import 'core/monetization/ads_service.dart';
import 'core/monetization/full_version.dart';
import 'core/monetization/google_ad_platform.dart';
import 'core/monetization/in_app_purchase_store.dart';
import 'core/progress/file_store.dart';
import 'core/progress/save_service.dart';
import 'core/reminders/local_reminder_service.dart';
import 'core/reminders/reminders.dart';
import 'core/widgets/room_background.dart';
import 'features/journey/level.dart';
import 'features/legal/legal_loader.dart';
import 'features/photo_import/collection.dart';
import 'features/photo_import/photo_source.dart';
import 'features/photo_import/photo_store.dart';
import 'features/share/share_image.dart';
import 'features/shell/shell_unlock_watcher.dart';

/// The composition root: everything shared is created here and passed down
/// through constructors.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ImagePickerPhotoSource.discardLostPhoto();
  await clearSharedImages(await getTemporaryDirectory());
  final support = await getApplicationSupportDirectory();
  // Before the consent form, so Firebase hears the player's choice.
  final firebase = await FirebaseAnalyticsService.start();
  final AnalyticsService analytics = firebase == null
      ? const NoopAnalyticsService()
      : ConsentGatedAnalytics(firebase);
  final save = await FileSaveService.load(
    DirectoryFileStore(support),
    analytics: analytics,
  );
  final photoStore = await FilePhotoStore.open(support);
  await syncCollection(save, photoStore);
  final stages = await loadStages(rootBundle.loadString);
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  // Lives as long as the app.
  final watcher = ShellUnlockWatcher(
    save: save,
    stages: stages,
    announce: (color) => showShellToast(messengerKey, color),
  );
  // Listens before runApp, so a purchase that completes at launch is not
  // missed.
  final fullVersion = FullVersion(
    store: InAppPurchaseStore(),
    save: save,
    announce: () => showFullVersionToast(messengerKey),
    analytics: analytics,
  );
  final ads = AdsService(
    platform: GoogleAdPlatform(),
    save: save,
    analytics: analytics,
  );
  followConsent(analytics, ads.consent);
  // Lives as long as the app.
  final room = RoomOfTheDay();
  final images = PuzzleImages(rootBundle.load);
  final reminders = Reminders(save: save, service: LocalReminderService());
  runApp(
    TileToyApp(
      save: save,
      messengerKey: messengerKey,
      router: buildRouter(
        picture: images.full(AppConfig.quickPlayImageId),
        images: images,
        feedback: GameFeedback(
          audio: SoloudAudioService(),
          haptics: PlatformHapticService(),
          settings: () => save.settings,
        ),
        save: save,
        fullVersion: fullVersion,
        ads: ads,
        analytics: analytics,
        photoStore: photoStore,
        legal: LegalLoader(
          cache: DirectoryFileStore(Directory('${support.path}/legal')),
        ),
        stages: stages,
        photos: ImagePickerPhotoSource(),
        room: room,
        reminders: reminders,
      ),
    ),
  );
  // The toast host exists from the first frame on. The store check and the
  // consent form are not awaited: both may be slow or offline.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    watcher.check();
    fullVersion.launch();
    ads.start();
    reminders.start();
  });
}
