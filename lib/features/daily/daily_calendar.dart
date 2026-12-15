import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/art_icon.dart';
import '../../l10n/app_localizations.dart';
import 'calendar_days.dart';
import 'daily_image.dart';

/// The month grid of the Daily tab, for looking only: solved dates carry
/// their picture, frozen dates the freeze icon, and today a ring.
class DailyCalendar extends StatefulWidget {
  const DailyCalendar({
    super.key,
    required this.save,
    required this.today,
    this.imageFor = dailyImage,
  });

  final SaveService save;

  /// The device's date, at midnight.
  final DateTime today;

  /// The picture of the Daily Puzzle of a yyyy-MM-dd.
  final Future<ui.Image> Function(String date) imageFor;

  @override
  State<DailyCalendar> createState() => _DailyCalendarState();
}

class _DailyCalendarState extends State<DailyCalendar> {
  late DateTime _month = widget.today;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final dates = MaterialLocalizations.of(context);
    final today = widget.today;
    final solved = widget.save.solvedDates;
    final frozen = widget.save.frozenDates;
    final start = firstRecorded(solved, frozen, today);
    final month = clampMonth(_month, start, today);
    final weekStart = dates.firstDayOfWeekIndex;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppLayout.calendarMaxWidth),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: [
          Row(
            children: [
              AppIconButton(
                icon: const Icon(Icons.chevron_left_rounded),
                label: l10n.calendarPreviousMonth,
                onPressed: hasMonthBefore(month, start)
                    ? () => setState(() => _month = addMonths(month, -1))
                    : null,
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    dates.formatMonthYear(month),
                    style: AppText.heading,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              AppIconButton(
                icon: const Icon(Icons.chevron_right_rounded),
                label: l10n.calendarNextMonth,
                onPressed: hasMonthAfter(month, today)
                    ? () => setState(() => _month = addMonths(month, 1))
                    : null,
              ),
            ],
          ),
          ExcludeSemantics(
            child: Row(
              children: [
                for (var i = 0; i < DateTime.daysPerWeek; i++)
                  Expanded(
                    child: Text(
                      dates.narrowWeekdays[(weekStart + i) %
                          DateTime.daysPerWeek],
                      style: AppText.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
              ],
            ),
          ),
          GridView.count(
            crossAxisCount: DateTime.daysPerWeek,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpace.s1,
            crossAxisSpacing: AppSpace.s1,
            children: [
              for (final day in monthCells(month, firstDayOfWeek: weekStart))
                if (day == null)
                  const SizedBox.shrink()
                else
                  _DayCell(
                    day: day,
                    state: dayState(
                      day,
                      solved: solved,
                      frozen: frozen,
                      today: today,
                      start: start,
                    ),
                    isToday: dateKey(day) == dateKey(today),
                    imageFor: widget.imageFor,
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.state,
    required this.isToday,
    required this.imageFor,
  });

  final DateTime day;
  final DayState state;
  final bool isToday;
  final Future<ui.Image> Function(String date) imageFor;

  @override
  Widget build(BuildContext context) {
    final inactive = state == DayState.future || state == DayState.beforeStart;
    final number = Text(
      '${day.day}',
      style: AppText.label.copyWith(
        color: switch (state) {
          DayState.solved => AppColors.card,
          DayState.future || DayState.beforeStart => AppColors.onDisabled,
          _ => AppColors.text,
        },
        shadows: state == DayState.solved
            ? const [Shadow(color: AppColors.shadow, blurRadius: 4)]
            : null,
      ),
    );
    final cell = Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: inactive ? null : AppColors.track,
      ),
      // Over the picture, so the ring takes no room from it.
      foregroundDecoration: isToday
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.selectedEdge,
                width: AppBorder.edge,
              ),
            )
          : null,
      child: ClipOval(
        child: Stack(
          alignment: Alignment.center,
          fit: StackFit.expand,
          children: [
            if (state == DayState.solved)
              FutureBuilder<ui.Image>(
                future: imageFor(dateKey(day)),
                builder: (context, snapshot) => snapshot.data == null
                    ? const SizedBox.shrink()
                    : RawImage(image: snapshot.data, fit: BoxFit.cover),
              ),
            if (state == DayState.frozen)
              const FractionallySizedBox(
                widthFactor: 0.6,
                heightFactor: 0.6,
                child: FittedBox(child: ArtIcon(Art.streakFreeze, size: 64)),
              ),
            Center(child: number),
          ],
        ),
      ),
    );
    if (state == DayState.beforeStart) return ExcludeSemantics(child: cell);
    return Semantics(
      label: AppLocalizations.of(context)!.calendarDay(
        MaterialLocalizations.of(context).formatFullDate(day),
        switch (state) {
          DayState.solved when isToday => 'solvedToday',
          DayState.solved => 'solved',
          DayState.frozen => 'frozen',
          DayState.missed => 'missed',
          DayState.today => 'today',
          _ => 'future',
        },
      ),
      excludeSemantics: true,
      child: cell,
    );
  }
}
