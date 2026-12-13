import 'package:puzzle_core/puzzle_core.dart';
import 'package:test/test.dart';

/// A date of December 2026; the 14th is a Monday.
DateTime dec(int day) => DateTime(2026, 12, day);
String key(int day) => dateKey(dec(day));

void main() {
  // The Daily Puzzles of Tuesday the 15th and Wednesday the 16th are solved.
  final solved = {key(15), key(16)};

  StreakState held(int freezes, int checked) =>
      (freezes: freezes, frozen: const {}, checked: key(checked));

  int streak(StreakState state, int today, [Set<String>? solvedDates]) =>
      currentStreak({...solvedDates ?? solved, ...state.frozen}, dec(today));

  test('the Streak counts the dates in a row up to today, or up to '
      'yesterday while today is not solved', () {
    expect(currentStreak(solved, dec(16)), 2);
    expect(currentStreak(solved, dec(17)), 2);
    expect(currentStreak(solved, dec(18)), 0);
    expect(currentStreak({}, dec(18)), 0);
  });

  test('one missed day uses a freeze and keeps the Streak', () {
    final state = advanceStreak(held(1, 16), solved: solved, today: dec(18));
    expect(state.frozen, {key(17)});
    expect(state.freezes, 0);
    expect(state.checked, key(18));
    expect(streak(state, 18), 3);
  });

  test('two missed days use two freezes', () {
    final state = advanceStreak(held(2, 16), solved: solved, today: dec(19));
    expect(state.frozen, {key(17), key(18)});
    expect(state.freezes, 0);
    expect(streak(state, 19), 4);
  });

  test('two missed days with one freeze use it, then the Streak is 0', () {
    final state = advanceStreak(held(1, 16), solved: solved, today: dec(19));
    expect(state.frozen, {key(17)});
    expect(state.freezes, 0);
    expect(streak(state, 19), 0);
  });

  test('a missed day uses no freeze while the Streak is 0', () {
    final state = advanceStreak(held(2, 10), solved: solved, today: dec(13));
    expect(state.frozen, isEmpty);
    expect(state.freezes, 2);
  });

  test('every Monday adds a freeze, up to 2', () {
    final all = {for (var day = 7; day <= 21; day++) key(day)};
    StreakState on(int freezes, int today) =>
        advanceStreak(held(freezes, 6), solved: all, today: dec(today));
    // The 7th, 14th and 21st are Mondays.
    expect(on(0, 6).freezes, 0);
    expect(on(0, 7).freezes, 1);
    expect(on(0, 13).freezes, 1);
    expect(on(0, 14).freezes, 2);
    expect(on(0, 21).freezes, 2);
    expect(on(2, 7).freezes, 2);
  });

  test('a missed Monday gets its freeze before it is missed', () {
    final sunday = {key(20)};
    final state = advanceStreak(held(0, 20), solved: sunday, today: dec(22));
    expect(state.frozen, {key(21)});
    expect(state.freezes, 0);
    expect(streak(state, 22, sunday), 2);
  });

  test('the clock moved backward changes nothing', () {
    final before = (freezes: 1, frozen: {key(17)}, checked: key(18));
    for (final today in [dec(18), dec(16), DateTime(2020)]) {
      final state = advanceStreak(before, solved: solved, today: today);
      expect(state.freezes, 1);
      expect(state.frozen, {key(17)});
      expect(state.checked, key(18));
    }
  });

  test('the first run only marks today', () {
    final state = advanceStreak(noStreak, solved: solved, today: dec(21));
    expect(state.freezes, 0);
    expect(state.frozen, isEmpty);
    expect(state.checked, key(21));
  });

  test('the date of an unfinished Daily Game is not checked yet', () {
    final state = advanceStreak(
      held(1, 16),
      solved: solved,
      today: dec(19),
      playing: key(17),
    );
    expect(state.frozen, isEmpty);
    expect(state.freezes, 1);
    expect(state.checked, key(17));
  });

  test('the longest Streak is the longest run of dates, across months', () {
    expect(longestRun({}), 0);
    expect(longestRun({'2026-11-29', '2026-11-30', '2026-12-01', key(10)}), 3);
    expect(longestRun({key(1), key(3), key(4)}), 2);
  });
}
