import 'package:puzzle_core/puzzle_core.dart';

/// What the calendar shows for one date.
enum DayState { solved, frozen, missed, today, future, beforeStart }

/// The state of [day]. [solved] and [frozen] are [dateKey]s. A date after
/// [today] is future even when the save has a record for it, which happens
/// after the device clock moved backward.
DayState dayState(
  DateTime day, {
  required Set<String> solved,
  required Set<String> frozen,
  required DateTime today,
  required DateTime start,
}) {
  final key = dateKey(day);
  if (key.compareTo(dateKey(today)) > 0) return DayState.future;
  if (key.compareTo(dateKey(start)) < 0) return DayState.beforeStart;
  if (solved.contains(key)) return DayState.solved;
  if (frozen.contains(key)) return DayState.frozen;
  return key == dateKey(today) ? DayState.today : DayState.missed;
}

/// The earliest solved or frozen date, or [today] when there is none or
/// every record lies after it.
DateTime firstRecorded(Set<String> solved, Set<String> frozen, DateTime today) {
  var first = DateTime(today.year, today.month, today.day);
  for (final key in {...solved, ...frozen}) {
    final date = DateTime.tryParse(key);
    if (date != null && date.isBefore(first)) first = date;
  }
  return first;
}

/// The cells of [month]'s grid in week order: null padding up to the first
/// day, then every date. [firstDayOfWeek] counts from 0 = Sunday, as
/// `MaterialLocalizations.firstDayOfWeekIndex` does.
List<DateTime?> monthCells(DateTime month, {required int firstDayOfWeek}) {
  final first = DateTime(month.year, month.month);
  final length = DateTime(month.year, month.month + 1, 0).day;
  final padding =
      (first.weekday % DateTime.daysPerWeek - firstDayOfWeek + 7) % 7;
  return [
    for (var i = 0; i < padding; i++) null,
    for (var day = 1; day <= length; day++)
      DateTime(month.year, month.month, day),
  ];
}

DateTime addMonths(DateTime month, int delta) =>
    DateTime(month.year, month.month + delta);

bool hasMonthBefore(DateTime month, DateTime start) => DateTime(
  month.year,
  month.month,
).isAfter(DateTime(start.year, start.month));

bool hasMonthAfter(DateTime month, DateTime today) => DateTime(
  month.year,
  month.month,
).isBefore(DateTime(today.year, today.month));

/// [month] as the first of its month, moved into the months from [start]'s to
/// [today]'s. The clock may have moved since a month was chosen.
DateTime clampMonth(DateTime month, DateTime start, DateTime today) {
  final first = DateTime(start.year, start.month);
  final last = DateTime(today.year, today.month);
  final chosen = DateTime(month.year, month.month);
  if (chosen.isBefore(first)) return first;
  return chosen.isAfter(last) ? last : chosen;
}
