import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_time_calculator.dart';
import 'package:islamic_app/features/prayer_times/data/datasources/prayer_times_local_data_source.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:islamic_app/features/prayer_times/presentation/providers/prayer_times_cubit.dart';
import 'package:islamic_app/features/prayer_times/presentation/widgets/prayer_clock.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _istanbul = PrayerLocation(41.01, 28.98);

class _FakeRepository implements PrayerTimesRepository {
  final _calculator = PrayerTimeCalculator();
  PrayerSettings stored = const PrayerSettings();
  PrayerLocation? location;
  LocationException? locateError;
  bool notificationsAllowed;
  final scheduled = <PrayerSettings>[];

  _FakeRepository({
    this.location,
    this.locateError,
    this.notificationsAllowed = true,
  });

  @override
  PrayerSettings settings() => stored;

  @override
  Future<void> saveSettings(PrayerSettings settings) async => stored = settings;

  @override
  PrayerLocation? savedLocation() => location;

  @override
  Future<PrayerLocation> locate({required bool ask}) async {
    if (locateError case final error?) throw error;
    return location = _istanbul;
  }

  @override
  Future<void> openLocationSettings({required bool forApp}) async {}

  @override
  PrayerDay day(PrayerLocation location, DateTime date, PrayerSettings settings) =>
      _calculator.day(location, date, settings);

  @override
  Future<bool> allowReminders() async => notificationsAllowed;

  @override
  Future<void> openReminderSettings() async {}

  @override
  Future<void> scheduleReminders(PrayerLocation location, PrayerSettings settings) async =>
      scheduled.add(settings);
}

