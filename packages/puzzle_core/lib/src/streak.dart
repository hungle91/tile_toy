/// The most Streak freezes a player holds.
const maxStreakFreezes = 2;

/// What the Streak rules remember: the Streak freezes held, the dates a
/// freeze covered, and the last date checked. Dates are [dateKey]s.
typedef StreakState = ({int freezes, Set<String> frozen, String? checked});

const StreakState noStreak = (freezes: 0, frozen: {}, checked: null);

/// The calendar date of [time] as yyyy-MM-dd.
String dateKey(DateTime time) => time.toIso8601String().substring(0, 10);

DateTime _shift(DateTime date, int days) =>
    DateTime(date.year, date.month, date.day + days);

/// The Streak on [today]: how many dates of [covered] (solved or frozen)
/// stand in a row up to today, or up to yesterday while today is not covered.
int currentStreak(Set<String> covered, DateTime today) {
  var day = covered.contains(dateKey(today)) ? today : _shift(today, -1);
  var streak = 0;
  for (; covered.contains(dateKey(day)); day = _shift(day, -1)) {
    streak++;
  }
  return streak;
}

/// The longest run of consecutive dates in [covered].
int longestRun(Set<String> covered) {
  var longest = 0;
  for (final key in covered) {
    final start = DateTime.tryParse(key);
    if (start == null || covered.contains(dateKey(_shift(start, -1)))) {
      continue;
    }
    var length = 1;
    while (covered.contains(dateKey(_shift(start, length)))) {
      length++;
    }
    if (length > longest) longest = length;
  }
  return longest;
}

/// Brings [state] up to [today], one day at a time. A missed day uses a
/// freeze while the Streak is above 0 and one is held; every Monday adds a
/// freeze up to [maxStreakFreezes], before that Monday can be missed.
///
/// Nothing changes when [today] is not after the last date checked, so a
/// clock moved backward does no harm. The date [playing], of an unfinished
/// Daily Game, is not checked yet: it may still be solved.
StreakState advanceStreak(
  StreakState state, {
  required Set<String> solved,
  required DateTime today,
  String? playing,
}) {
  final todayKey = dateKey(today);
  var day = DateTime.tryParse(state.checked ?? '');
  if (day == null) {
    return (freezes: state.freezes, frozen: state.frozen, checked: todayKey);
  }
  var freezes = state.freezes;
  final frozen = {...state.frozen};
  bool covered(String key) => solved.contains(key) || frozen.contains(key);

  var key = dateKey(day);
  while (key.compareTo(todayKey) < 0 && key != playing) {
    if (freezes > 0 && !covered(key) && covered(dateKey(_shift(day!, -1)))) {
      freezes--;
      frozen.add(key);
    }
    day = _shift(day!, 1);
    key = dateKey(day);
    if (day.weekday == DateTime.monday && freezes < maxStreakFreezes) {
      freezes++;
    }
  }
  return (freezes: freezes, frozen: frozen, checked: key);
}
