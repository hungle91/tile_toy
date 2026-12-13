import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../board/board_view.dart';
import '../game/game_controller.dart';
import '../shell/shell_color.dart';
import '../shell/toy_shell.dart';
import 'desk_scene.dart';

/// Home: the toy on the desk on top, then a scrolling list of cards.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.picture, required this.save});

  final Future<ui.Image> picture;
  final SaveService save;

  static const _sceneHeight = 320.0;
  static const _toyWidth = 150.0;

  /// Starts a new Quick play Game, asking first when one is unfinished.
  Future<void> _startQuickPlay(BuildContext context, int size) async {
    if (save.unfinished(Mode.quickPlay) != null) {
      final l10n = AppLocalizations.of(context)!;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => Dialog(
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.s6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s3,
              children: [
                Text(
                  l10n.newGameTitle,
                  style: AppText.heading,
                  textAlign: TextAlign.center,
                ),
                Text(
                  l10n.newGameBody,
                  style: AppText.caption,
                  textAlign: TextAlign.center,
                ),
                Row(
                  spacing: AppSpace.s3,
                  children: [
                    Expanded(
                      child: RaisedButton(
                        label: l10n.cancel,
                        onPressed: () => Navigator.pop(context, false),
                      ),
                    ),
                    Expanded(
                      child: RaisedButton(
                        label: l10n.newGame,
                        variant: RaisedButtonVariant.primary,
                        onPressed: () => Navigator.pop(context, true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (confirmed != true || !context.mounted) return;
      save.clearGame(Mode.quickPlay);
    }
    context.push('/game/$size');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      child: Column(
        children: [
          // The toy at rest on the desk, solved. It is decoration here, and
          // the scene runs up under the status bar.
          SizedBox(
            height: _sceneHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: Stack(
                        children: [
                          const Positioned.fill(child: DeskScene()),
                          Align(
                            alignment: const Alignment(0, 0.8),
                            child: SizedBox(
                              width: _toyWidth,
                              child: ListenableBuilder(
                                listenable: save,
                                builder: (context, _) => FutureBuilder(
                                  future: picture,
                                  builder: (context, snapshot) => ToyShell(
                                    color: ShellColor.yellow,
                                    scratches: save.settings.scratches,
                                    preview: RawImage(
                                      image: snapshot.data,
                                      fit: BoxFit.cover,
                                    ),
                                    board: BoardView(
                                      board: BoardState.solved(4),
                                      image: snapshot.data,
                                      onSlide: (_) => 0,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Align(
                    alignment: AlignmentDirectional.topEnd,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpace.s4),
                      child: AppIconButton(
                        icon: Icons.settings_rounded,
                        label: l10n.settings,
                        onPressed: () => context.go('/settings'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // The card list. Daily and Journey cards join it as those features
          // are built.
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.contentMaxWidth,
                ),
                child: Column(
                  spacing: AppSpace.s4,
                  children: [
                    ListenableBuilder(
                      listenable: save,
                      builder: (context, _) {
                        final unfinished = save.latestUnfinished;
                        if (unfinished == null) return const SizedBox.shrink();
                        final game = unfinished.game;
                        return AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.continueGame, style: AppText.heading),
                              const SizedBox(height: AppSpace.s1),
                              Text(
                                l10n.continueHint(
                                  game.size,
                                  game.moves,
                                  formatElapsed(game.elapsed),
                                ),
                                style: AppText.caption,
                              ),
                              const SizedBox(height: AppSpace.s4),
                              RaisedButton(
                                label: l10n.continueGame,
                                variant: RaisedButtonVariant.primary,
                                onPressed: () => context.push(
                                  '/game/${game.size}',
                                  extra: unfinished,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.quickPlay, style: AppText.heading),
                          const SizedBox(height: AppSpace.s1),
                          Text(l10n.quickPlayHint, style: AppText.caption),
                          const SizedBox(height: AppSpace.s4),
                          Row(
                            spacing: AppSpace.s3,
                            children: [
                              for (final size in shuffleMovesBySize.keys)
                                Expanded(
                                  child: RaisedButton(
                                    label: '${size}x$size',
                                    onPressed: () =>
                                        _startQuickPlay(context, size),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
