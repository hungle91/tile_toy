import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/images/puzzle_images.dart';
import '../../core/monetization/ads_service.dart';
import '../../core/monetization/reward_offer.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/art_icon.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../game/game_controller.dart';
import 'daily_calendar.dart';
import 'daily_image.dart';

/// The Daily tab: the Streak, Play today's Puzzle, the countdown to the next
/// one and, once solved, today's result.
class DailyScreen extends StatelessWidget {
  const DailyScreen({
    super.key,
    required this.save,
    required this.now,
    required this.images,
    required this.ads,
  });

  final SaveService save;
  final PuzzleImages images;
  final AdsService ads;

  /// The device's clock; the Daily Puzzle changes at its midnight.
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: LayoutBuilder(
          builder: (context, box) {
            final size = MediaQuery.sizeOf(context);
            final wide =
                box.maxWidth >= AppLayout.twoColumnMinWidth &&
                size.width > size.height;
            return Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: wide
                      ? 2 * AppLayout.contentMaxWidth + AppSpace.s4
                      : AppLayout.contentMaxWidth,
                ),
                child: _Today(
                  save: save,
                  now: now,
                  builder: (context, today, record, countdown) {
                    final play = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: AppSpace.s4,
                      children: [
                        Text(l10n.dailyTitle, style: AppText.title),
                        Wrap(
                          spacing: AppSpace.s2,
                          runSpacing: AppSpace.s2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            _StreakChip(save: save),
                            AppChip(
                              icon: const ArtIcon(Art.streakFreeze),
                              label: l10n.streakFreezes(save.streakFreezes),
                            ),
                            RewardOffer(
                              ads: ads,
                              eligible: save.streakFreezes < maxStreakFreezes,
                              builder: (context, offerReady) => offerReady
                                  ? RaisedButton(
                                      label: l10n.freezeOffer,
                                      icon: const Icon(
                                        Icons.ondemand_video_rounded,
                                      ),
                                      onPressed: () => showRewardDialog(
                                        context,
                                        ads,
                                        placement: 'streak_freeze',
                                        offer: l10n.freezeOfferBody,
                                        thanks: l10n.freezeRewarded,
                                        grant: save.grantStreakFreeze,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                          ],
                        ),
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.s3,
                            children: [
                              if (record != null) ...[
                                Text(l10n.dailySolved, style: AppText.heading),
                                Row(
                                  spacing: AppSpace.s2,
                                  children: [
                                    Counter(
                                      icon: Icons.swipe_rounded,
                                      label: l10n.moves,
                                      value: '${record.moves}',
                                    ),
                                    Counter(
                                      icon: Icons.timer_rounded,
                                      label: l10n.time,
                                      value: formatElapsed(record.time),
                                    ),
                                  ],
                                ),
                                Text(
                                  l10n.dailyFirstSolve,
                                  style: AppText.caption,
                                ),
                              ],
                              RaisedButton(
                                label: record == null ? l10n.play : l10n.replay,
                                variant: RaisedButtonVariant.primary,
                                onPressed: () => context.push('/daily/$today'),
                              ),
                              Text(
                                countdown,
                                style: AppText.caption,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ],
                    );
                    final calendar = AppCard(
                      child: Center(
                        child: DailyCalendar(
                          save: save,
                          today: DateTime.parse(today),
                          imageFor: (date) => images.thumb(dailyImageId(date)),
                        ),
                      ),
                    );
                    return wide
                        ? Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: AppSpace.s4,
                            children: [
                              Expanded(child: play),
                              Expanded(child: calendar),
                            ],
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: AppSpace.s4,
                            children: [play, calendar],
                          );
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The Daily card on Home: the Streak, the countdown and Play, or today's
/// result once the Daily Puzzle is solved.
class DailyCard extends StatelessWidget {
  const DailyCard({super.key, required this.save, required this.now});

  final SaveService save;
  final DateTime Function() now;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppCard(
      child: _Today(
        save: save,
        now: now,
        builder: (context, today, record, countdown) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              spacing: AppSpace.s2,
              children: [
                Expanded(child: Text(l10n.dailyTitle, style: AppText.heading)),
                _StreakChip(save: save),
              ],
            ),
            const SizedBox(height: AppSpace.s1),
            if (record != null)
              Text(
                l10n.dailyResult(record.moves, formatElapsed(record.time)),
                style: AppText.caption,
              ),
            Text(countdown, style: AppText.caption),
            const SizedBox(height: AppSpace.s4),
            if (record == null)
              RaisedButton(
                label: l10n.play,
                onPressed: () => context.push('/daily/$today'),
              )
            else
              RaisedButton(
                label: l10n.seeResult,
                onPressed: () => context.go('/daily'),
              ),
          ],
        ),
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  const _StreakChip({required this.save});

  final SaveService save;

  @override
  Widget build(BuildContext context) => AppChip(
    icon: const ArtIcon(Art.streak),
    label: AppLocalizations.of(context)!.streakDays(save.streak),
  );
}

/// Builds with today's date, its Daily record and the countdown to the next
/// Daily Puzzle. Rebuilds every second and when the save changes, so the
/// date moves on at midnight.
class _Today extends StatefulWidget {
  const _Today({required this.save, required this.now, required this.builder});

  final SaveService save;
  final DateTime Function() now;
  final Widget Function(
    BuildContext context,
    String today,
    DailyRecord? record,
    String countdown,
  )
  builder;

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.save,
    builder: (context, _) {
      final now = widget.now();
      final today = dateKey(now);
      final next = DateTime(now.year, now.month, now.day + 1);
      return widget.builder(
        context,
        today,
        widget.save.dailyRecord(today),
        AppLocalizations.of(context)!
            .nextPuzzleIn(formatCountdown(next.difference(now))),
      );
    },
  );
}

/// Time left as hh:mm:ss.
String formatCountdown(Duration left) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(left.inHours)}:${two(left.inMinutes % 60)}:'
      '${two(left.inSeconds % 60)}';
}
