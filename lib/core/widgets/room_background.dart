import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

const _roomBackgroundCount = 7;

/// The room background of the day of [date], counted on the calendar date
/// alone from 1970-01-01, like the Daily picture.
String roomBackgroundAsset(DateTime date) {
  final days = DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(1970)).inDays;
  return 'assets/images/backgrounds/background_0${days % _roomBackgroundCount + 1}.webp';
}

/// The room background every page shows, picked at launch and again each
/// time the app is shown after being hidden, so it never changes under an
/// open page.
class RoomOfTheDay extends ValueNotifier<String> {
  RoomOfTheDay({DateTime Function() now = DateTime.now})
    : super(roomBackgroundAsset(now())) {
    _lifecycle = AppLifecycleListener(
      onShow: () => value = roomBackgroundAsset(now()),
    );
  }

  late final AppLifecycleListener _lifecycle;

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }
}

/// Paints [room] behind [child]: the picture fills the page and stays still
/// while the content scrolls, under the cream veil. Each page paints its own,
/// so a page that slides in brings its room background with it.
class RoomBackground extends StatelessWidget {
  const RoomBackground({super.key, required this.room, required this.child});

  final ValueListenable<String> room;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String>(
    valueListenable: room,
    builder: (context, asset, child) => DecoratedBox(
      // The page color shows until the picture is decoded.
      decoration: BoxDecoration(
        color: AppColors.page,
        image: DecorationImage(
          image: AssetImage(asset),
          fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(
            AppColors.pageVeil,
            BlendMode.srcOver,
          ),
        ),
      ),
      child: child,
    ),
    child: child,
  );
}
