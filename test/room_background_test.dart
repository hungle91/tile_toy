import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:tile_toy/app/theme/tokens.dart';
import 'package:tile_toy/core/widgets/room_background.dart';

void main() {
  String file(int n) => 'assets/images/backgrounds/background_0$n.webp';

  test('the room background turns once a week from the epoch', () {
    expect(roomBackgroundAsset(DateTime(1970)), file(1));
    expect(roomBackgroundAsset(DateTime(1970, 1, 7)), file(7));
    expect(roomBackgroundAsset(DateTime(1970, 1, 8)), file(1));
    expect(roomBackgroundAsset(DateTime(2026, 12, 18)), file(2));
  });

  test('only the calendar date counts, not the time of day', () {
    expect(roomBackgroundAsset(DateTime(2026, 3, 29, 0, 1)), file(4));
    expect(roomBackgroundAsset(DateTime(2026, 3, 29, 23, 59)), file(4));
    expect(roomBackgroundAsset(DateTime(2026, 3, 30)), file(5));
  });

  testWidgets('the room of the day is held until the app comes back', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 18, 23, 50);
    final room = RoomOfTheDay(now: () => now);
    addTearDown(room.dispose);
    expect(room.value, file(2));

    now = DateTime(2026, 12, 19, 0, 10);
    expect(room.value, file(2));

    // A system sheet over the app, such as the notification shade.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(room.value, file(2));

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    expect(room.value, file(3));
  });

  testWidgets('a page shows the room of the day under the veil', (
    tester,
  ) async {
    final room = ValueNotifier(file(5));
    addTearDown(room.dispose);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RoomBackground(room: room, child: const Text('content')),
      ),
    );

    BoxDecoration decoration() =>
        tester.widget<DecoratedBox>(find.byType(DecoratedBox)).decoration
            as BoxDecoration;
    expect(find.text('content'), findsOneWidget);
    expect(decoration().color, AppColors.page);
    expect(decoration().image!.fit, BoxFit.cover);
    expect(
      decoration().image!.colorFilter,
      const ColorFilter.mode(AppColors.pageVeil, BlendMode.srcOver),
    );
    expect((decoration().image!.image as AssetImage).assetName, file(5));

    room.value = file(6);
    await tester.pump();
    expect((decoration().image!.image as AssetImage).assetName, file(6));
  });

  test('text reaches 4.5:1 on every room background under the veil', () {
    final assets = {
      for (var day = 1; day <= 7; day++)
        roomBackgroundAsset(DateTime(1970, 1, day)),
    };
    expect(assets, hasLength(7));
    final text = AppColors.text.computeLuminance();
    for (final asset in assets) {
      final picture = img.decodeWebP(File(asset).readAsBytesSync())!;
      final seen = <int>{};
      var darkest = 1.0;
      for (final pixel in picture) {
        final rgb =
            pixel.r.toInt() << 16 | pixel.g.toInt() << 8 | pixel.b.toInt();
        if (!seen.add(rgb)) continue;
        final veiled = Color.alphaBlend(
          AppColors.pageVeil,
          Color(0xFF000000 | rgb),
        ).computeLuminance();
        if (veiled < darkest) darkest = veiled;
      }
      expect(
        (darkest + 0.05) / (text + 0.05),
        greaterThanOrEqualTo(4.5),
        reason: asset,
      );
    }
  });
}
