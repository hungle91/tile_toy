/// One notification to show at [at], in device time.
typedef ReminderNotice = ({DateTime at, String title, String body});

/// The device's local notifications. Nothing here leaves the device.
abstract interface class ReminderService {
  /// Asks the system to allow notifications; true when it does. The system
  /// shows its own prompt at most once.
  Future<bool> requestPermission();

  /// Whether the system allows notifications now.
  Future<bool> allowed();

  /// Cancels everything scheduled, then schedules [notices]. [channel] is
  /// what Android's settings call these notifications.
  Future<void> replace(List<ReminderNotice> notices, {required String channel});
}
