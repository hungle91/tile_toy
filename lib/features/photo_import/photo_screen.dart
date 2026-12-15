import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/config.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../game/game_controller.dart';
import '../game/new_game_dialog.dart';
import '../shell/shell_picker.dart';
import 'collection.dart';
import 'photo_store.dart';

/// One Photo of My Collection: its board sizes with their records, and
/// Remove.
class PhotoScreen extends StatelessWidget {
  const PhotoScreen({
    super.key,
    required this.id,
    required this.save,
    required this.store,
  });

  final String id;
  final SaveService save;
  final PhotoStore store;

  /// Plays the Photo at [size], continuing its unfinished Game at that size
  /// and asking first before another unfinished one is lost.
  Future<void> _play(BuildContext context, int size) async {
    final unfinished = save.unfinished(Mode.myPhotos);
    final same = save.photoGameId == id && unfinished?.size == size;
    if (unfinished != null && !same) {
      if (!await confirmNewGame(context) || !context.mounted) return;
      await save.clearGame(Mode.myPhotos);
      if (!context.mounted) return;
    }
    context.push('/photos/$id/game/$size');
  }

  Future<void> _remove(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await confirm(
      context,
      title: l10n.removePhotoTitle,
      body: l10n.removePhotoBody,
      action: l10n.remove,
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await removeFromCollection(save, store, id);
    if (context.mounted) context.go('/photos');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Row(
                  spacing: AppSpace.s3,
                  children: [
                    AppIconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: l10n.back,
                      onPressed: () => context.go('/photos'),
                    ),
                    Text(l10n.photosTitle, style: AppText.title),
                  ],
                ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpace.s4,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.thumb),
                        child: AspectRatio(
                          aspectRatio: 1,
                          child: Image(
                            image: store.image(id),
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      Text(l10n.shellColorTitle, style: AppText.heading),
                      ShellPicker(save: save),
                      ListenableBuilder(
                        listenable: save,
                        builder: (context, _) => Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: AppSpace.s3,
                          children: [
                            for (final size
                                in AppConfig.shuffleMovesBySize.keys)
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: AppSpace.s2,
                                  children: [
                                    RaisedButton(
                                      label: '${size}x$size',
                                      onPressed: () => _play(context, size),
                                    ),
                                    Text(
                                      switch (save.photoRecord(id, size)) {
                                        (:final moves, :final time) =>
                                          l10n.photoRecord(
                                            moves,
                                            formatElapsed(time),
                                          ),
                                        null => '—',
                                      },
                                      style: AppText.caption,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                RaisedButton(
                  label: l10n.removePhoto,
                  icon: const Icon(Icons.delete_rounded),
                  onPressed: () => _remove(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
