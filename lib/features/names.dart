import '../progress/play_record.dart';

const weekdayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String dayLabel(Day day, Day today) => switch (day.daysUntil(today)) {
  0 => 'Today',
  1 => 'Yesterday',
  _ =>
    '${weekdayNames[day.weekday - 1]} ${day.dayOfMonth} '
        '${monthNames[day.month - 1]}',
};
