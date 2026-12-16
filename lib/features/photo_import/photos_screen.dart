import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/monetization/reward_offer.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import 'crop_screen.dart';
import 'photo_source.dart';
import 'photo_store.dart';

/// A way to get a photo, and the source it counts as in analytics.
typedef _Pick = ({String source, Future<ui.Image?> Function() pick});

/// The Photos tab: My Collection as a grid, and Add photo, which picks a
/// photo or takes one, then crops it.
class PhotosScreen extends StatefulWidget {
  const PhotosScreen({
    super.key,
    required this.source,
    required this.save,
    required this.store,
    required this.ads,
  });

  final PhotoSource source;
  final SaveService save;
  final PhotoStore store;
  final AdsService ads;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  static const _columns = 3;

  PhotoProblem? _problem;
  bool _busy = false;

  Future<void> _add() async {
    final l10n = AppLocalizations.of(context)!;
    final picked = await showModalBottomSheet<_Pick>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: Text(l10n.pickPhoto),
              onTap: () => Navigator.pop(context, (
                source: 'gallery',
                pick: widget.source.pickFromGallery,
              )),
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: Text(l10n.takePhoto),
              onTap: () => Navigator.pop(context, (
                source: 'camera',
                pick: widget.source.takePhoto,
              )),
            ),
          ],
        ),
      ),
    );
    if (picked != null && mounted) await _import(picked);
  }

  Future<void> _offerPhoto() {
    final l10n = AppLocalizations.of(context)!;
    return showRewardDialog(
      context,
      widget.ads,
      placement: 'my_photos',
      offer: l10n.photoOfferBody,
      thanks: l10n.photoRewarded,
      grant: widget.save.grantPhoto,
    );
  }

  Future<void> _import(_Pick picked) async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    ui.Image? image;
    PhotoProblem? problem;
    try {
      image = await picked.pick();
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
    if (image != null) {
      final PickedPhoto args = (photo: image, source: picked.source);
      context.push('/photos/crop', extra: args);
    }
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
                          RewardOffer(
                            ads: widget.ads,
                            eligible: full,
                            builder: (context, offerReady) => RaisedButton(
                              label: offerReady
                                  ? l10n.photoOffer
                                  : l10n.addPhoto,
                              icon: Icon(
                                offerReady
                                    ? Icons.ondemand_video_rounded
                                    : Icons.add_photo_alternate_rounded,
                              ),
                              variant: RaisedButtonVariant.primary,
                              onPressed: offerReady
                                  ? _offerPhoto
                                  : _busy || full
                                  ? null
                                  : _add,
                            ),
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
