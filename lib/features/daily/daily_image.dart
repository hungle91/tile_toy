const dailyPoolSize = 30;

/// The id of the picture of the Daily Puzzle of [date], a yyyy-MM-dd. The
/// pool turns once every [dailyPoolSize] days from 1970-01-01, counted on the
/// calendar date alone so no time zone or clock change moves it.
String dailyImageId(String date) {
  final day = DateTime.parse(date);
  final days = DateTime.utc(
    day.year,
    day.month,
    day.day,
  ).difference(DateTime.utc(1970)).inDays;
  return 'daily_${(days % dailyPoolSize + 1).toString().padLeft(2, '0')}';
}
