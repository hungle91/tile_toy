// Store images: run with `flutter test tool/store_graphics`.
// See docs/store/graphics/README.md.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/app.dart';
import 'package:tile_toy/app/router.dart';
import 'package:tile_toy/core/images/puzzle_images.dart';
import 'package:tile_toy/core/progress/save_service.dart';
import 'package:tile_toy/core/widgets/room_background.dart';
import 'package:tile_toy/features/journey/level.dart';

import '../../test/fake_ad_platform.dart';
import '../../test/fake_feedback.dart';
import '../../test/fake_file_store.dart';
import '../../test/fake_legal_loader.dart';
import '../../test/fake_photo_store.dart';
import '../../test/fake_store.dart';
import 'scenes.dart';
import 'store_slide.dart';

const _strings = 'docs/store/graphics/strings';
const _out = 'docs/store/graphics/out';

/// A device the stores take screenshots for. The app is laid out at
/// [screen] / [pixelRatio]; [canvas] is the store image.
typedef Device = ({String name, Size screen, double pixelRatio, Size canvas});

const devices = <Device>[
  (
    name: 'phone',
    screen: Size(1440, 2560),
    pixelRatio: 3.5,
    canvas: Size(1080, 1920),
  ),
  (
    name: 'iphone-6.9',
    screen: Size(1320, 2868),
    pixelRatio: 3,
    canvas: Size(1320, 2868),
  ),
  (
    name: 'ipad-13',
    screen: Size(2064, 2752),
    pixelRatio: 2,
    canvas: Size(2064, 2752),
  ),
  (
    name: 'tablet',
    screen: Size(1800, 3200),
    pixelRatio: 2,
    canvas: Size(1800, 3200),
  ),
];

/// The raw screenshot, also used by the website.
String rawPath(String locale, Device device, String scene) => device.name ==
        'phone'
    ? 'docs/store/screens/$locale/$scene.png'
    : 'docs/store/screens/$locale/${device.name}/$scene.png';

Locale _locale(String tag) {
  final [language, ...country] = tag.split('-');
  return Locale(language, country.firstOrNull);
}

List<String> _locales() {
  const only = String.fromEnvironment('locales');
  if (only.isNotEmpty) return only.split(',');
  return [
    for (final file in Directory(_strings).listSync().whereType<File>())
      file.uri.pathSegments.last.replaceAll('.json', ''),
  ]..sort();
}

Future<ui.Image> _decode(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  return (await codec.getNextFrame()).image;
}

/// Writes [image] as a PNG without alpha, which App Store Connect requires.
Future<void> _writeRgb(ui.Image image, String path) async {
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  final rgba = img.Image.fromBytes(
    width: image.width,
    height: image.height,
    bytes: data!.buffer,
    numChannels: 4,
  );
  final png = img.encodePng(rgba.convert(numChannels: 3));
  File(path)
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(png);
  // PNG IHDR: colour type 2 is RGB.
  expect(png[25], 2, reason: '$path has alpha');
}

Future<ui.Image> _capture(WidgetTester tester, GlobalKey key, double ratio) =>
    tester.runAsync(() {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      return boundary.toImage(pixelRatio: ratio);
    }).then((image) => image!);

/// Lets pictures decode and animations finish. The Game clock keeps running,
/// so this cannot wait for the app to settle.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 250)),
    );
    await tester.pump(const Duration(milliseconds: 400));
  }
}

