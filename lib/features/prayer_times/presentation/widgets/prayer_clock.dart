/// "15:42", or "3:42 PM" when the phone uses a 12-hour clock.
String formatClock(DateTime time, {required bool h24}) {
  final minutes = time.minute.toString().padLeft(2, '0');
  if (h24) return '${time.hour.toString().padLeft(2, '0')}:$minutes';
  final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
  return '$hour:$minutes ${time.hour < 12 ? 'AM' : 'PM'}';
}

/// "2 h 14 min", "45 min", or "1 min" for anything shorter.
String formatSpan(Duration span) {
  final minutes = (span.inSeconds / 60).ceil();
  if (minutes < 60) return '${minutes < 1 ? 1 : minutes} min';
  final rest = minutes % 60;
  return rest == 0 ? '${minutes ~/ 60} h' : '${minutes ~/ 60} h $rest min';
}
