import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import 'photo_source.dart';
import 'photo_store.dart';

/// The Photos tab: My Collection as a grid, and Add photo, which picks a
/// photo or takes one, then crops it.
class PhotosScreen extends StatefulWidget {
  const PhotosScreen({
    super.key,
    required this.source,
    required this.save,
    required this.store,
  });

  final PhotoSource source;
  final SaveService save;
  final PhotoStore store;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  static const _columns = 3;

  PhotoProblem? _problem;
  bool _busy = false;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final photo = await showModalBottomSheet<Future<ui.Image?> Function()>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(l10n.pickPhoto),
              onTap: () =>
                  Navigator.pop(context, widget.source.pickFromGallery),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: Text(l10n.takePhoto),
              onTap: () => Navigator.pop(context, widget.source.takePhoto),
            ),
          ],
        ),
      ),
    );
    if (photo != null && mounted) await _import(photo);
  }

  Future<void> _import(Future<ui.Image?> Function() photo) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    ui.Image? image;
    PhotoProblem? problem;
    try {
      image = await photo();
    } on PhotoImportException catch (error) {
      problem = error.problem;
    }
    if (!mounted) {
      image?.dispose();
      return;
    }
    setState(() {
      _busy = false;
      _problem = problem;
    });
    if (image != null) context.push('/photos/crop', extra: image);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final thumbWidth =
        (AppLayout.contentMaxWidth /
                _columns *
                MediaQuery.devicePixelRatioOf(context))
            .round();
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
            child: ListenableBuilder(
              listenable: widget.save,
              builder: (context, _) {
                final photos = widget.save.photos;
                final full = widget.save.photosLeftToday == 0;
                final message = switch (_problem) {
                  PhotoProblem.cameraUnavailable => l10n.cameraUnavailable,
                  PhotoProblem.unreadable => l10n.photoUnreadable,
                  null when full => l10n.photosLeftNone,
                  null => null,
                };
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.photosTitle, style: AppText.heading),
                          const SizedBox(height: AppSpace.s1),
                          Text(l10n.photosHint, style: AppText.caption),
                          const SizedBox(height: AppSpace.s4),
                          RaisedButton(
                            label: l10n.addPhoto,
                            icon: const Icon(Icons.add_photo_alternate_rounded),
                            variant: RaisedButtonVariant.primary,
                            onPressed: _busy || full ? null : _add,
                          ),
                          if (message != null) ...[
                            const SizedBox(height: AppSpace.s3),
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                message,
                                style: AppText.caption,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    GridView.count(
                      crossAxisCount: _columns,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppSpace.s3,
                      crossAxisSpacing: AppSpace.s3,
                      children: [
                        for (final (index, id) in photos.indexed)
                          Semantics(
                            button: true,
                            label: l10n.photoLabel(index + 1),
                            child: GestureDetector(
                              onTap: () => context.go('/photos/$id'),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.thumb,
                                ),
                                child: Image(
                                  image: ResizeImage(
                                    widget.store.image(id),
                                    width: thumbWidth,
                                  ),
                                  fit: BoxFit.cover,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
