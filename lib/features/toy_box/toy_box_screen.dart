import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import '../journey/level.dart';
import '../shell/shell_picker.dart';
import 'albums.dart';
import 'solved_images.dart';

/// The Toy Box tab: every album with how much of it is solved, and the shell
/// colors.
class ToyBoxScreen extends StatelessWidget {
  const ToyBoxScreen({super.key, required this.stages, required this.save});

  final List<Stage> stages;
  final SaveService save;

  static const _cardMaxWidth = 400.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textScale = MediaQuery.textScalerOf(context).scale(1);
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
                  child: Text(l10n.tabToyBox, style: AppText.title),
                ),
              ),
              _heading(l10n.toyBoxAlbums),
              SliverPadding(
                padding: const EdgeInsets.all(AppSpace.s4),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: _cardMaxWidth,
                    mainAxisSpacing: AppSpace.s3,
                    crossAxisSpacing: AppSpace.s3,
                    mainAxisExtent: 2 * AppSpace.s4 + 72 * textScale,
                  ),
                  itemCount: albums.length,
                  itemBuilder: (context, i) => _AlbumCard(
                    album: albums[i],
                    solved: albums[i].imageIds.where(solved.contains).length,
                  ),
                ),
              ),
              _heading(l10n.shellColorTitle),
              SliverPadding(
                padding: const EdgeInsets.all(AppSpace.s4),
                sliver: SliverToBoxAdapter(
                  child: ShellPicker(save: save, textColor: AppColors.text),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _heading(String text) => SliverPadding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
    sliver: SliverToBoxAdapter(
      child: Semantics(header: true, child: Text(text, style: AppText.heading)),
    ),
  );
}

class _AlbumCard extends StatelessWidget {
  const _AlbumCard({required this.album, required this.solved});

  final Album album;
  final int solved;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final total = album.imageIds.length;
    final name = albumName(l10n, album.id);
    void open() => context.go('/toy-box/${album.id.name}');
    return Semantics(
      button: true,
      label: l10n.albumLabel(name, solved, total),
      excludeSemantics: true,
      onTap: open,
      child: AppCard(
        child: InkWell(
          onTap: open,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: AppSpace.s2,
            children: [
              Text(name, style: AppText.heading),
              Row(
                spacing: AppSpace.s3,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppSpace.s1),
                      child: LinearProgressIndicator(
                        value: solved / total,
                        minHeight: AppSpace.s2,
                        backgroundColor: AppColors.track,
                        color: AppColors.selectedEdge,
                      ),
                    ),
                  ),
                  Text(l10n.albumProgress(solved, total), style: AppText.label),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
