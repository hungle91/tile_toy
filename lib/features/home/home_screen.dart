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

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.picture});

  final Future<ui.Image> picture;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The toy at rest, solved. It is decoration here.
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: FractionallySizedBox(
                      widthFactor: 0.6,
                      child: FutureBuilder(
                        future: picture,
                        builder: (context, snapshot) => ToyShell(
                          color: ShellColor.yellow,
                          preview: RawImage(image: snapshot.data),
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
                const SizedBox(height: AppSpace.s6),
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
                                onPressed: () => context.push('/game/$size'),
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
    );
  }
}
