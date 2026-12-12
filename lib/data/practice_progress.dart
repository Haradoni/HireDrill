const xpPerCompletion = 25;
const xpPerProfileLevel = 100;

final class PracticeProgress {
  PracticeProgress({
    required int completed,
    required DateTime now,
    required Iterable<DateTime> recentCompletions,
  }) : totalXp = completed * xpPerCompletion {
    final weeks = List.filled(14, 0);
    final firstDay = calendarDay(now).subtract(Duration(days: now.weekday + 6));
    for (final date in recentCompletions) {
      final day = calendarDay(date).difference(firstDay).inDays;
      if (day >= 0 && day < weeks.length) weeks[day]++;
    }
    lastWeek = List.unmodifiable(weeks.take(7));
    thisWeek = List.unmodifiable(weeks.skip(7));
  }

  final int totalXp;
  int get level => 1 + totalXp ~/ xpPerProfileLevel;
  int get levelXp => totalXp % xpPerProfileLevel;
  late final List<int> thisWeek;
  late final List<int> lastWeek;

  // UTC represents a calendar label here, so DST cannot shift the day index.
  static DateTime calendarDay(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);
}
