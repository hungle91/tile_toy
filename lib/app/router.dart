import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../core/progress/save_service.dart';
import '../features/daily/daily_screen.dart';
import '../features/game/game_controller.dart';
import '../features/game/game_screen.dart';
import '../features/game/results_screen.dart';
import '../features/home/home_screen.dart';
import '../features/journey/journey_screen.dart';
import '../features/journey/level.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import 'tab_scaffold.dart';

/// Five tabs inside the tab bar, Settings inside the Home tab; the Game
/// and Results screens outside it, so the bar is hidden while playing.
GoRouter buildRouter({
  required Future<ui.Image> picture,
  required SaveService save,
  List<Level> levels = const [],
  HintSolver solveHint = solveHintInIsolate,
  DateTime Function() now = DateTime.now,
}) {
  Level? openLevel(String id) {
    final index = levels.indexWhere((level) => level.id == id);
    return index >= 0 && isLevelOpen(levels, index, save)
        ? levels[index]
        : null;
  }

  StatefulShellBranch comingSoon(
    String path,
    String Function(AppLocalizations) title,
  ) => StatefulShellBranch(
    routes: [
      GoRoute(
        path: path,
        builder: (context, state) =>
            ComingSoonScreen(title: title(AppLocalizations.of(context)!)),
      ),
    ],
  );

  return GoRouter(
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => TabScaffold(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/',
                builder: (context, state) =>
                    HomeScreen(picture: picture, save: save, now: now),
                // Inside the Home tab, so the tab bar or rail stays.
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (context, state) => SettingsScreen(save: save),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/journey',
                builder: (context, state) =>
                    JourneyScreen(levels: levels, save: save, picture: picture),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/daily',
                builder: (context, state) => DailyScreen(save: save, now: now),
              ),
            ],
          ),
          comingSoon('/photos', (l10n) => l10n.tabPhotos),
          comingSoon('/toy-box', (l10n) => l10n.tabToyBox),
        ],
      ),
      GoRoute(
        path: '/game/:size',
        redirect: (context, state) =>
            shuffleMovesBySize.containsKey(
              int.tryParse(state.pathParameters['size']!),
            )
            ? null
            : '/',
        // Home passes the unfinished Game to continue; without one, a new
        // Quick play Game starts.
        builder: (context, state) => GameScreen(
          mode: Mode.quickPlay,
          game: switch (state.extra) {
            final Game unfinished => unfinished,
            _ => startGame(int.parse(state.pathParameters['size']!)),
          },
          save: save,
          picture: picture,
          solveHint: solveHint,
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
          return GameScreen(
            // A new Level is a new screen, even when it replaces another.
            key: ValueKey(level.id),
            mode: Mode.journey,
            level: level,
            game: save.journeyLevelId == level.id
                ? save.unfinished(Mode.journey)!
                : level.start(),
            save: save,
            picture: picture,
            solveHint: solveHint,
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
          return GameScreen(
            key: ValueKey(date),
            mode: Mode.daily,
            dailyDate: date,
            game: save.dailyDate == date
                ? save.unfinished(Mode.daily)!
                : startDailyGame(DateTime.parse(date)),
            save: save,
            picture: picture,
            solveHint: solveHint,
          );
        },
      ),
      GoRoute(
        path: '/results',
        // The result only lives in memory; without one, go Home.
        redirect: (context, state) => state.extra is GameResult ? null : '/',
        builder: (context, state) => ResultsScreen(
          result: state.extra! as GameResult,
          scratches: save.settings.scratches,
          levels: levels,
        ),
      ),
    ],
  );
}
