import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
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
  const HomeScreen({super.key, required this.picture});

  final Future<ui.Image> picture;

  static const _sceneHeight = 320.0;
  static const _toyWidth = 150.0;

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
            child: ExcludeSemantics(
              child: IgnorePointer(
                child: Stack(
                  children: [
                    const Positioned.fill(child: DeskScene()),
                    Align(
                      alignment: const Alignment(0, 0.8),
                      child: SizedBox(
                        width: _toyWidth,
                        child: FutureBuilder(
                          future: picture,
                          builder: (context, snapshot) => ToyShell(
                            color: ShellColor.yellow,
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
                  ],
                ),
              ),
            ),
          ),
          // The card list. Continue, Daily and Journey cards join it as
          // those features are built.
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.contentMaxWidth,
                ),
                child: AppCard(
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
                                onPressed: () => context.push('/game/$size'),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
