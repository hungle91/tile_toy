import 'dart:async';
import 'dart:ui' as ui;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/analytics/analytics_event.dart';
import '../../core/analytics/analytics_mode.dart';
import '../../core/analytics/analytics_service.dart';
import '../../core/config.dart';
import '../../core/feedback/game_feedback.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/monetization/reward_offer.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/art_icon.dart';
import '../../core/widgets/raised_button.dart';
import '../../core/widgets/tip_bubble.dart';
import '../../l10n/app_localizations.dart';
import '../board/board_view.dart';
import '../journey/level.dart';
import '../shell/toy_shell.dart';
import 'game_controller.dart';
import 'results_screen.dart';

enum _PauseChoice { resume, restart, home }

/// The Game screen: counters on top, the toy in the middle, Undo and Hint
/// below.
/// On a wide landscape screen the controls form a column on the right.
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.mode,
    required this.game,
    required this.save,
    required this.ads,
    required this.picture,
    this.level,
    this.dailyDate,
    this.photoId,
    this.resumed = false,
    required this.feedback,
    this.analytics = const NoopAnalyticsService(),
    this.solveHint = solveHintInIsolate,
    this.stuckAfter = AppConfig.stuckAfter,
  });

  /// Null for the First Game: the Pointer shows each Slide, and the
  /// Game is never saved and counts for nothing but being done.
  final Mode? mode;

  /// The Game to play, new or restored.
  final Game game;
  final SaveService save;
  final AdsService ads;
  final Future<ui.Image> picture;

  /// The Level this Game plays, in Journey.
  final Level? level;

  /// The date of the Daily Puzzle this Game plays, in Daily Puzzle.
  final String? dailyDate;

  /// The id of the Photo this Game plays, in My Photos.
  final String? photoId;

  /// Whether [game] was restored, so its start was logged in an earlier visit.
  final bool resumed;
  final HintSolver solveHint;
  final Duration stuckAfter;
  final GameFeedback feedback;
  final AnalyticsService analytics;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  late final bool _firstGame = widget.mode == null;
  late final GameController _controller = GameController(
    widget.game,
    solveHint: widget.solveHint,
    firstGame: _firstGame,
    stuckAfter: widget.stuckAfter,
    onChanged: (game) {
      final mode = widget.mode;
      if (mode == null) {
        if (game.isSolved) {
          if (!widget.save.firstGameDone) {
            widget.analytics.log(
              AnalyticsEvent.tutorialComplete(
                durationS: game.elapsed.inSeconds,
              ),
            );
          }
          widget.save.finishFirstGame();
        }
        return;
      }
      if (!game.isSolved) {
        widget.save.saveGame(
          mode,
          game,
          levelId: widget.level?.id,
          date: widget.dailyDate,
          photoId: widget.photoId,
        );
        return;
      }
      // Recorded before the Game is cleared: while it is unfinished, the
      // date of a Daily Game cannot count as a missed day.
      if (widget.level case final level?) {
        widget.save.recordLevel(
          level.id,
          stars: level.starsFor(game.moves),
          moves: game.moves,
          time: game.elapsed,
        );
      }
      widget.analytics.log(
        AnalyticsEvent.levelComplete(
          mode: mode.analyticsName,
          size: game.size,
          levelId: widget.level?.id,
          moves: game.moves,
          timeS: game.elapsed.inSeconds,
          stars: widget.level?.starsFor(game.moves),
          hintsUsed: _controller.hintsUsed,
          undos: _controller.undos,
        ),
      );
      // The Game counts for the date of its Puzzle, even past midnight.
      if (widget.dailyDate case final date?) {
        final first = widget.save.dailyRecord(date) == null;
        widget.save.recordDaily(date, moves: game.moves, time: game.elapsed);
        if (first) {
          widget.analytics.log(
            AnalyticsEvent.dailyComplete(
              date: date,
              size: game.size,
              moves: game.moves,
              timeS: game.elapsed.inSeconds,
              streak: widget.save.streak,
            ),
          );
        }
      }
      if (widget.photoId case final id?) {
        widget.save.recordPhoto(
          id,
          game.size,
          moves: game.moves,
          time: game.elapsed,
        );
      }
      widget.save.clearGame(mode);
    },
  );
  ui.Image? _image;
  bool _dialogOpen = false;
  bool _recorded = false;
  Timer? _winFeedback;
  bool _leaving = false;

  /// The 5x5 tip, until the first Slide.
  late bool _fiveTipOpen =
      widget.game.size == 5 &&
      widget.game.moves == 0 &&
      !widget.save.fiveByFiveTipSeen;
  final _toyLink = LayerLink();
  final _hintLink = LayerLink();
  final _previewLink = LayerLink();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_fiveTipOpen) {
      // After the frame: marking it notifies listeners that may be building.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.save.markFiveByFiveTipSeen(),
      );
    }
    _controller.addListener(_onGameChanged);
    if (!_firstGame && !widget.resumed) _logStart();
    widget.picture.then((image) {
      if (!mounted) return;
      setState(() => _image = image);
      _onGameChanged();
    });
  }

  void _logStart() => widget.analytics.log(
    AnalyticsEvent.levelStart(
      mode: widget.mode!.analyticsName,
      size: _controller.game.size,
      levelId: widget.level?.id,
    ),
  );

  /// The Game was left, or started over, without being solved.
  void _logQuit() => widget.analytics.log(
    AnalyticsEvent.levelQuit(
      mode: widget.mode!.analyticsName,
      size: _controller.game.size,
      levelId: widget.level?.id,
      moves: _controller.moves,
      timeS: _controller.elapsed.inSeconds,
    ),
  );

  @override
  void dispose() {
    if (!_firstGame && !_controller.isSolved) _logQuit();
    WidgetsBinding.instance.removeObserver(this);
    _winFeedback?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _controller.pause();
    } else if (!_dialogOpen) {
      _controller.resume();
    }
  }

  void _onGameChanged() {
    if (!_controller.isSolved || _leaving) return;
    final level = widget.level;
    final stars = level?.starsFor(_controller.moves);
    if (!_recorded) {
      _recorded = true;
      // The snap comes once the Parked tile is home and the gaps start to
      // close.
      final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _winFeedback = Timer(
        still ? Duration.zero : AppMotion.slide * 2,
        widget.feedback.won,
      );
    }
    // Results shows the picture, so it waits for it.
    final image = _image;
    if (image == null) return;
    _leaving = true;
    // Let the gaps close and the whole picture show before leaving.
    Timer(AppMotion.winClose * 3, () {
      if (!mounted) return;
      context.pushReplacement(
        '/results',
        extra: GameResult(
          size: _controller.game.size,
          moves: _controller.moves,
          elapsed: _controller.elapsed,
          image: image,
          level: level,
          stars: stars,
          mode: widget.mode,
          dailyDate: widget.dailyDate,
          photoId: widget.photoId,
          firstGame: _firstGame,
        ),
      );
    });
  }

  bool _slide(int index) {
    final made = _controller.slide(index);
    if (made) {
      _fiveTipOpen = false;
      widget.feedback.slid();
    }
    return made;
  }

  Future<void> _startHint() async {
    if (!await _controller.hint()) return;
    widget.analytics.log(
      AnalyticsEvent.hintUsed(
        mode: widget.mode!.analyticsName,
        size: _controller.game.size,
        source: widget.save.hintSource.name,
      ),
    );
    await widget.save.useHint();
  }

  /// Offers an ad for more Hints; the clock stands still meanwhile.
  Future<void> _offerHints() async {
    final l10n = AppLocalizations.of(context)!;
    _dialogOpen = true;
    _controller.pause();
    await showRewardDialog(
      context,
      widget.ads,
      placement: 'hints',
      offer: l10n.hintOfferBody(AppConfig.rewardedHints),
      thanks: l10n.hintsRewarded(AppConfig.rewardedHints),
      grant: widget.save.grantHints,
    );
    _dialogOpen = false;
    if (mounted) _controller.resume();
  }

  /// Shows the picture large. The clock keeps running: it is help, not a
  /// pause.
  Future<void> _openPreview() async {
    final image = _image!;
    final l10n = AppLocalizations.of(context)!;
    unawaited(widget.save.markPreviewOpened());
    await showDialog<void>(
      context: context,
      barrierColor: ToyTokens.previewEnlargedScrim,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppLayout.contentMaxWidth,
              ),
              // Transparent, so a tap beside the picture reaches the barrier.
              child: Material(
                type: MaterialType.transparency,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: AppSpace.s2,
                  children: [
                    AppIconButton(
                      icon: const Icon(Icons.close_rounded),
                      label: l10n.close,
                      onPressed: () => Navigator.pop(context),
                    ),
                    Flexible(
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Semantics(
                          image: true,
                          label: l10n.previewEnlargedLabel,
                          child: Container(
                            padding: const EdgeInsets.all(
                              ToyTokens.previewEnlargedFrameWidth,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(
                                AppRadius.thumb +
                                    ToyTokens.previewEnlargedFrameWidth,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.thumb,
                              ),
                              child: RawImage(image: image, fit: BoxFit.cover),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openPauseMenu() async {
    final l10n = AppLocalizations.of(context)!;
    _dialogOpen = true;
    _controller.pause();
    final choice = await showDialog<_PauseChoice>(
      context: context,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.s6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpace.s3,
            children: [
              Text(
                l10n.paused,
                style: AppText.heading,
                textAlign: TextAlign.center,
              ),
              RaisedButton(
                label: l10n.resume,
                variant: RaisedButtonVariant.primary,
                onPressed: () => Navigator.pop(context, _PauseChoice.resume),
              ),
              // Only the first solve of a Daily Puzzle counts, so its Moves
              // and time cannot start over.
              if (widget.dailyDate == null)
                RaisedButton(
                  label: l10n.restart,
                  onPressed: () => Navigator.pop(context, _PauseChoice.restart),
                ),
              // the First Game is played to the end.
              if (!_firstGame)
                RaisedButton(
                  label: l10n.home,
                  onPressed: () => Navigator.pop(context, _PauseChoice.home),
                ),
            ],
          ),
        ),
      ),
    );
    _dialogOpen = false;
    if (!mounted) return;
    switch (choice) {
      case _PauseChoice.restart:
        _logQuit();
        _controller.restart();
        _logStart();
      case _PauseChoice.home:
        context.go('/');
      case _PauseChoice.resume || null:
        _controller.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final wide =
        size.width >= AppLayout.railMinWidth && size.width > size.height;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([_controller, widget.save]),
          builder: (context, _) => RewardOffer(
            ads: widget.ads,
            eligible:
                !_firstGame &&
                widget.save.hintsLeft == 0 &&
                !_controller.isSolved,
            builder: (context, offerReady) {
              final settings = widget.save.settings;
              final toy = CompositedTransformTarget(
                link: _toyLink,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: AppLayout.contentMaxWidth,
                    ),
                    child: ToyShell(
                      style: settings.shellStyle,
                      size: _controller.game.size,
                      scratches: settings.scratches,
                      preview: CompositedTransformTarget(
                        link: _previewLink,
                        child: Semantics(
                          image: true,
                          button: true,
                          label: l10n.previewLabel,
                          child: GestureDetector(
                            onTap: _image == null ? null : _openPreview,
                            child: RawImage(image: _image, fit: BoxFit.cover),
                          ),
                        ),
                      ),
                      board: BoardView(
                        board: _controller.board,
                        image: _image,
                        solved: _controller.isSolved,
                        jitterSeed: _controller.game.seed,
                        onSlide: _slide,
                        pressFeedback: true,
                        tileNumbers: settings.tileNumbers,
                        hintCell: _controller.hintCell,
                        pointerCell: _controller.pointerCell,
                        onStuck: widget.feedback.stuck,
                        onBounce: widget.feedback.bounced,
                        semanticLabel: l10n.boardLabel,
                      ),
                    ),
                  ),
                ),
              );
              final moves = Counter(
                icon: Icons.swipe_rounded,
                label: l10n.moves,
                value: '${_controller.moves}',
              );
              final time = Counter(
                icon: Icons.timer_rounded,
                label: l10n.time,
                value: formatElapsed(_controller.elapsed),
              );
              final pause = AppIconButton(
                icon: const Icon(Icons.pause_rounded),
                label: l10n.pause,
                onPressed: _controller.isSolved ? null : _openPauseMenu,
              );
              final undo = RaisedButton(
                label: l10n.undo,
                icon: const ArtIcon(Art.undo, size: AppSize.iconArtSmall),
                onPressed: _controller.canUndo ? _controller.undo : null,
              );
              final hintsLeft = widget.save.hintsLeft;
              // The Pointer already shows the way in the First Game.
              final hintAvailable = hintsLeft != 0 && _controller.canHint;
              final hint = _firstGame
                  ? null
                  : CompositedTransformTarget(
                      link: _hintLink,
                      child: RaisedButton(
                        label: offerReady
                            ? l10n.hintOffer(AppConfig.rewardedHints)
                            : hintsLeft == null
                            ? l10n.hintUnlimited
                            : l10n.hint(hintsLeft),
                        icon: offerReady
                            ? const Icon(Icons.ondemand_video_rounded)
                            : const ArtIcon(
                                Art.hint,
                                size: AppSize.iconArtSmall,
                              ),
                        onPressed: offerReady
                            ? _offerHints
                            : hintAvailable
                            ? _startHint
                            : null,
                      ),
                    );
              // Floating tips: they never move the board and never take a tap.
              final floatingTip = switch ((
                _fiveTipOpen,
                !_firstGame &&
                    _controller.stuck &&
                    (hintAvailable || offerReady),
                !_firstGame &&
                    _image != null &&
                    _controller.moves == 0 &&
                    !widget.save.previewOpened,
              )) {
                (true, _, _) => (
                  link: _toyLink,
                  edge: Alignment.topCenter,
                  anchor: Alignment.topCenter,
                  gap: Offset.zero,
                  text: l10n.fiveByFiveTip,
                  pointsUp: false,
                ),
                (_, true, _) => (
                  link: _hintLink,
                  // The Hint button sits at the right edge of the screen.
                  edge: Alignment.topRight,
                  anchor: Alignment.bottomRight,
                  gap: const Offset(0, -AppSpace.s2),
                  text: l10n.stuckTip,
                  pointsUp: false,
                ),
                (_, _, true) => (
                  link: _previewLink,
                  edge: Alignment.bottomLeft,
                  anchor: Alignment.topLeft,
                  gap: const Offset(0, AppSpace.s1),
                  text: l10n.previewTip,
                  pointsUp: true,
                ),
                _ => null,
              };
              final tip = _firstGame && _controller.moves == 0
                  ? TipBubble(text: l10n.firstGameTip)
                  : null;

              return Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: wide
                        ? Row(
                            spacing: AppSpace.s6,
                            children: [
                              Expanded(child: toy),
                              SizedBox(
                                width: 220,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: AppSpace.s4,
                                  children: [
                                    Align(
                                      alignment: Alignment.centerRight,
                                      child: pause,
                                    ),
                                    ?tip,
                                    moves,
                                    time,
                                    undo,
                                    ?hint,
                                  ],
                                ),
                              ),
                            ],
                          )
                        : Column(
                            spacing: AppSpace.s4,
                            children: [
                              Row(
                                spacing: AppSpace.s2,
                                children: [
                                  // Scaled down when many Moves or a long
                                  // time do not fit a narrow phone.
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment:
                                          AlignmentDirectional.centerStart,
                                      child: Row(
                                        spacing: AppSpace.s2,
                                        children: [moves, time],
                                      ),
                                    ),
                                  ),
                                  pause,
                                ],
                              ),
                              ?tip,
                              Expanded(child: toy),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                spacing: AppSpace.s3,
                                children: [
                                  Flexible(child: undo),
                                  if (hint != null) Flexible(child: hint),
                                ],
                              ),
                            ],
                          ),
                  ),
                  if (floatingTip case final floating?)
                    Positioned(
                      left: 0,
                      top: 0,
                      child: IgnorePointer(
                        child: CompositedTransformFollower(
                          link: floating.link,
                          targetAnchor: floating.edge,
                          followerAnchor: floating.anchor,
                          offset: floating.gap,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: AppLayout.tipMaxWidth,
                            ),
                            child: TipBubble(
                              text: floating.text,
                              pointsUp: floating.pointsUp,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
