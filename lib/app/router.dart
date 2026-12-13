import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';

import '../core/progress/save_service.dart';
import '../features/game/game_controller.dart';
import '../features/game/game_screen.dart';
import '../features/game/results_screen.dart';
import '../features/home/home_screen.dart';
import '../features/settings/settings_screen.dart';
import '../l10n/app_localizations.dart';
import 'tab_scaffold.dart';

/// Five tabs inside the tab bar, Settings inside the Home tab; the Game
/// and Results screens outside it, so the bar is hidden while playing.
GoRouter buildRouter({
  required Future<ui.Image> picture,
  required SaveService save,
  HintSolver solveHint = solveHintInIsolate,
}) {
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
                    HomeScreen(picture: picture, save: save),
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
          comingSoon('/journey', (l10n) => l10n.tabJourney),
          comingSoon('/daily', (l10n) => l10n.tabDaily),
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
        builder: (context, state) {
          final (:mode, :game) = switch (state.extra) {
            final UnfinishedGame unfinished => unfinished,
            _ => (
              mode: Mode.quickPlay,
              game: startGame(int.parse(state.pathParameters['size']!)),
            ),
          };
          return GameScreen(
            mode: mode,
            game: game,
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
        ),
      ),
    ],
  );
}
