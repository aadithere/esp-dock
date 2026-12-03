const List<String> _weekdays = <String>[
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

const List<String> _months = <String>[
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

String _two(int value) => value.toString().padLeft(2, '0');

String formatClock(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

String formatDate(DateTime time) =>
    '${_weekdays[time.weekday - 1]}, ${_months[time.month - 1]} ${time.day}';

String formatAge(DateTime? moment, {DateTime? now}) {
  if (moment == null) return 'never';
  final Duration age = (now ?? DateTime.now()).difference(moment);
  if (age.inSeconds < 2) return 'just now';
  if (age.inSeconds < 60) return '${age.inSeconds}s ago';
  if (age.inMinutes < 60) return '${age.inMinutes}m ago';
  if (age.inHours < 24) return '${age.inHours}h ago';
  return '${age.inDays}d ago';
}

String formatTemperature(double? celsius) =>
    celsius == null ? '—' : '${celsius.toStringAsFixed(1)}°';

String formatHumidity(double? percent) =>
    percent == null ? '—' : '${percent.round()}%';

String formatPressure(double? hectopascal) =>
    hectopascal == null ? '—' : hectopascal.toStringAsFixed(1);

String formatAltitude(double? metres) {
  if (metres == null) return '—';
  return '${metres >= 0 ? '+' : '−'}${metres.abs().toStringAsFixed(1)}';
}

String formatHeartRate(int? bpm) => bpm == null ? '—' : '$bpm';

String greeting(DateTime time) {
  if (time.hour < 5) return 'Late night';
  if (time.hour < 12) return 'Good morning';
  if (time.hour < 17) return 'Good afternoon';
  if (time.hour < 21) return 'Good evening';
  return 'Winding down';
}
