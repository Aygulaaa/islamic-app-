import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_settings.dart';
import 'package:islamic_app/features/prayer_times/domain/entities/prayer_window.dart';
import 'package:islamic_app/features/prayer_times/domain/repositories/prayer_times_repository.dart';
import 'package:islamic_app/features/qada/domain/entities/qada_ledger.dart';

enum PrayerTimesStatus { loading, needsLocation, ready }

class PrayerTimesState extends Equatable {
  final PrayerTimesStatus status;
  final PrayerSettings settings;

  /// Where the times are worked out for; also points the Qibla compass.
  final PrayerLocation? location;

  /// Today's five prayers.
  final PrayerDay? today;

  /// Yesterday's Isha, today's prayers and tomorrow's Fajr: enough to tell
  /// which prayer is due, or comes next, at any moment of today.
  final List<PrayerWindow> timeline;

  /// The time the screen shows, moved on every half minute.
  final DateTime now;

  /// Waiting for the phone's location.
  final bool locating;

  /// Why the location could not be read the last time it was asked for.
  final LocationProblem? problem;

  /// Notifications were refused, so reminders can't be sent.
  final bool remindersBlocked;

  const PrayerTimesState({
    this.status = PrayerTimesStatus.loading,
    required this.settings,
    this.location,
    this.today,
    this.timeline = const [],
    required this.now,
    this.locating = false,
    this.problem,
    this.remindersBlocked = false,
  });

  /// The prayer whose time it is now; null between sunrise and Dhuhr.
  PrayerWindow? get current => timeline.where((w) => w.contains(now)).firstOrNull;

  /// The next prayer to begin.
  PrayerWindow? get next => timeline.where((w) => w.start.isAfter(now)).firstOrNull;

  PrayerTimesState copyWith({
    PrayerTimesStatus? status,
    PrayerSettings? settings,
    PrayerLocation? location,
    PrayerDay? today,
    List<PrayerWindow>? timeline,
    DateTime? now,
    bool? locating,
    LocationProblem? Function()? problem,
    bool? remindersBlocked,
  }) => PrayerTimesState(
    status: status ?? this.status,
    settings: settings ?? this.settings,
    location: location ?? this.location,
    today: today ?? this.today,
    timeline: timeline ?? this.timeline,
    now: now ?? this.now,
    locating: locating ?? this.locating,
    problem: problem != null ? problem() : this.problem,
    remindersBlocked: remindersBlocked ?? this.remindersBlocked,
  );

  @override
  List<Object?> get props => [status, settings, location, today, timeline, now, locating, problem, remindersBlocked];
}

/// Today's prayer times, which one is due now and until when, and the
/// notifications sent as each begins.
@lazySingleton
class PrayerTimesCubit extends Cubit<PrayerTimesState> {
  final PrayerTimesRepository _repository;
  PrayerLocation? _location;
  Timer? _ticker;
  Future<void> _scheduling = Future.value();

  PrayerTimesCubit(this._repository)
    : super(PrayerTimesState(settings: _repository.settings(), now: DateTime.now()));

  /// Shows times for the last known place at once, then checks quietly
  /// (without asking for anything) whether the phone has moved, and tops up
  /// the notifications.
  Future<void> start() async {
    _ticker ??= Timer.periodic(const Duration(seconds: 30), (_) => _tick());
    _location = _repository.savedLocation();
    if (_location == null) {
      emit(state.copyWith(status: PrayerTimesStatus.needsLocation));
      return;
    }
    _show();

    try {
      final here = await _repository.locate(ask: false);
      if (here != _location) {
        _location = here;
        _show();
      }
    } catch (e) {
      debugPrint('Location not refreshed, using the last one: $e');
    }
    await _reschedule();
  }

  /// Reads where the phone is, asking for permission when needed; then,
  /// with reminders on, asks to send notifications.
  Future<void> useMyLocation() async {
    if (state.locating) return;
    emit(state.copyWith(locating: true, problem: () => null));
    try {
      _location = await _repository.locate(ask: true);
    } catch (e) {
      final problem = e is LocationException ? e.problem : LocationProblem.unavailable;
      emit(state.copyWith(locating: false, problem: () => problem));
      return;
    }
    emit(state.copyWith(locating: false));
    _show();

    if (state.settings.reminders && !await _allowReminders()) {
      await _update(state.settings.copyWith(reminders: false));
    } else {
      await _reschedule();
    }
  }

  /// Asks for the location again or, when the phone won't ask, opens the
  /// settings page where it can be allowed.
  Future<void> askForLocation() async {
    final problem = state.problem;
    if (problem == LocationProblem.deniedForever || problem == LocationProblem.serviceOff) {
      // The next tap, after coming back from settings, tries again.
      emit(state.copyWith(problem: () => null));
      await _repository.openLocationSettings(forApp: problem == LocationProblem.deniedForever);
    } else {
      await useMyLocation();
    }
  }

  Future<void> setReminders(bool on) async {
    if (on && !await _allowReminders()) return;
    await _update(state.settings.copyWith(reminders: on));
  }

  /// Turns the reminder for one prayer off, or back on.
  Future<void> toggleReminder(QadaPrayer prayer) {
    final muted = {...state.settings.muted};
    if (!muted.remove(prayer)) muted.add(prayer);
    return _update(state.settings.copyWith(muted: muted));
  }

  Future<void> setMethod(PrayerMethod method) => _update(state.settings.copyWith(method: method));

  Future<void> setHanafiAsr(bool hanafi) => _update(state.settings.copyWith(hanafiAsr: hanafi));

  Future<void> openReminderSettings() => _repository.openReminderSettings();

  Future<bool> _allowReminders() async {
    var allowed = false;
    try {
      allowed = await _repository.allowReminders();
    } catch (e) {
      debugPrint('Could not ask for notifications: $e');
    }
    emit(state.copyWith(remindersBlocked: !allowed));
    return allowed;
  }

  Future<void> _update(PrayerSettings settings) async {
    emit(state.copyWith(settings: settings));
    _show();
    await _repository.saveSettings(settings);
    await _reschedule();
  }

  void _show() {
    final location = _location;
    if (location == null) return;
    final now = DateTime.now();
    final settings = state.settings;
    PrayerDay dayAt(int offset) =>
        _repository.day(location, DateTime(now.year, now.month, now.day + offset), settings);
    final today = dayAt(0);

    emit(state.copyWith(
      status: PrayerTimesStatus.ready,
      location: location,
      today: today,
      timeline: [dayAt(-1).windows.last, ...today.windows, dayAt(1).windows.first],
      now: now,
    ));
  }

  void _tick() {
    if (state.status != PrayerTimesStatus.ready) return;
    final now = DateTime.now();
    final shown = state.today?.date;
    if (shown == null || now.year != shown.year || now.month != shown.month || now.day != shown.day) {
      _show(); // Past midnight: a new day's times.
    } else {
      emit(state.copyWith(now: now));
    }
  }

  /// One rescheduling at a time, so two quick changes can't interleave.
  Future<void> _reschedule() {
    final location = _location;
    if (location == null) return _scheduling;
    final settings = state.settings;
    return _scheduling = _scheduling.then((_) async {
      try {
        await _repository.scheduleReminders(location, settings);
      } catch (e) {
        debugPrint('Prayer reminders not scheduled: $e');
      }
    });
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
