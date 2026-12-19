import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../core/analytics/analytics_service.dart';
import '../core/config.dart';
import '../core/feedback/game_feedback.dart';
import '../core/images/puzzle_images.dart';
import '../core/monetization/ads_service.dart';
import '../core/monetization/full_version.dart';
import '../core/progress/save_service.dart';
import '../core/reminders/reminders.dart';
import '../core/widgets/room_background.dart';
import '../features/daily/daily_image.dart';
import '../features/daily/daily_screen.dart';
import '../features/game/game_controller.dart';
import '../features/game/game_screen.dart';
import '../features/game/results_screen.dart';
import '../features/home/home_screen.dart';
import '../features/journey/journey_screen.dart';
import '../features/journey/level.dart';
import '../features/legal/legal_loader.dart';
import '../features/legal/legal_page.dart';
import '../features/photo_import/crop_screen.dart';
import '../features/photo_import/photo_screen.dart';
import '../features/photo_import/photo_source.dart';
import '../features/photo_import/photo_store.dart';
import '../features/photo_import/photos_screen.dart';
import '../features/settings/language_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/share/share_image.dart';
import '../features/shop/shop_screen.dart';
import '../features/toy_box/album_screen.dart';
import '../features/toy_box/albums.dart';
import '../features/toy_box/toy_box_screen.dart';
import 'tab_scaffold.dart';