void main() {
  group('each prayer has an end', () {
    final calculator = PrayerTimeCalculator();
    final day = calculator.day(_istanbul, DateTime(2026, 6, 21), const PrayerSettings());
    final [fajr, dhuhr, asr, maghrib, isha] = day.windows;

    test('in the order of the day', () {
      expect(day.windows.map((w) => w.prayer), dailyPrayers);
      for (final window in day.windows) {
        expect(window.end.isAfter(window.start), isTrue, reason: '${window.prayer}');
      }
    });

    test('Fajr ends at sunrise, the others when the next begins', () {
      expect(fajr.end, day.sunrise);
      expect(dhuhr.end, asr.start);
      expect(asr.end, maghrib.start);
      expect(maghrib.end, isha.start);
    });

    test("Isha lasts until the next day's Fajr", () {
      final tomorrow = calculator.day(_istanbul, DateTime(2026, 6, 22), const PrayerSettings());
      expect(isha.end, tomorrow.windows.first.start);
    });

    test('Hanafi Asr begins later and so ends Dhuhr later', () {
      final standard = calculator.day(
        _istanbul,
        DateTime(2026, 6, 21),
        const PrayerSettings(hanafiAsr: false),
      );
      expect(asr.start.isAfter(standard.windows[2].start), isTrue);
      expect(dhuhr.end.isAfter(standard.windows[1].end), isTrue);
    });
  });

  group('the prayer due now', () {
    final day = DateTime(2026, 6, 21);
    DateTime at(int hour, [int minute = 0]) => day.add(Duration(hours: hour, minutes: minute));
    final timeline = [
      PrayerWindow(prayer: QadaPrayer.isha, start: at(-3), end: at(3)),
      PrayerWindow(prayer: QadaPrayer.fajr, start: at(3), end: at(5)),
      PrayerWindow(prayer: QadaPrayer.dhuhr, start: at(13), end: at(17)),
    ];
    PrayerTimesState stateAt(DateTime now) =>
        PrayerTimesState(settings: const PrayerSettings(), timeline: timeline, now: now);

    test("after midnight it is still yesterday's Isha", () {
      expect(stateAt(at(1)).current?.prayer, QadaPrayer.isha);
      expect(stateAt(at(1)).next?.prayer, QadaPrayer.fajr);
    });

    test('between sunrise and Dhuhr none is due, Dhuhr is next', () {
      expect(stateAt(at(9)).current, isNull);
      expect(stateAt(at(9)).next?.prayer, QadaPrayer.dhuhr);
    });

    test('a window includes its start but not its end', () {
      expect(stateAt(at(13)).current?.prayer, QadaPrayer.dhuhr);
      expect(stateAt(at(17)).current, isNull);
      expect(timeline[2].elapsed(at(15)), 0.5);
    });
  });

  group('PrayerTimesCubit', () {
    test('without a place yet, asks for one', () async {
      final cubit = PrayerTimesCubit(_FakeRepository());
      await cubit.start();
      expect(cubit.state.status, PrayerTimesStatus.needsLocation);
      await cubit.close();
    });

    test('with a saved place, shows today and schedules reminders', () async {
      final repository = _FakeRepository(
        location: _istanbul,
        locateError: const LocationException(LocationProblem.denied),
      );
      final cubit = PrayerTimesCubit(repository);
      await cubit.start();

      expect(cubit.state.status, PrayerTimesStatus.ready);
      expect(cubit.state.today?.windows, hasLength(5));
      expect(cubit.state.timeline, hasLength(7));
      expect(repository.scheduled, hasLength(1), reason: 'a failed quiet refresh keeps the last place');
      await cubit.close();
    });

    test('muting a prayer saves it and reschedules', () async {
      final repository = _FakeRepository(location: _istanbul);
      final cubit = PrayerTimesCubit(repository);
      await cubit.start();

      await cubit.toggleReminder(QadaPrayer.fajr);
      expect(repository.stored.remindsOf(QadaPrayer.fajr), isFalse);
      expect(repository.stored.remindsOf(QadaPrayer.isha), isTrue);
      expect(repository.scheduled.last.muted, {QadaPrayer.fajr});

      await cubit.toggleReminder(QadaPrayer.fajr);
      expect(repository.stored.remindsOf(QadaPrayer.fajr), isTrue);
      await cubit.close();
    });

    test('refused notifications turn reminders off', () async {
      final repository = _FakeRepository(notificationsAllowed: false);
      final cubit = PrayerTimesCubit(repository);
      await cubit.start();

      await cubit.useMyLocation();
      expect(cubit.state.status, PrayerTimesStatus.ready);
      expect(cubit.state.settings.reminders, isFalse);
      expect(cubit.state.remindersBlocked, isTrue);

      await cubit.setReminders(true);
      expect(cubit.state.settings.reminders, isFalse, reason: 'still not allowed');
      await cubit.close();
    });

    test('a refused location is explained, and nothing is shown', () async {
      final repository = _FakeRepository(
        locateError: const LocationException(LocationProblem.deniedForever),
      );
      final cubit = PrayerTimesCubit(repository);
      await cubit.start();

      await cubit.useMyLocation();
      expect(cubit.state.problem, LocationProblem.deniedForever);
      expect(cubit.state.status, PrayerTimesStatus.needsLocation);
      await cubit.close();
    });
  });

  test('settings and place survive a restart', () async {
    SharedPreferences.setMockInitialValues({});
    final local = PrayerTimesLocalDataSource(await SharedPreferences.getInstance());
    const settings = PrayerSettings(
      method: PrayerMethod.turkey,
      hanafiAsr: false,
      muted: {QadaPrayer.asr},
    );

    await local.saveSettings(settings);
    await local.saveLocation(_istanbul);
    expect(local.settings(), settings);
    expect(local.location(), _istanbul);
  });

  test('clock and time left read naturally', () {
    final time = DateTime(2026, 1, 1, 15, 4);
    expect(formatClock(time, h24: true), '15:04');
    expect(formatClock(time, h24: false), '3:04 PM');
    expect(formatClock(DateTime(2026, 1, 1, 0, 30), h24: false), '12:30 AM');
    expect(formatSpan(const Duration(hours: 2, minutes: 14)), '2 h 14 min');
    expect(formatSpan(const Duration(minutes: 45)), '45 min');
    expect(formatSpan(const Duration(seconds: 20)), '1 min');
    expect(formatSpan(const Duration(hours: 3)), '3 h');
  });
}
