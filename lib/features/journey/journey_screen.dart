import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/star_row.dart';
import '../../l10n/app_localizations.dart';
import '../game/new_game_dialog.dart';
import 'level.dart';

/// The Journey map: every Stage with its Levels as a grid of tiles. A
/// locked Stage shows what opens it and how far the player is.
class JourneyScreen extends StatelessWidget {
  const JourneyScreen({
    super.key,
    required this.stages,
    required this.save,
    required this.picture,
  });

  final List<Stage> stages;
  final SaveService save;

  /// The stand-in thumbnail of every Level, until the real images exist.
  final Future<ui.Image> picture;

  static const _tileMaxWidth = 120.0;

  /// Opens [level], asking first when another Level's Game is unfinished.
  Future<void> _open(BuildContext context, Level level) async {
    final unfinished = save.journeyLevelId;
    if (unfinished != null && unfinished != level.id) {
      if (!await confirmNewGame(context) || !context.mounted) return;
      save.clearGame(Mode.journey);
    }
    context.push('/level/${level.id}');
  }

  List<Widget> _stageSlivers(
    BuildContext context,
    int index,
    ui.Image? image,
    int stars,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final stage = stages[index];
    final open = isStageOpen(stages, index, save);
    final before = index > 0 ? stages[index - 1] : null;
    return [
      SliverPadding(
        padding: const EdgeInsets.all(AppSpace.s4),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s1,
            children: [
              Text(
                l10n.stageTitle(stage.number, stage.size),
                style: AppText.title,
              ),
              if (!open && before != null) ...[
                if (!before.isFinished(save))
                  Text(
                    l10n.stageNeedsFinish(
                      before.number,
                      before.finishedLevels(save),
                      before.levels.length,
                    ),
                    style: AppText.body,
                  ),
                if (stars < stage.starsToOpen)
                  Text(
                    l10n.stageNeedsStars(stage.starsToOpen, stars),
                    style: AppText.body,
                  ),
              ],
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.s4,
          0,
          AppSpace.s4,
          AppSpace.s4,
        ),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: _tileMaxWidth,
            mainAxisSpacing: AppSpace.s3,
            crossAxisSpacing: AppSpace.s3,
            // The thumbnail is square; the star row sits below it.
            mainAxisExtent: _tileMaxWidth + AppSpace.s1 + AppSize.starSmall,
          ),
          itemCount: stage.levels.length,
          itemBuilder: (context, i) {
            final level = stage.levels[i];
            return LevelTile(
              key: ValueKey(level.id),
              number: i + 1,
              stars: save.levelRecord(level.id)?.stars ?? 0,
              locked: !open || !isLevelOpen(stage.levels, i, save),
              image: image,
              onPressed: () => _open(context, level),
            );
          },
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: save,
        builder: (context, _) => FutureBuilder(
          future: picture,
          builder: (context, snapshot) {
            final stars = journeyStars(stages, save);
            return CustomScrollView(
              slivers: [
                if (stages.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    sliver: SliverToBoxAdapter(
                      child: Text(l10n.tabJourney, style: AppText.title),
                    ),
                  ),
                for (var i = 0; i < stages.length; i++)
                  ..._stageSlivers(context, i, snapshot.data, stars),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A square thumbnail of a Level with its stars below. Locked, the thumbnail
/// is dimmed and shows a lock.
class LevelTile extends StatelessWidget {
  const LevelTile({
    super.key,
    required this.number,
    required this.stars,
    required this.locked,
    required this.onPressed,
    this.image,
  });

  final int number;
  final int stars;
  final bool locked;
  final VoidCallback onPressed;
  final ui.Image? image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final starsLabel = l10n.starsLabel(stars);
    return Semantics(
      button: true,
      enabled: !locked,
      label: locked
          ? l10n.levelLocked(number)
          : '${l10n.levelLabel(number)}, $starsLabel',
      excludeSemantics: true,
      onTap: locked ? null : onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: locked ? null : onPressed,
        child: Column(
          spacing: AppSpace.s1,
          children: [
            Expanded(
              // Loose, so the thumbnail stays square in a narrow column.
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.thumb),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        const ColoredBox(color: AppColors.card),
                        Opacity(
                          opacity: locked ? ToyTokens.levelLockedOpacity : 1,
                          child: RawImage(image: image, fit: BoxFit.cover),
                        ),
                        if (locked)
                          const Icon(
                            Icons.lock_rounded,
                            size: AppSize.iconArtSmall,
                            color: AppColors.text,
                          )
                        else
                          Align(
                            alignment: AlignmentDirectional.topStart,
                            child: Container(
                              margin: const EdgeInsets.all(AppSpace.s1),
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpace.s2,
                              ),
                              decoration: const ShapeDecoration(
                                color: AppColors.card,
                                shape: StadiumBorder(),
                              ),
                              child: Text('$number', style: AppText.label),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            StarRow(stars: stars, label: starsLabel, size: AppSize.starSmall),
          ],
        ),
      ),
    );
  }
}
