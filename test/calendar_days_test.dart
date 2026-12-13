import 'package:flutter_test/flutter_test.dart';
import 'package:tile_toy/features/daily/calendar_days.dart';

void main() {
  final today = DateTime(2026, 12, 13);

  DayState stateOf(
    String day, {
    Set<String> solved = const {},
    Set<String> frozen = const {},
    String start = '2026-12-01',
  }) => dayState(
    DateTime.parse(day),
    solved: solved,
    frozen: frozen,
    today: today,
    start: DateTime.parse(start),
  );

  group('dayState', () {
    test('a solved date is solved, today included', () {
      expect(stateOf('2026-12-05', solved: {'2026-12-05'}), DayState.solved);
      expect(stateOf('2026-12-13', solved: {'2026-12-13'}), DayState.solved);
    });

    test('a date a freeze covered is frozen', () {
      expect(stateOf('2026-12-05', frozen: {'2026-12-05'}), DayState.frozen);
    });

    test('solved wins over frozen', () {
      expect(
        stateOf('2026-12-05', solved: {'2026-12-05'}, frozen: {'2026-12-05'}),
        DayState.solved,
      );
    });

    test('today not yet solved is today, an earlier open date is missed', () {
      expect(stateOf('2026-12-13'), DayState.today);
      expect(stateOf('2026-12-12'), DayState.missed);
    });

    test('a date before the start has no state', () {
      expect(stateOf('2026-11-30'), DayState.beforeStart);
    });

    test('a date after today is future, even with a record', () {
      expect(stateOf('2026-12-14'), DayState.future);
      expect(
        stateOf('2026-12-20', solved: {'2026-12-20'}, frozen: {'2026-12-21'}),
        DayState.future,
      );
    });
  });

  group('firstRecorded', () {
    test('is today when nothing is recorded', () {
      expect(firstRecorded({}, {}, today), today);
    });

    test('is the earliest solved or frozen date', () {
      expect(
        firstRecorded({'2026-12-05'}, {'2026-11-28', '2026-12-09'}, today),
        DateTime(2026, 11, 28),
      );
    });

    test('is today when the clock moved back before every record', () {
      expect(firstRecorded({'2026-12-20'}, {}, today), today);
    });

    test('ignores a date that cannot be read', () {
      expect(
        firstRecorded({'oops'}, {'2026-12-02'}, today),
        DateTime(2026, 12, 2),
      );
    });
  });
  group('monthCells', () {
    test('pads the first week up to the weekday the week starts on', () {
      // 1 Dec 2026 is a Tuesday.
      final sundayFirst = monthCells(DateTime(2026, 12), firstDayOfWeek: 0);
      expect(sundayFirst.take(3), [null, null, DateTime(2026, 12, 1)]);
      final mondayFirst = monthCells(DateTime(2026, 12), firstDayOfWeek: 1);
      expect(mondayFirst.take(2), [null, DateTime(2026, 12, 1)]);
    });

    test('has no padding when the month starts on the first weekday', () {
      // 1 Feb 2027 is a Monday.
      final cells = monthCells(DateTime(2027, 2), firstDayOfWeek: 1);
      expect(cells.first, DateTime(2027, 2, 1));
      expect(cells, hasLength(28));
    });

    test('ends on the last day of the month', () {
      final cells = monthCells(DateTime(2028, 2), firstDayOfWeek: 0);
      expect(cells.last, DateTime(2028, 2, 29));
    });
  });

  group('month bounds', () {
    final start = DateTime(2026, 10, 20);

    test('there is a month before every month after the start month', () {
      expect(hasMonthBefore(DateTime(2026, 12), start), isTrue);
      expect(hasMonthBefore(DateTime(2026, 11), start), isTrue);
      expect(hasMonthBefore(DateTime(2026, 10), start), isFalse);
    });

    test('there is a month after every month before the current one', () {
      expect(hasMonthAfter(DateTime(2026, 11), today), isTrue);
      expect(hasMonthAfter(DateTime(2026, 12), today), isFalse);
    });

    test('a month outside the bounds moves to the nearest one', () {
      expect(
        clampMonth(DateTime(2026, 9, 5), start, today),
        DateTime(2026, 10),
      );
      expect(
        clampMonth(DateTime(2027, 3, 5), start, today),
        DateTime(2026, 12),
      );
      expect(clampMonth(DateTime(2026, 11), start, today), DateTime(2026, 11));
    });

    test('moves across a year', () {
      expect(addMonths(DateTime(2026, 12), 1), DateTime(2027));
      expect(addMonths(DateTime(2026, 1), -1), DateTime(2025, 12));
    });
  });
}
