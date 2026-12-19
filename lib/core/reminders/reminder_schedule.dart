import 'package:puzzle_core/puzzle_core.dart';

/// What a Reminder tells the player.
enum ReminderKind { dailyPuzzle, streakAtRisk }

/// One Reminder: when it shows, in device time, and the Streak it names.
typedef Reminder = ({DateTime at, ReminderKind kind, int streak});

const _daysAway = [1, 3, 7, 14];
const _hour = 18;
const _minute = 30;

/// A day-1 Reminder is only for a Streak at least this long.
const _dayOneStreak = 2;

/// The Reminders for a player whose last visit is [today], should they stay
/// away: at 1, 3, 7 and 14 days, then nothing. The first one shows only when
/// the Streak would be lost that day.
///
/// [streak] is the Streak brought up to [today]. Streak freezes are played
/// out day by day, so a Reminder says the Streak is at risk only on the day
/// no freeze is left to cover.
List<Reminder> reminderSchedule({
  required DateTime today,
  required Set<String> solved,
  required StreakState streak,
}) {
  final reminders = <Reminder>[];
  for (final away in _daysAway) {
    final day = DateTime(today.year, today.month, today.day + away);
    final arriving = advanceStreak(streak, solved: solved, today: day);
    final length = currentStreak({...solved, ...arriving.frozen}, day);
    final after = advanceStreak(
      streak,
      solved: solved,
      today: DateTime(day.year, day.month, day.day + 1),
    );
    final atRisk = length > 0 && !after.frozen.contains(dateKey(day));
    if (away == 1 && !(atRisk && length >= _dayOneStreak)) continue;
    reminders.add((
      at: DateTime(day.year, day.month, day.day, _hour, _minute),
      kind: atRisk ? ReminderKind.streakAtRisk : ReminderKind.dailyPuzzle,
      streak: atRisk ? length : 0,
    ));
  }
  return reminders;
}
