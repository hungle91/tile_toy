import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';
import '../game/game_controller.dart';

/// The Daily tab: Play today's Puzzle, the countdown to the next one and,
/// once solved, today's result.
class DailyScreen extends StatefulWidget {
  const DailyScreen({super.key, required this.save, required this.now});

  final SaveService save;

  /// The device's clock; the Daily Puzzle changes at its midnight.
  final DateTime Function() now;

  @override
  State<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends State<DailyScreen> {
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final now = widget.now();
    final today = dateKey(now);
    final untilNext = DateTime(
      now.year,
      now.month,
      now.day + 1,
    ).difference(now);
    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpace.s4),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Text(l10n.dailyTitle, style: AppText.title),
                AppCard(
                  child: ListenableBuilder(
                    listenable: widget.save,
                    builder: (context, _) {
                      final record = widget.save.dailyRecord(today);
                      return Column(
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
                            Text(l10n.dailyFirstSolve, style: AppText.caption),
                          ],
                          RaisedButton(
                            label: record == null ? l10n.play : l10n.replay,
                            variant: RaisedButtonVariant.primary,
                            onPressed: () => context.push('/daily/$today'),
                          ),
                          Text(
                            l10n.nextPuzzleIn(formatCountdown(untilNext)),
                            style: AppText.caption,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Time left as hh:mm:ss.
String formatCountdown(Duration left) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(left.inHours)}:${two(left.inMinutes % 60)}:'
      '${two(left.inSeconds % 60)}';
}