void main() {
  late final List<Stage> stages;
  late final Map<String, ui.Image> props;
  late final ui.Image logo;

  setUpAll(() async {
    final baloo = FontLoader('Baloo 2');
    for (final weight in ['Medium', 'SemiBold', 'Bold']) {
      baloo.addFont(rootBundle.load('assets/fonts/Baloo2-$weight.ttf'));
    }
    await baloo.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    stages = await loadStages((asset) async => File(asset).readAsStringSync());
    props = await loadProps();
    logo = await _decode(
      File('assets/images/logo_tile_toy.png').readAsBytesSync(),
    );
  });

  /// Opens the app at [scene] as a seasoned player and returns the screen.
  Future<ui.Image> shoot(
    WidgetTester tester,
    String locale,
    Device device,
    Scene scene,
  ) async {
    tester.view.physicalSize = device.screen;
    tester.view.devicePixelRatio = device.pixelRatio;
    tester.platformDispatcher.localesTestValue = [_locale(locale)];
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);

    final save = await FileSaveService.load(
      FakeFileStore(),
      now: () => storeNow,
    );
    await seedProgress(save, stages);
    await save.grantFullVersion();
    final images = PuzzleImages(rootBundle.load);
    final router = buildRouter(
      picture: images.full(scene.picture),
      images: images,
      feedback: fakeFeedback(save),
      save: save,
      fullVersion: fakeFullVersion(save),
      ads: fakeAds(save),
      photoStore: FakePhotoStore(),
      legal: offlineLegalLoader(),
      stages: stages,
      now: () => storeNow,
      room: ValueNotifier(roomBackgroundAsset(storeNow)),
    );
    Future<ui.Image> picture(String id) =>
        tester.runAsync(() => images.full(id)).then((image) => image!);
    final (location, extra) = switch (scene.name) {
      '01-game-4x4' => ('/game/4', gameInProgress()),
      '02-home' => ('/', null),
      '03-journey' => ('/journey', null),
      '04-daily' => ('/daily', null),
      '05-results' => (
        '/results',
        resultOf(
          stages.first.levels.firstWhere((l) => l.imageId == 'journey_17'),
          await picture('journey_17'),
        ),
      ),
      '06-toy-box' => ('/toy-box', null),
      '07-album' => ('/toy-box/daily', null),
      '08-crop' => (
        '/photos/crop',
        (photo: await picture('journey_12'), source: 'gallery'),
      ),
      _ => throw ArgumentError(scene.name),
    };
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: TileToyApp(save: save, router: router),
      ),
    );
    router.go(location, extra: extra);
    await _settle(tester);
    return _capture(tester, key, device.pixelRatio);
  }

  Future<ui.Image> paint(
    WidgetTester tester,
    Size canvas,
    Widget child,
  ) async {
    tester.view.physicalSize = canvas;
    tester.view.devicePixelRatio = 1;
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: child));
    await tester.pump();
    final image = await _capture(tester, key, 1);
    expect(image.width, canvas.width);
    expect(image.height, canvas.height);
    return image;
  }

  for (final locale in _locales()) {
    final text = (jsonDecode(
      File('$_strings/$locale.json').readAsStringSync(),
    ) as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, (value as List).cast<String>()),
    );
    final rtl = Bidi.isRtlLanguage(locale);

    for (final device in devices) {
      for (final (i, scene) in scenes.indexed) {
        testWidgets('$locale ${device.name} ${scene.name}', (tester) async {
          final [headline, subhead] = text[scene.name]!;
          expect(
            headline.split('*').length.isOdd,
            isTrue,
            reason: 'unpaired * in $locale ${scene.name}',
          );
          final screen = await shoot(tester, locale, device, scene);
          await tester.runAsync(
            () => _writeRgb(screen, rawPath(locale, device, scene.name)),
          );
          final slide = await paint(
            tester,
            device.canvas,
            StoreSlide(
              size: device.canvas,
              screen: screen,
              headline: headline,
              subhead: subhead,
              props: slideProps[i],
              images: props,
              rtl: rtl,
            ),
          );
          final number = '${i + 1}'.padLeft(2, '0');
          await tester.runAsync(
            () => _writeRgb(
              slide,
              '$_out/$locale/${device.name}/$number-${scene.name}.png',
            ),
          );
        });
      }
    }

    testWidgets('$locale feature-graphic', (tester) async {
      final raw = rawPath(locale, devices.first, scenes.first.name);
      final screen = (await tester.runAsync(
        () => _decode(File(raw).readAsBytesSync()),
      ))!;
      final image = await paint(
        tester,
        FeatureGraphic.size,
        FeatureGraphic(
          screen: screen,
          logo: logo,
          tagline: text['feature-graphic']![1],
          images: props,
          rtl: rtl,
        ),
      );
      await tester.runAsync(
        () => _writeRgb(image, '$_out/$locale/feature-graphic.png'),
      );
    });
  }
}
