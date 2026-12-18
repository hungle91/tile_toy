import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/analytics/analytics_event.dart';
import '../../core/analytics/analytics_service.dart';
import '../../core/config.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../game/new_game_dialog.dart';
import 'collection.dart';
import 'crop.dart';
import 'photo_store.dart';

/// What the Photos tab hands to the crop screen: the picked photo and where
/// it came from, gallery or camera.
typedef PickedPhoto = ({ui.Image photo, String source});

/// The crop screen: a square frame over the photo, which the player drags
/// and pinches into place, then the board sizes to play it at.
/// On a wide landscape screen the buttons form a column on the right.
class CropScreen extends StatefulWidget {
  const CropScreen({
    super.key,
    required this.photo,
    required this.source,
    required this.save,
    required this.store,
    this.analytics = const NoopAnalyticsService(),
  });

  /// The photo as picked, before cropping. This screen disposes it.
  final ui.Image photo;

  /// Gallery or camera.
  final String source;
  final SaveService save;
  final PhotoStore store;
  final AnalyticsService analytics;

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  late final ui.Size _photoSize = ui.Size(
    widget.photo.width.toDouble(),
    widget.photo.height.toDouble(),
  );
  late ui.Rect _crop = initialCrop(_photoSize);
  double _lastScale = 1;
  bool _leaving = false;
  String Function(AppLocalizations)? _problem;

  Future<void> _play(int size) async {
    if (_leaving) return;
    _leaving = true;
    final save = widget.save;
    if (save.unfinished(Mode.myPhotos) != null &&
        (!await confirmNewGame(context) || !mounted)) {
      _leaving = false;
      return;
    }
    final photo = cropPhoto(widget.photo, _crop);
    String? id;
    String Function(AppLocalizations)? problem;
    try {
      id = await addToCollection(save, widget.store, photo);
      if (id == null) problem = (l10n) => l10n.photosLeftNone;
    } on Exception {
      problem = (l10n) => l10n.photoNotSaved;
    } finally {
      photo.dispose();
    }
    if (!mounted) return;
    if (id == null) {
      setState(() {
        _leaving = false;
        _problem = problem;
      });
      return;
    }
    widget.analytics.log(
      AnalyticsEvent.photoImport(size: size, source: widget.source),
    );
    // Only now, so a Photo that was not saved loses no Game.
    await save.clearGame(Mode.myPhotos);
    if (mounted) context.pushReplacement('/photos/$id/game/$size');
  }

  @override
  void dispose() {
    widget.photo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screen = MediaQuery.sizeOf(context);
    final wide =
        screen.width >= AppLayout.railMinWidth && screen.width > screen.height;

    final photo = LayoutBuilder(
      builder: (context, constraints) {
        final area = constraints.biggest;
        final frame = ui.Rect.fromCenter(
          center: area.center(ui.Offset.zero),
          width: area.shortestSide - AppSpace.s8,
          height: area.shortestSide - AppSpace.s8,
        );
        return Semantics(
          image: true,
          label: l10n.cropHint,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onScaleStart: (_) => _lastScale = 1,
            onScaleUpdate: (details) => setState(() {
              _crop = moveCrop(
                _crop,
                _photoSize,
                frame: frame.width,
                pan: details.focalPointDelta,
                scale: details.scale / _lastScale,
                focal: details.localFocalPoint - frame.topLeft,
              );
              _lastScale = details.scale;
            }),
            child: ClipRect(
              child: CustomPaint(
                size: area,
                painter: _CropPainter(widget.photo, _crop, frame),
              ),
            ),
          ),
        );
      },
    );
    final cancel = RaisedButton(label: l10n.cancel, onPressed: context.pop);
    final sizes = [
      for (final size in AppConfig.shuffleMovesBySize.keys)
        RaisedButton(
          label: '${size}x$size',
          variant: RaisedButtonVariant.primary,
          onPressed: () => _play(size),
        ),
    ];
    final hint = Semantics(
      liveRegion: _problem != null,
      child: Text(
        _problem?.call(l10n) ?? l10n.cropHint,
        style: AppText.caption.copyWith(color: AppColors.text),
        textAlign: TextAlign.center,
      ),
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: wide
              ? Row(
                  spacing: AppSpace.s6,
                  children: [
                    Expanded(child: photo),
                    SizedBox(
                      width: 220,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.s4,
                        children: [hint, ...sizes, cancel],
                      ),
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    hint,
                    Expanded(child: photo),
                    Row(
                      spacing: AppSpace.s3,
                      children: [
                        for (final size in sizes) Expanded(child: size),
                      ],
                    ),
                    cancel,
                  ],
                ),
        ),
      ),
    );
  }
}

/// Paints the photo so that its [crop] square fills [frame], and dims what
/// falls outside the frame.
class _CropPainter extends CustomPainter {
  _CropPainter(this.photo, this.crop, this.frame);

  final ui.Image photo;
  final ui.Rect crop;
  final ui.Rect frame;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = frame.width / crop.width;
    canvas.drawImageRect(
      photo,
      ui.Rect.fromLTWH(0, 0, photo.width.toDouble(), photo.height.toDouble()),
      ui.Rect.fromLTWH(
        frame.left - crop.left * scale,
        frame.top - crop.top * scale,
        photo.width * scale,
        photo.height * scale,
      ),
      Paint()..filterQuality = FilterQuality.medium,
    );
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(Offset.zero & size),
        Path()..addRect(frame),
      ),
      Paint()..color = AppColors.scrim,
    );
    canvas.drawRect(
      frame,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = AppBorder.selected
        ..color = AppColors.card,
    );
  }

  @override
  bool shouldRepaint(_CropPainter old) =>
      old.photo != photo || old.crop != crop || old.frame != frame;
}
