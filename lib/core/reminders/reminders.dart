import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:puzzle_core/puzzle_core.dart';

import '../../features/settings/language.dart';
import '../../l10n/app_localizations.dart';
import '../progress/save_service.dart';
import 'reminder_schedule.dart';
import 'reminder_service.dart';

/// Keeps the scheduled Reminders in step with the player's last visit, their
/// Streak and the Reminders setting.
class Reminders {
  Reminders({
    required this.save,
    required this.service,
    this.now = DateTime.now,
  });

  final SaveService save;
  final ReminderService service;
  final DateTime Function() now;

  AppLifecycleListener? _lifecycle;
  Object? _scheduledFor;
  Future<void> _last = Future.value();

  /// Schedules from today, then again on every return to the app and when
  /// the setting, the language or the solved Daily Puzzles change.
  void start() {
    _scheduledFor = _inputs;
    save.addListener(_onSave);
    _lifecycle ??= AppLifecycleListener(onResume: sync);
    sync();
  }

  void dispose() {
    save.removeListener(_onSave);
    _lifecycle?.dispose();
  }

  /// Whether to offer Reminders after a solved Daily Puzzle. The app offers
  /// them once.
  bool get shouldOffer => !save.reminderAsked && !save.settings.reminders;

  Future<void> decline() => save.markReminderAsked();

  /// Turns Reminders on when the system allows notifications. False when it
  /// does not, and the setting stays off.
  Future<bool> turnOn() async {
    await save.markReminderAsked();
    if (!await service.requestPermission()) return false;
    await save.saveSettings(save.settings.copyWith(reminders: true));
    return true;
  }

  Future<void> turnOff() =>
      save.saveSettings(save.settings.copyWith(reminders: false));

  // The save changes on every Move; only these matter here.
  Object get _inputs => (
    save.settings.reminders,
    save.settings.language,
    save.solvedDates.length,
    save.streakFreezes,
  );

  void _onSave() {
    final inputs = _inputs;
    if (inputs == _scheduledFor) return;
    _scheduledFor = inputs;
    sync();
  }

  /// Cancels what is scheduled and schedules again from today. One run at a
  /// time, in order.
  Future<void> sync() => _last = _last.then((_) async {
    try {
      await _sync();
    } on Exception catch (error, stack) {
      // A failed run must not stop the app, or the runs after it.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'reminders',
        ),
      );
    }
  });

  Future<void> _sync() async {
    final l10n = lookupAppLocalizations(
      localeOfLanguage(save.settings.language) ??
          basicLocaleListResolution(
            PlatformDispatcher.instance.locales,
            AppLocalizations.supportedLocales,
          ),
    );
    if (save.settings.reminders && !await service.allowed()) {
      // Allowed no more in the system's settings; the switch says so.
      await turnOff();
    }
    final today = now();
    await service.replace([
      if (save.settings.reminders)
        for (final reminder in reminderSchedule(
          today: today,
          solved: save.solvedDates,
          streak: (
            freezes: save.streakFreezes,
            frozen: save.frozenDates,
            checked: dateKey(today),
          ),
        ))
          (
            at: reminder.at,
            title: l10n.appTitle,
            body: switch (reminder.kind) {
              ReminderKind.dailyPuzzle => l10n.reminderDailyPuzzle,
              ReminderKind.streakAtRisk => l10n.reminderStreakAtRisk(
                reminder.streak,
              ),
            },
          ),
    ], channel: l10n.reminders);
  }
}
