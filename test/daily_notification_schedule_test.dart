import 'package:flutter_test/flutter_test.dart';
import 'package:jifunzebiblia/services/daily_notification_schedule.dart';

void main() {
  test('all three daily reminders are scheduled at confirmed local hours', () {
    final plan = DailyNotificationSchedule.futureSlots(
      DateTime(2026, 12, 31, 6),
      2,
    );
    expect(plan.map((s) => s.time.hour), [7, 13, 19, 7, 13, 19]);
    expect(plan[3].time, DateTime(2027, 1, 1, 7));
    expect(plan[1].isDiscovery, true);
    expect(plan[0].isDiscovery, false);
    expect(plan[0].id, 26123107);
    expect(plan[1].id, 70261231);
    expect(plan[2].id, 26123119);
  });

  test('elapsed slots are never backfilled when creating a fresh plan', () {
    final plan = DailyNotificationSchedule.futureSlots(
      DateTime(2026, 12, 31, 13),
      2,
    );
    expect(plan.map((s) => s.time.hour), [19, 7, 13, 19]);
  });

  test('90-day plan contains unique IDs, including leap day', () {
    final plan = DailyNotificationSchedule.futureSlots(
      DateTime(2028, 2, 28),
      90,
    );
    expect(plan.length, 270);
    expect(plan.map((s) => s.id).toSet().length, 270);
    expect(plan.any((s) => s.time == DateTime(2028, 2, 29, 13)), true);
  });

  test('migration protects Mafundisho and unrelated local notifications', () {
    expect(
      DailyNotificationSchedule.isLegacyDaily(26123107, 'Zaburi|23|150|1'),
      true,
    );
    expect(
      DailyNotificationSchedule.isLegacyDaily(261231, 'Zaburi|23|150|1'),
      true,
    );
    expect(
      DailyNotificationSchedule.isLegacyDaily(70261231, 'JW|sample'),
      true,
    );
    expect(
      DailyNotificationSchedule.isLegacyDaily(1000000001, 'MB|sermon'),
      false,
    );
    expect(DailyNotificationSchedule.isLegacyDaily(5, 'other'), false);
    expect(DailyNotificationSchedule.isLegacyDaily(70261231, null), false);
  });

  test('native record preserves content, slot, and tap payload', () {
    const body = 'Neno la Mungu';
    final slot = DailyNotificationSlot(DateTime(2027, 1, 1, 19));
    final record = slot.toNative(
      title: 'Neno la Leo',
      body: body,
      payload: 'Zaburi|23|150|1',
    );
    expect(record['hour'], 19);
    expect(record['year'], 2027);
    expect(record['body'], body);
    expect(record['payload'], 'Zaburi|23|150|1');
    expect(record['discovery'], false);
  });
}