/// Five tabs inside the tab bar, Settings and the Shop inside the Home tab;
/// the Game and Results screens outside it, so the bar is hidden while
/// playing.
GoRouter buildRouter({
  required Future<ui.Image> picture,
  required PuzzleImages images,
  required GameFeedback feedback,
  required SaveService save,
  required FullVersion fullVersion,
  required AdsService ads,
  required PhotoStore photoStore,
  required LegalLoader legal,
  AnalyticsService analytics = const NoopAnalyticsService(),
  List<Stage> stages = const [],
  HintSolver solveHint = solveHintInIsolate,
  Duration stuckAfter = AppConfig.stuckAfter,
  DateTime Function() now = DateTime.now,
  PhotoSource? photos,
  ShareImage? shareImage,
  ValueListenable<String>? room,
  Reminders? reminders,
}) {
  photos ??= ImagePickerPhotoSource();
  shareImage ??= shareThroughSheet();
  final dayRoom = room ?? ValueNotifier(roomBackgroundAsset(now()));
  Widget inRoom(Widget page) => RoomBackground(room: dayRoom, child: page);

  /// Where the Level with [id] sits in [stages], or null.
  ({int stage, int level})? locate(String id) {
    for (final (s, stage) in stages.indexed) {
      final l = stage.levels.indexWhere((level) => level.id == id);
      if (l >= 0) return (stage: s, level: l);
    }
    return null;
  }

  Level? openLevel(String id) => switch (locate(id)) {
    (:final stage, :final level)
        when isStageOpen(stages, stage, save) &&
            isLevelOpen(stages[stage].levels, level, save) =>
      stages[stage].levels[level],
    _ => null,
  };

  return GoRouter(
    initialLocation: save.firstGameDone ? '/' : '/first-game',
    routes: [
      // Before the tabs, whose /photos/:id would take these paths.
      GoRoute(
        path: '/photos/crop',
        // The picked photo only lives in memory; without one, go back to
        // Photos.
        redirect: (context, state) =>
            state.extra is PickedPhoto ? null : '/photos',
        builder: (context, state) {
          final picked = state.extra! as PickedPhoto;
          return inRoom(
            CropScreen(
              photo: picked.photo,
              source: picked.source,
              save: save,
              store: photoStore,
              analytics: analytics,
            ),
          );
        },
      ),
      GoRoute(
        path: '/photos/:id/game/:size',
        redirect: (context, state) =>
            save.photos.contains(state.pathParameters['id']) &&
                AppConfig.shuffleMovesBySize.containsKey(
                  int.tryParse(state.pathParameters['size']!),
                )
            ? null
            : '/photos',
        // The unfinished Game on this Photo continues when it has this size;
        // otherwise a new Game starts from a new random seed.
        builder: (context, state) {
          final id = state.pathParameters['id']!;
          final size = int.parse(state.pathParameters['size']!);
          final unfinished = save.photoGameId == id
              ? save.unfinished(Mode.myPhotos)
              : null;
          return inRoom(
            GameScreen(
              mode: Mode.myPhotos,
              photoId: id,
              resumed: unfinished?.size == size,
              game: unfinished?.size == size ? unfinished! : startGame(size),
              save: save,
              ads: ads,
              picture: photoStore.read(id),
              solveHint: solveHint,
              stuckAfter: stuckAfter,
              feedback: feedback,
              analytics: analytics,
            ),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabScaffold(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) => inRoom(
                  HomeScreen(
                    picture: picture,
                    photoStore: photoStore,
                    save: save,
                    ads: ads,
                    now: now,
                  ),
                ),
                // Inside the Home tab, so the tab bar or rail stays.
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => inRoom(
                      SettingsScreen(
                        save: save,
                        ads: ads,
                        reminders: reminders,
                      ),
                    ),
                    routes: [
                      GoRoute(
                        path: 'language',
                        builder: (context, state) =>
                            inRoom(LanguageScreen(save: save)),
                      ),
                      for (final document in LegalDocument.values)
                        GoRoute(
                          path: document.name,
                          builder: (context, state) {
                            final language =
                                state.uri.queryParameters['language'];
                            return inRoom(
                              LegalPage(
                                // Another language is another page.
                                key: ValueKey(language),
                                document: document,
                                loader: legal,
                                language: language,
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  GoRoute(
                    path: 'shop',
                    builder: (context, state) =>
                        inRoom(ShopScreen(fullVersion: fullVersion)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journey',
                builder: (context, state) => inRoom(
                  JourneyScreen(stages: stages, save: save, images: images),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/daily',
                builder: (context, state) => inRoom(
                  DailyScreen(save: save, now: now, images: images, ads: ads),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/photos',
                builder: (context, state) => inRoom(
                  PhotosScreen(
                    source: photos!,
                    save: save,
                    ads: ads,
                    store: photoStore,
                  ),
                ),
                routes: [
                  GoRoute(
                    path: ':id',
                    redirect: (context, state) =>
                        save.photos.contains(state.pathParameters['id'])
                        ? null
                        : '/photos',
                    builder: (context, state) => inRoom(
                      PhotoScreen(
                        id: state.pathParameters['id']!,
                        save: save,
                        store: photoStore,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/toy-box',
                builder: (context, state) =>
                    inRoom(ToyBoxScreen(stages: stages, save: save)),
                routes: [
                  GoRoute(
                    path: ':album',
                    redirect: (context, state) =>
                        albumByName(state.pathParameters['album']!) == null
                        ? '/toy-box'
                        : null,
                    builder: (context, state) => inRoom(
                      AlbumScreen(
                        album: albumByName(state.pathParameters['album']!)!,
                        stages: stages,
                        save: save,
                        images: images,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: '/game/:size',
        redirect: (context, state) =>
            AppConfig.shuffleMovesBySize.containsKey(
              int.tryParse(state.pathParameters['size']!),
            )
            ? null
            : '/',
        // Home passes the unfinished Game to continue; without one, a new
        // Quick play Game starts.
        builder: (context, state) => inRoom(
          GameScreen(
            mode: Mode.quickPlay,
            resumed: state.extra is Game,
            game: switch (state.extra) {
              final Game unfinished => unfinished,
              _ => startGame(int.parse(state.pathParameters['size']!)),
            },
            save: save,
            ads: ads,
            picture: picture,
            solveHint: solveHint,
            stuckAfter: stuckAfter,
            feedback: feedback,
            analytics: analytics,
          ),
        ),
      ),
      GoRoute(
        path: '/first-game',
        redirect: (context, state) => save.firstGameDone ? '/' : null,
        builder: (context, state) => inRoom(
          GameScreen(
            mode: null,
            game: startFirstGame(),
            save: save,
            ads: ads,
            picture: picture,
            feedback: feedback,
            analytics: analytics,
          ),
        ),
      ),
      GoRoute(
        path: '/level/:id',
        // Only a Level that exists and is open can be played.
        redirect: (context, state) =>
            openLevel(state.pathParameters['id']!) == null ? '/journey' : null,
        // The unfinished Journey Game continues when it is on this Level.
        builder: (context, state) {
          final level = openLevel(state.pathParameters['id']!)!;
          return inRoom(
            GameScreen(
              // A new Level is a new screen, even when it replaces another.
              key: ValueKey(level.id),
              mode: Mode.journey,
              level: level,
              resumed: save.journeyLevelId == level.id,
              game: save.journeyLevelId == level.id
                  ? save.unfinished(Mode.journey)!
                  : level.start(),
              save: save,
              ads: ads,
              picture: images.full(level.imageId),
              solveHint: solveHint,
              stuckAfter: stuckAfter,
              feedback: feedback,
              analytics: analytics,
            ),
          );
        },
      ),
      GoRoute(
        path: '/daily/:date',
        // Only today's Daily Puzzle and the unfinished one can be played.
        redirect: (context, state) {
          final date = state.pathParameters['date']!;
          return date == dateKey(now()) || date == save.dailyDate
              ? null
              : '/daily';
        },
        builder: (context, state) {
          final date = state.pathParameters['date']!;
          return inRoom(
            GameScreen(
              key: ValueKey(date),
              mode: Mode.daily,
              dailyDate: date,
              resumed: save.dailyDate == date,
              game: save.dailyDate == date
                  ? save.unfinished(Mode.daily)!
                  : startDailyGame(DateTime.parse(date)),
              save: save,
              ads: ads,
              picture: images.full(dailyImageId(date)),
              solveHint: solveHint,
              stuckAfter: stuckAfter,
              feedback: feedback,
              analytics: analytics,
            ),
          );
        },
      ),
      GoRoute(
        path: '/results',
        // The result only lives in memory; without one, go Home.
        redirect: (context, state) => state.extra is GameResult ? null : '/',
        builder: (context, state) {
          final result = state.extra! as GameResult;
          return inRoom(
            ResultsScreen(
              result: result,
              shareImage: shareImage!,
              ads: ads,
              analytics: analytics,
              reminders: reminders,
              scratches: save.settings.scratches,
              shellStyle: save.settings.shellStyle,
              levels: switch (result.level?.id) {
                final id? => switch (locate(id)) {
                  (:final stage, level: _) => stages[stage].levels,
                  null => const [],
                },
                null => const [],
              },
            ),
          );
        },
      ),
    ],
  );
}
