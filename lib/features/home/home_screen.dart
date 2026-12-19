import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/config.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/art_icon.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../board/board_view.dart';
import '../daily/daily_screen.dart';
import '../game/game_controller.dart';
import '../game/new_game_dialog.dart';
import '../photo_import/photo_store.dart';
import '../shell/toy_shell.dart';
import 'desk_scene.dart';

/// Home: the toy on the desk on top, then a scrolling list of cards.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.picture,
    required this.photoStore,
    required this.save,
    required this.ads,
    required this.now,
  });

  final Future<ui.Image> picture;

  /// Gives the picture of an unfinished Game on a Photo.
  final PhotoStore photoStore;
  final SaveService save;

  /// Decides when the Shop icon wiggles: once a Session.
  final AdsService ads;
  final DateTime Function() now;

  static const _sceneHeight = 320.0;
  static const _toyWidth = 150.0;

  /// Starts a new Quick play Game, asking first when one is unfinished.
  Future<void> _startQuickPlay(BuildContext context, int size) async {
    if (save.unfinished(Mode.quickPlay) != null) {
      if (!await confirmNewGame(context) || !context.mounted) return;
      save.clearGame(Mode.quickPlay);
    }
    context.push('/game/$size');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SingleChildScrollView(
      child: Column(
        children: [
          // The toy at rest on the desk, solved. It is decoration here, and
          // the scene runs up under the status bar.
          SizedBox(
            height: _sceneHeight,
            child: Stack(
              children: [
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: IgnorePointer(
                      child: Stack(
                        children: [
                          const Positioned.fill(child: DeskScene()),
                          Align(
                            alignment: const Alignment(0, 0.8),
                            child: SizedBox(
                              width: _toyWidth,
                              child: _HomeToy(
                                save: save,
                                picture: picture,
                                photoStore: photoStore,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ShopButton(
                          save: save,
                          ads: ads,
                          onPressed: () => context.go('/shop'),
                        ),
                        AppIconButton(
                          icon: const Icon(Icons.settings_rounded),
                          label: l10n.settings,
                          onPressed: () => context.go('/settings'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          // The card list. The Journey card joins it when it is built.
          SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: AppLayout.contentMaxWidth,
                ),
                child: Column(
                  spacing: AppSpace.s4,
                  children: [
                    ListenableBuilder(
                      listenable: save,
                      builder: (context, _) {
                        final unfinished = save.latestUnfinished;
                        if (unfinished == null) return const SizedBox.shrink();
                        final game = unfinished.game;
                        return AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(l10n.continueGame, style: AppText.heading),
                              const SizedBox(height: AppSpace.s1),
                              Text(
                                l10n.continueHint(
                                  game.size,
                                  game.moves,
                                  formatElapsed(game.elapsed),
                                ),
                                style: AppText.caption,
                              ),
                              const SizedBox(height: AppSpace.s4),
                              RaisedButton(
                                label: l10n.continueGame,
                                variant: RaisedButtonVariant.primary,
                                onPressed: () => switch ((
                                  unfinished.levelId,
                                  unfinished.date,
                                  unfinished.photoId,
                                )) {
                                  (final id?, _, _) => context.push(
                                    '/level/$id',
                                  ),
                                  (_, final date?, _) => context.push(
                                    '/daily/$date',
                                  ),
                                  (_, _, final id?) => context.push(
                                    '/photos/$id/game/${game.size}',
                                  ),
                                  _ => context.push(
                                    '/game/${game.size}',
                                    extra: game,
                                  ),
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    DailyCard(save: save, now: now),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(l10n.quickPlay, style: AppText.heading),
                          const SizedBox(height: AppSpace.s1),
                          Text(l10n.quickPlayHint, style: AppText.caption),
                          const SizedBox(height: AppSpace.s4),
                          Row(
                            spacing: AppSpace.s3,
                            children: [
                              for (final size
                                  in AppConfig.shuffleMovesBySize.keys)
                                Expanded(
                                  child: RaisedButton(
                                    label: '${size}x$size',
                                    onPressed: () =>
                                        _startQuickPlay(context, size),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Shop icon button. It tilts left, right and back once when Home opens,
/// at most once a Session, and not for the Full Version or under reduced
/// motion.
class _ShopButton extends StatefulWidget {
  const _ShopButton({
    required this.save,
    required this.ads,
    required this.onPressed,
  });

  final SaveService save;
  final AdsService ads;
  final VoidCallback onPressed;

  @override
  State<_ShopButton> createState() => _ShopButtonState();
}

class _ShopButtonState extends State<_ShopButton>
    with SingleTickerProviderStateMixin {
  static const _tilt = 0.02;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.wiggle,
  );
  late final Animation<double> _turns = TweenSequence([
    for (final (from, to) in [(0.0, _tilt), (_tilt, -_tilt), (-_tilt, 0.0)])
      TweenSequenceItem(
        tween: Tween(
          begin: from,
          end: to,
        ).chain(CurveTween(curve: AppMotion.wiggleCurve)),
        weight: 1,
      ),
  ]).animate(_controller);
  bool _asked = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_asked) return;
    _asked = true;
    if (widget.save.fullVersion || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    if (widget.ads.takeShopWiggle()) _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RotationTransition(
    turns: _turns,
    child: AppIconButton(
      icon: const ArtIcon(Art.shop, size: AppSize.iconArtSmall),
      label: AppLocalizations.of(context)!.shop,
      onPressed: widget.onPressed,
    ),
  );
}

/// The toy on the desk: the unfinished Game as it was left, on its picture,
/// or a solved 4x4 board when there is none.
class _HomeToy extends StatefulWidget {
  const _HomeToy({
    required this.save,
    required this.picture,
    required this.photoStore,
  });

  final SaveService save;
  final Future<ui.Image> picture;
  final PhotoStore photoStore;

  @override
  State<_HomeToy> createState() => _HomeToyState();
}

class _HomeToyState extends State<_HomeToy> {
  String? _photoId;
  Future<ui.Image>? _photo;

  /// Reads a Photo once, not on every rebuild.
  Future<ui.Image> _pictureFor(String? photoId) {
    if (photoId == null) return widget.picture;
    if (photoId != _photoId) {
      _photoId = photoId;
      _photo = widget.photoStore.read(photoId);
    }
    return _photo!;
  }

  @override
  Widget build(BuildContext context) {
    final save = widget.save;
    return ListenableBuilder(
      listenable: save,
      builder: (context, _) {
        final unfinished = save.latestUnfinished;
        final game = unfinished?.game;
        final board = game?.board ?? BoardState.solved(4);
        return FutureBuilder(
          future: _pictureFor(unfinished?.photoId),
          builder: (context, snapshot) => ToyShell(
            style: save.settings.shellStyle,
            size: board.size,
            scratches: save.settings.scratches,
            preview: RawImage(image: snapshot.data, fit: BoxFit.cover),
            board: BoardView(
              board: board,
              image: snapshot.data,
              jitterSeed: game?.seed ?? 0,
              onSlide: (_) => false,
            ),
          ),
        );
      },
    );
  }
}
