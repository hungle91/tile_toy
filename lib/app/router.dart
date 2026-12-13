import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';

import '../features/game/game_controller.dart';
import '../features/game/game_screen.dart';
import '../features/game/results_screen.dart';
import '../features/home/home_screen.dart';
import '../l10n/app_localizations.dart';
import 'tab_scaffold.dart';

/// Five tabs inside the tab bar; the Game and Results screens outside it,
/// so the bar is hidden while playing.
GoRouter buildRouter({required Future<ui.Image> picture}) {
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
                builder: (context, state) => HomeScreen(picture: picture),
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
        builder: (context, state) => GameScreen(
          size: int.parse(state.pathParameters['size']!),
          picture: picture,
        ),
      ),
      GoRoute(
        path: '/results',
        // The result only lives in memory; without one, go Home.
        redirect: (context, state) => state.extra is GameResult ? null : '/',
        builder: (context, state) =>
            ResultsScreen(result: state.extra! as GameResult),
      ),
    ],
  );
}
