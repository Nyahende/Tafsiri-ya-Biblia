/// Calendar-based scheduling: construct local wall-clock dates rather than
/// adding 24 hours, which is unsafe across daylight-saving transitions.
class DailyNotificationSlot {
  const DailyNotificationSlot(this.time);

  final DateTime time;
  bool get isDiscovery => time.hour == 13;
  int get dateCode => (time.year % 100) * 10000 + time.month * 100 + time.day;
  int get id => isDiscovery ? 70000000 + dateCode : dateCode * 100 + time.hour;

  Map<String, Object> toNative({
    required String title,
    required String body,
    required String payload,
  }) => {
    'id': id,
    'year': time.year,
    'month': time.month,
    'day': time.day,
    'hour': time.hour,
    'title': title,
    'body': body,
    'payload': payload,
    'discovery': isDiscovery,
  };
}

class DailyNotificationSchedule {
  const DailyNotificationSchedule._();

  static const androidDays = 90;
  static const hours = [7, 13, 19];

  static List<DailyNotificationSlot> futureSlots(DateTime now, int days) {
    final slots = <DailyNotificationSlot>[];
    for (var i = 0; i < days; i++) {
      for (final hour in hours) {
        final time = DateTime(now.year, now.month, now.day + i, hour);
        if (time.isAfter(now)) {
          slots.add(DailyNotificationSlot(time));
        }
      }
    }
    return slots;
  }

  static String planKey(DateTime now) =>
      'v1-${now.year}-${now.month}-${now.day}';

  // Identify only local schedules from the old daily scheduler.
  // Mahubiri IDs and MB payloads are deliberately excluded.
  static bool isLegacyDaily(int id, String? payload) {
    if (id >= 1000000000 || payload == null || payload.startsWith('MB|')) {
      return false;
    }
    if (payload.startsWith('JW|')) {
      return id >= 70000000 && id < 71000000;
    }
    final parts = payload.split('|');
    if (parts.length != 4 ||
        parts.skip(1).any((p) => int.tryParse(p) == null)) {
      return false;
    }
    return (id > 0 && id <= 991231) ||
        (id >= 1000000 && id <= 99123199 && (id % 100 == 7 || id % 100 == 19));
  }
}
