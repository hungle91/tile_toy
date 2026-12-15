import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/images/puzzle_images.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import '../journey/level.dart';
import 'albums.dart';
import 'solved_images.dart';

/// The images of one album: solved ones in full, the others blurred and
/// dark, so the player sees what is left to collect and not what it shows.
class AlbumScreen extends StatelessWidget {
  const AlbumScreen({
    super.key,
    required this.album,
    required this.stages,
    required this.save,
    required this.images,
  });

  final Album album;
  final List<Stage> stages;
  final SaveService save;
  final PuzzleImages images;

  static const _tileMaxWidth = 120.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: ListenableBuilder(
        listenable: save,
        builder: (context, _) {
          final solved = solvedImageIds(stages, save);
          return CustomScrollView(
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.all(AppSpace.s4),
                sliver: SliverToBoxAdapter(
                  child: Row(
                    spacing: AppSpace.s3,
                    children: [
                      AppIconButton(
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: l10n.back,
                        onPressed: () => context.go('/toy-box'),
                      ),
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            albumName(l10n, album.id),
                            style: AppText.title,
                          ),
                        ),
                      ),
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
                  ),
                  itemCount: album.imageIds.length,
                  itemBuilder: (context, i) {
                    final id = album.imageIds[i];
                    return _ImageTile(
                      number: i + 1,
                      solved: solved.contains(id),
                      image: images.thumb(id),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ImageTile extends StatelessWidget {
  const _ImageTile({
    required this.number,
    required this.solved,
    required this.image,
  });

  static const _blur = 10.0;
  static const _dim = 0.45;

  final int number;
  final bool solved;
  final Future<ui.Image> image;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      image: true,
      label: solved
          ? l10n.albumImageSolved(number)
          : l10n.albumImageUnsolved(number),
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.thumb),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.card),
            FutureBuilder<ui.Image>(
              future: image,
              builder: (context, snapshot) {
                final picture = RawImage(
                  image: snapshot.data,
                  fit: BoxFit.cover,
                );
                if (solved) return picture;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(
                        sigmaX: _blur,
                        sigmaY: _blur,
                      ),
                      child: picture,
                    ),
                    ColoredBox(color: AppColors.shadow.withValues(alpha: _dim)),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
