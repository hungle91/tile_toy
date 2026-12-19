import 'package:flutter_test/flutter_test.dart';
import 'package:puzzle_core/puzzle_core.dart';
import 'package:tile_toy/core/reminders/reminder_schedule.dart';

StreakState _streak(DateTime today, {int freezes = 0}) =>
    (freezes: freezes, frozen: const {}, checked: dateKey(today));

void main() {
  // A Saturday; the Monday after it, 2026-12-21, adds a Streak freeze.
  final saturday = DateTime(2026, 12, 19, 9, 15);
  final monday = DateTime(2026, 12, 21, 23, 40);

  test('a Streak with no freeze is at risk the day after the last visit', () {
    final reminders = reminderSchedule(
      today: saturday,
      solved: {'2026-12-17', '2026-12-18', '2026-12-19'},
      streak: _streak(saturday),
    );

    expect(reminders, [
      (
        at: DateTime(2026, 12, 20, 18, 30),
        kind: ReminderKind.streakAtRisk,
        streak: 3,
      ),
      (
        at: DateTime(2026, 12, 22, 18, 30),
        kind: ReminderKind.dailyPuzzle,
        streak: 0,
      ),
      (
        at: DateTime(2026, 12, 26, 18, 30),
        kind: ReminderKind.dailyPuzzle,
        streak: 0,
      ),
      (
        at: DateTime(2027, 1, 2, 18, 30),
        kind: ReminderKind.dailyPuzzle,
        streak: 0,
      ),
    ]);
  });

  test('a player with no Streak hears nothing on day 1', () {
    final reminders = reminderSchedule(
      today: saturday,
      solved: const {},
      streak: _streak(saturday),
    );

    expect(reminders.map((r) => (r.at.day, r.kind)), [
      (22, ReminderKind.dailyPuzzle),
      (26, ReminderKind.dailyPuzzle),
      (2, ReminderKind.dailyPuzzle),
    ]);
  });

  test('a 1-day Streak is not worth a reminder on day 1', () {
    final reminders = reminderSchedule(
      today: saturday,
      solved: {'2026-12-19'},
      streak: _streak(saturday),
    );

    expect(reminders.first.at, DateTime(2026, 12, 22, 18, 30));
  });

  test('Streak freezes move the risk to the day they run out', () {
    final reminders = reminderSchedule(
      today: monday,
      solved: {
        '2026-12-17',
        '2026-12-18',
        '2026-12-19',
        '2026-12-20',
        '2026-12-21',
      },
      streak: _streak(monday, freezes: 2),
    );

    expect(reminders, [
      (
        at: DateTime(2026, 12, 24, 18, 30),
        kind: ReminderKind.streakAtRisk,
        streak: 7,
      ),
      (
        at: DateTime(2026, 12, 28, 18, 30),
        kind: ReminderKind.dailyPuzzle,
        streak: 0,
      ),
      (
        at: DateTime(2027, 1, 4, 18, 30),
        kind: ReminderKind.dailyPuzzle,
        streak: 0,
      ),
    ]);
  });

  test('the freeze a Monday adds keeps the Streak safe one more day', () {
    final reminders = reminderSchedule(
      today: saturday,
      solved: {'2026-12-18', '2026-12-19'},
      streak: _streak(saturday, freezes: 1),
    );

    // Sunday uses the freeze held, Monday the one it adds; Tuesday has none.
    expect(reminders.first, (
      at: DateTime(2026, 12, 22, 18, 30),
      kind: ReminderKind.streakAtRisk,
      streak: 4,
    ));
  });

  test('nothing is scheduled past day 14', () {
    final reminders = reminderSchedule(
      today: saturday,
      solved: const {},
      streak: _streak(saturday),
    );

    expect(reminders.last.at, DateTime(2027, 1, 2, 18, 30));
  });

  test('a return visit starts the schedule again from that day', () {
    final back = DateTime(2026, 12, 30, 7);
    final reminders = reminderSchedule(
      today: back,
      solved: const {},
      streak: _streak(back),
    );

    expect(reminders.map((r) => r.at), [
      DateTime(2027, 1, 2, 18, 30),
      DateTime(2027, 1, 6, 18, 30),
      DateTime(2027, 1, 13, 18, 30),
    ]);
  });
}
