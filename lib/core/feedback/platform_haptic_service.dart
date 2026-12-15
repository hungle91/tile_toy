import 'dart:async';

import 'package:flutter/services.dart';

import 'haptic_service.dart';

class PlatformHapticService implements HapticService {
  static const _winGap = Duration(milliseconds: 60);

  @override
  void light() => unawaited(HapticFeedback.selectionClick());

  @override
  void medium() => unawaited(HapticFeedback.mediumImpact());

  @override
  void winPattern() => unawaited(_winPattern());

  Future<void> _winPattern() async {
    await HapticFeedback.lightImpact();
    await Future<void>.delayed(_winGap);
    await HapticFeedback.mediumImpact();
    await Future<void>.delayed(_winGap);
    await HapticFeedback.heavyImpact();
  }
}
