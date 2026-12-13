import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../shell/shell_color.dart';
import '../shell/toy_shell.dart';
import 'game_controller.dart';

/// What a solved Game hands to the Results screen.
class GameResult {
  const GameResult({
    required this.size,
    required this.moves,
    required this.elapsed,
    required this.image,
  });

  final int size;
  final int moves;
  final Duration elapsed;
  final ui.Image image;
}

class ResultsScreen extends StatelessWidget {
  const ResultsScreen({super.key, required this.result, this.scratches = true});

  final GameResult result;
  final bool scratches;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final picture = RawImage(image: result.image, fit: BoxFit.cover);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpace.s4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpace.s4,
                children: [
                  Text(
                    l10n.solved,
                    style: AppText.display,
                    textAlign: TextAlign.center,
                  ),
                  FractionallySizedBox(
                    widthFactor: 0.8,
                    child: ExcludeSemantics(
                      child: ToyShell(
                        color: ShellColor.yellow,
                        scratches: scratches,
                        preview: picture,
                        board: picture,
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    spacing: AppSpace.s2,
                    children: [
                      Counter(
                        icon: Icons.swipe_rounded,
                        label: l10n.moves,
                        value: '${result.moves}',
                      ),
                      Counter(
                        icon: Icons.timer_rounded,
                        label: l10n.time,
                        value: formatElapsed(result.elapsed),
                      ),
                    ],
                  ),
                  RaisedButton(
                    label: l10n.playAgain,
                    variant: RaisedButtonVariant.primary,
                    onPressed: () =>
                        context.pushReplacement('/game/${result.size}'),
                  ),
                  RaisedButton(
                    label: l10n.home,
                    onPressed: () => context.go('/'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
