import 'package:web/web.dart' as web;

const calendarAvailable = true;
void downloadCalendar(int minute, int duration) {
  final now = DateTime.now();
  var start = DateTime(now.year, now.month, now.day, minute ~/ 60, minute % 60);
  if (start.isBefore(now))
    start = DateTime(
      now.year,
      now.month,
      now.day + 1,
      minute ~/ 60,
      minute % 60,
    );
  String stamp(DateTime t) =>
      t.toIso8601String().split('.').first.replaceAll(RegExp('[-:]'), '');
  final data = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//HireDrill//Practice//ID',
    'BEGIN:VEVENT',
    'UID:daily-practice@hiredrill.local',
    'DTSTAMP:${stamp(now.toUtc())}Z',
    'DTSTART:${stamp(start)}',
    'DURATION:PT${duration}M',
    'RRULE:FREQ=DAILY',
    'SUMMARY:Latihan HireDrill',
    'BEGIN:VALARM',
    'ACTION:DISPLAY',
    'TRIGGER:PT0M',
    'DESCRIPTION:Latihan HireDrill',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
    '',
  ].join('\r\n');
  (web.HTMLAnchorElement()
        ..download = 'HireDrill.ics'
        ..href =
            'data:text/calendar;charset=utf-8,${Uri.encodeComponent(data)}')
      .click();
}
