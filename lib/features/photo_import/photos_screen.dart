import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import 'photo_source.dart';

/// The Photos tab: pick a photo or take one, then crop it.
class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key, required this.source});

  final PhotoSource source;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  PhotoProblem? _problem;
  bool _busy = false;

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
    return SafeArea(
      bottom: false,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(l10n.photosTitle, style: AppText.heading),
                  const SizedBox(height: AppSpace.s1),
                  Text(l10n.photosHint, style: AppText.caption),
                  const SizedBox(height: AppSpace.s4),
                  RaisedButton(
                    label: l10n.pickPhoto,
                    icon: Icons.photo_library_rounded,
                    variant: RaisedButtonVariant.primary,
                    onPressed: _busy
                        ? null
                        : () => _import(widget.source.pickFromGallery),
                  ),
                  const SizedBox(height: AppSpace.s3),
                  RaisedButton(
                    label: l10n.takePhoto,
                    icon: Icons.photo_camera_rounded,
                    onPressed: _busy
                        ? null
                        : () => _import(widget.source.takePhoto),
                  ),
                  if (_problem case final problem?) ...[
                    const SizedBox(height: AppSpace.s3),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        switch (problem) {
                          PhotoProblem.cameraUnavailable =>
                            l10n.cameraUnavailable,
                          PhotoProblem.unreadable => l10n.photoUnreadable,
                        },
                        style: AppText.caption,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
