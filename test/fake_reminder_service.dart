import 'package:tile_toy/core/reminders/reminder_service.dart';

/// A [ReminderService] that remembers what is scheduled. [grants] is the
/// system's answer to a permission request.
class FakeReminderService implements ReminderService {
  FakeReminderService({this.grants = true, this.isAllowed = false});

  bool grants;

  /// The next [replace] throws, as the plugin does when the system refuses.
  bool failsOnce = false;
  bool isAllowed;
  int requests = 0;
  List<ReminderNotice> scheduled = const [];
  String? channel;

  @override
  Future<bool> requestPermission() async {
    requests++;
    return isAllowed = grants;
  }

  @override
  Future<bool> allowed() async => isAllowed;

  @override
  Future<void> replace(
    List<ReminderNotice> notices, {
    required String channel,
  }) async {
    if (failsOnce) {
      failsOnce = false;
      throw Exception('no alarms');
    }
    scheduled = notices;
    this.channel = channel;
  }
}
