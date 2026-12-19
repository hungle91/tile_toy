import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/toast.dart';
import '../../core/analytics/analytics_event.dart';
import '../../core/analytics/analytics_mode.dart';
import '../../core/analytics/analytics_service.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/progress/save_service.dart';
import '../../core/reminders/reminders.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../core/widgets/star_row.dart';
import '../../l10n/app_localizations.dart';
import '../journey/level.dart';
import '../share/share_card.dart';
import '../share/share_image.dart';
import '../shell/shell_style.dart';
import '../shell/toy_shell.dart';
import 'game_controller.dart';
import 'new_game_dialog.dart';

/// What a solved Game hands to the Results screen.
class GameResult {
  const GameResult({
    required this.size,
    required this.moves,
    required this.elapsed,
    required this.image,
    this.mode,
    this.level,
    this.stars,
    this.dailyDate,
    this.photoId,
    this.firstGame = false,
  });

  /// the First Game, which only leads Home.
  final bool firstGame;

  final int size;
  final int moves;
  final Duration elapsed;
  final ui.Image image;

  /// How the Game was reached; null for the First Game.
  final Mode? mode;

  /// The Level solved and the stars this Game earned on it, in Journey.
  final Level? level;
  final int? stars;

  /// The date of the Daily Puzzle the Game played.
  final String? dailyDate;

  /// The id of the Photo [image] shows, in My Photos.
  final String? photoId;
}

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({
    super.key,
    required this.result,
    required this.shareImage,
    required this.ads,
    this.analytics = const NoopAnalyticsService(),
    this.reminders,
    this.scratches = true,
    this.shellStyle = ShellStyle.yellow,
    this.levels = const [],
  });

  final GameResult result;
  final ShareImage shareImage;

  /// Counts this Game and may show an interstitial on the way out.
  final AdsService ads;
  final AnalyticsService analytics;

  /// Offers Reminders once, after a solved Daily Puzzle.
  final Reminders? reminders;
  final bool scratches;
  final ShellStyle shellStyle;

  /// The Levels of the Stage, to find the one after [GameResult.level].
  final List<Level> levels;

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  bool _sharing = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    if (!widget.result.firstGame) widget.ads.gameSolved();
    if (widget.result.dailyDate != null &&
        (widget.reminders?.shouldOffer ?? false)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerReminders());
    }
  }

  Future<void> _offerReminders() async {
    final reminders = widget.reminders!;
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final accepted = await confirm(
      context,
      title: l10n.reminderOfferTitle,
      body: l10n.reminderOfferBody,
      action: l10n.reminderOfferAccept,
      cancel: l10n.notNow,
    );
    if (!accepted) return reminders.decline();
    if (!await reminders.turnOn()) {
      showToast(messenger, l10n.remindersBlocked);
    }
  }

  /// Every way out but Share, the back gesture included, goes through here,
  /// so a due interstitial shows before [go].
  Future<void> _leave(void Function() go) async {
    if (_leaving) return;
    _leaving = true;
    await widget.ads.beforeLeavingResults();
    if (mounted) go();
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      SystemNavigator.pop();
    }
  }

  /// [button] is the Share button, where the sheet points on an iPad.
  Future<void> _share(BuildContext button) async {
    final box = button.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _sharing = true);
    try {
      final png = await ShareCard.capture(
        context,
        ShareCard(
          result: widget.result,
          shellStyle: widget.shellStyle,
          scratches: widget.scratches,
        ),
      );
      await widget.shareImage(png, origin);
      if (widget.result.mode case final mode?) {
        widget.analytics.log(
          AnalyticsEvent.shareResult(
            mode: mode.analyticsName,
            size: widget.result.size,
          ),
        );
      }
    } catch (error, stack) {
      debugPrint('Share failed: $error\n$stack');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.shareFailed)),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final ResultsScreen(:result, :levels, :shellStyle, :scratches) = widget;
    final picture = RawImage(image: result.image, fit: BoxFit.cover);
    final level = result.level;
    final index = level == null ? -1 : levels.indexOf(level);
    final next = index >= 0 && index + 1 < levels.length
        ? levels[index + 1]
        : null;
    return PopScope(
      // Blocking the pop only while an ad is due keeps the iOS edge swipe
      // the rest of the time.
      canPop: !widget.ads.interstitialDue,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(_back);
      },
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpace.s4),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    Text(
                      l10n.solved,
                      style: AppText.display,
                      textAlign: TextAlign.center,
                    ),
                    FractionallySizedBox(
                      widthFactor: 0.8,
                      child: ExcludeSemantics(
                        child: ToyShell(
                          style: shellStyle,
                          size: result.size,
                          scratches: scratches,
                          preview: picture,
                          // The row above the picture, with the Parking slot,
                          // stays empty.
                          board: Align(
                            alignment: Alignment.bottomCenter,
                            child: AspectRatio(aspectRatio: 1, child: picture),
                          ),
                        ),
                      ),
                    ),
                    if (result.stars case final stars?)
                      Center(
                        child: StarRow(
                          stars: stars,
                          label: l10n.starsLabel(stars),
                          animate: true,
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: AppSpace.s2,
                      children: [
                        Counter(
                          icon: Icons.swipe_rounded,
                          label: l10n.moves,
                          value: '${result.moves}',
                        ),
                        Counter(
                          icon: Icons.timer_rounded,
                          label: l10n.time,
                          value: formatElapsed(result.elapsed),
                        ),
                      ],
                    ),
                    if (result.firstGame)
                      ...const <Widget>[]
                    else if (result.dailyDate != null)
                      RaisedButton(
                        label: l10n.backToDaily,
                        variant: RaisedButtonVariant.primary,
                        onPressed: () => _leave(() => context.go('/daily')),
                      )
                    else if (result.photoId case final id?)
                      RaisedButton(
                        label: l10n.playAgain,
                        variant: RaisedButtonVariant.primary,
                        // The same Photo at the same size, from a new seed.
                        onPressed: () => _leave(
                          () => context.pushReplacement(
                            '/photos/$id/game/${result.size}',
                          ),
                        ),
                      )
                    else if (level == null)
                      RaisedButton(
                        label: l10n.playAgain,
                        variant: RaisedButtonVariant.primary,
                        onPressed: () => _leave(
                          () => context.pushReplacement('/game/${result.size}'),
                        ),
                      )
                    else ...[
                      RaisedButton(
                        label: l10n.next,
                        variant: RaisedButtonVariant.primary,
                        // The next Level, or the map at the end of the Stage.
                        onPressed: () => _leave(
                          () => next != null
                              ? context.pushReplacement('/level/${next.id}')
                              : context.go('/journey'),
                        ),
                      ),
                      RaisedButton(
                        label: l10n.retry,
                        onPressed: () => _leave(
                          () => context.pushReplacement('/level/${level.id}'),
                        ),
                      ),
                    ],
                    if (!result.firstGame)
                      Builder(
                        builder: (button) => RaisedButton(
                          label: l10n.share,
                          icon: const Icon(Icons.share_rounded),
                          onPressed: _sharing ? null : () => _share(button),
                        ),
                      ),
                    RaisedButton(
                      label: l10n.home,
                      variant: result.firstGame
                          ? RaisedButtonVariant.primary
                          : RaisedButtonVariant.secondary,
                      onPressed: () => _leave(() => context.go('/')),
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
}
