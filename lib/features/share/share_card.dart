import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/star_row.dart';
import '../../l10n/app_localizations.dart';
import '../board/board_view.dart';
import '../game/game_controller.dart';
import '../game/results_screen.dart';
import '../shell/shell_color.dart';
import '../shell/toy_shell.dart';

/// The picture of a solved Game that Share sends.
class ShareCard extends StatelessWidget {
  const ShareCard({
    super.key,
    required this.result,
    required this.shellColor,
    this.scratches = true,
  });

  final GameResult result;
  final ShellColor shellColor;
  final bool scratches;

  /// The layout size; [capture] triples it to 1080x1350, a 4:5 post.
  static const size = Size(360, 450);
  static const _pixelRatio = 3.0;

  static const _logo = AssetImage('assets/images/logo_tile_toy.png');
  static const _star = AssetImage('assets/images/icon_star.png');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final picture = RawImage(image: result.image, fit: BoxFit.cover);
    return Material(
      color: AppColors.page,
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Column(
          spacing: AppSpace.s2,
          children: [
            const Image(image: _logo, height: 96),
            Expanded(
              child: Center(
                child: ToyShell(
                  color: shellColor,
                  size: result.size,
                  scratches: scratches,
                  preview: picture,
                  // A solved board at rest, as on Home: the Parked tile is
                  // home and the gaps stay.
                  board: BoardView(
                    board: BoardState.solved(result.size),
                    image: result.image,
                    onSlide: (_) => false,
                  ),
                ),
              ),
            ),
            // The labels are spelled out: whoever gets the image has not
            // seen the game's icons.
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: AppSpace.s8,
              children: [
                for (final (label, value) in [
                  (l10n.moves, '${result.moves}'),
                  (l10n.time, formatElapsed(result.elapsed)),
                ])
                  Column(
                    children: [
                      Text(label, style: AppText.label),
                      Text(value, style: AppText.title),
                    ],
                  ),
              ],
            ),
            if (result.stars case final stars?)
              StarRow(stars: stars, label: l10n.starsLabel(stars)),
            if (result.dailyDate case final date?)
              Text(
                MaterialLocalizations.of(context)
                    .formatShortDate(DateTime.parse(date)),
                style: AppText.title,
              ),
          ],
        ),
      ),
    );
  }

  /// Builds [card] off screen and returns it as a PNG. The device's text
  /// scaling does not reach it.
  static Future<Uint8List> capture(BuildContext context, ShareCard card) async {
    final overlay = Overlay.of(context);
    final media = MediaQuery.of(context);
    final key = GlobalKey();
    final entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -2 * size.width,
        top: 0,
        width: size.width,
        height: size.height,
        child: MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.noScaling,
            // Picks the image variants for the ratio of the capture.
            devicePixelRatio: _pixelRatio,
          ),
          child: ExcludeSemantics(
            child: RepaintBoundary(key: key, child: card),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      // An image not yet decoded would be missing from the capture.
      for (final image in [_logo, _star]) {
        await precacheImage(image, key.currentContext!);
      }
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: _pixelRatio);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      return data!.buffer.asUint8List();
    } finally {
      entry
        ..remove()
        ..dispose();
    }
  }
}
