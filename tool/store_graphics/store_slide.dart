import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:tile_toy/app/theme/tokens.dart';

const propsDir = 'docs/store/graphics/props';

/// A decoration beside the phone. [at] is a point of the phone's frame, from
/// (0, 0) top-left to (1, 1) bottom-right, mirrored in right-to-left
/// languages; [size] is in units of a 1080 x 1920 canvas.
typedef Prop = ({String name, Offset at, double size, double turn});

/// The decorations of each store image, in the order of `scenes`.
const slideProps = <List<Prop>>[
  [
    (name: 'tiles', at: Offset(1.08, 0.0), size: 290, turn: 8),
    (name: 'star', at: Offset(-0.07, 0.9), size: 210, turn: -12),
  ],
  [
    (name: 'map', at: Offset(-0.08, 0.0), size: 290, turn: -10),
    (name: 'star', at: Offset(1.07, 0.9), size: 200, turn: 12),
  ],
  [
    (name: 'daily', at: Offset(1.08, 0.0), size: 260, turn: 8),
    (name: 'streak', at: Offset(-0.07, 0.9), size: 230, turn: -8),
  ],
  [
    (name: 'photo', at: Offset(1.08, 0.0), size: 280, turn: 10),
    (name: 'photos', at: Offset(-0.07, 0.9), size: 220, turn: -10),
  ],
  [
    (name: 'scissors', at: Offset(-0.08, 0.0), size: 290, turn: -14),
    (name: 'photo', at: Offset(1.07, 0.9), size: 230, turn: 10),
  ],
  [
    (name: 'trophy', at: Offset(1.08, 0.0), size: 290, turn: 8),
    (name: 'star', at: Offset(-0.07, 0.9), size: 210, turn: -12),
  ],
  [
    (name: 'chest', at: Offset(-0.08, 0.0), size: 290, turn: -8),
    (name: 'star', at: Offset(1.07, 0.9), size: 200, turn: 12),
  ],
  [
    (name: 'hint', at: Offset(1.08, 0.0), size: 260, turn: 10),
    (name: 'road', at: Offset(-0.07, 0.9), size: 250, turn: -8),
  ],
];

/// Reads the decorations once, as images.
Future<Map<String, ui.Image>> loadProps() async {
  final props = <String, ui.Image>{};
  for (final file in Directory(propsDir).listSync().whereType<File>()) {
    if (!file.path.endsWith('.png')) continue;
    final codec = await ui.instantiateImageCodec(file.readAsBytesSync());
    final name = file.uri.pathSegments.last.replaceAll('.png', '');
    props[name] = (await codec.getNextFrame()).image;
  }
  return props;
}

/// The page every store image sits on: cream paper with a few large, faint
/// tiles in the corners.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    Widget tile(double left, double top, double side, double turn) =>
        Positioned(
          left: left,
          top: top,
          child: Transform.rotate(
            angle: turn * math.pi / 180,
            child: Container(
              width: side * scale,
              height: side * scale,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(side * scale * 0.18),
              ),
            ),
          ),
        );
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.card, AppColors.page],
                ),
              ),
            ),
          ),
          tile(-160 * scale, -120 * scale, 420, 18),
          tile(box.maxWidth - 220 * scale, 260 * scale, 300, -14),
          tile(-120 * scale, box.maxHeight - 520 * scale, 360, -22),
          tile(box.maxWidth - 300 * scale, box.maxHeight - 260 * scale, 440, 12),
        ],
      ),
    );
  }
}

/// A plain phone or tablet around a screenshot: no brand, no buttons.
class DeviceFrame extends StatelessWidget {
  const DeviceFrame({super.key, required this.screen, required this.scale});

  final ui.Image screen;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final bezel = 16 * scale;
    final radius = 72 * scale;
    return Container(
      padding: EdgeInsets.all(bezel),
      decoration: BoxDecoration(
        color: AppColors.text,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.textMuted, width: 3 * scale),
        boxShadow: [
          BoxShadow(
            color: AppColors.text.withValues(alpha: 0.28),
            blurRadius: 60 * scale,
            offset: Offset(0, 30 * scale),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - bezel),
        child: AspectRatio(
          aspectRatio: screen.width / screen.height,
          child: RawImage(image: screen, fit: BoxFit.fill),
        ),
      ),
    );
  }
}

/// The headline with its `*emphasis*` in the accent color.
TextSpan headlineSpans(String text, TextStyle style) {
  final parts = text.split('*');
  return TextSpan(
    style: style,
    children: [
      for (final (i, part) in parts.indexed)
        TextSpan(
          text: part,
          style: i.isOdd
              ? const TextStyle(color: ToyTokens.previewFrame)
              : null,
        ),
    ],
  );
}

/// [text] centered in the narrowest width that keeps its number of lines, so
/// no line is left with a single word, as CSS `text-wrap: balance` does.
class BalancedText extends StatelessWidget {
  const BalancedText(this.text, {super.key});

  final TextSpan text;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final painter = TextPainter(
        text: text,
        textAlign: TextAlign.center,
        textDirection: Directionality.of(context),
      );
      int lines(double width) {
        painter.layout(maxWidth: width);
        return painter.computeLineMetrics().length;
      }

      final target = lines(box.maxWidth);
      var (low, high) = (box.maxWidth / 3, box.maxWidth);
      for (var i = 0; i < 14; i++) {
        final mid = (low + high) / 2;
        lines(mid) > target ? low = mid : high = mid;
      }
      painter.dispose();
      return SizedBox(
        width: high + 1,
        child: Text.rich(text, textAlign: TextAlign.center),
      );
    },
  );
}

/// One store image: headline and subhead over a framed screenshot, with
/// decorations around the frame.
class StoreSlide extends StatelessWidget {
  const StoreSlide({
    super.key,
    required this.size,
    required this.screen,
    required this.headline,
    required this.subhead,
    required this.props,
    required this.images,
    required this.rtl,
  });

  final Size size;
  final ui.Image screen;
  final String headline;
  final String subhead;
  final List<Prop> props;
  final Map<String, ui.Image> images;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    final scale = math.min(size.width / 1080, size.height / 1920);
    final textTop = 90 * scale;
    final textHeight = 420 * scale;
    final phoneTop = textTop + textHeight + 30 * scale;
    final phoneHeight = size.height - phoneTop - 90 * scale;
    final bezel = 16 * scale;
    final phoneWidth =
        (phoneHeight - 2 * bezel) * screen.width / screen.height + 2 * bezel;
    final phone = Rect.fromLTWH(
      (size.width - phoneWidth) / 2,
      phoneTop,
      phoneWidth,
      phoneHeight,
    );
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Stack(
        children: [
          Positioned.fill(child: _Backdrop(scale: scale)),
          Positioned(
            left: 72 * scale,
            right: 72 * scale,
            top: textTop,
            height: textHeight,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                BalancedText(
                  headlineSpans(
                    headline,
                    TextStyle(
                      fontFamily: AppFont.family,
                      fontWeight: FontWeight.w700,
                      fontSize: 92 * scale,
                      height: 1.12,
                      color: AppColors.text,
                    ),
                  ),
                ),
                SizedBox(height: 24 * scale),
                BalancedText(
                  TextSpan(
                    text: subhead,
                    style: TextStyle(
                      fontFamily: AppFont.family,
                      fontWeight: FontWeight.w500,
                      fontSize: 46 * scale,
                      height: 1.25,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned.fromRect(
            rect: phone,
            child: DeviceFrame(screen: screen, scale: scale),
          ),
          for (final prop in props)
            _placed(prop, phone, scale),
        ],
      ),
    );
  }

  Widget _placed(Prop prop, Rect phone, double scale) {
    final side = prop.size * scale;
    final x = rtl ? 1 - prop.at.dx : prop.at.dx;
    final turn = rtl ? -prop.turn : prop.turn;
    return Positioned(
      left: phone.left + phone.width * x - side / 2,
      top: phone.top + phone.height * prop.at.dy - side / 2,
      width: side,
      height: side,
      child: Transform.rotate(
        angle: turn * math.pi / 180,
        child: RawImage(image: images[prop.name]!, fit: BoxFit.contain),
      ),
    );
  }
}

/// The Play feature graphic: logo and tagline beside a tilted phone.
class FeatureGraphic extends StatelessWidget {
  const FeatureGraphic({
    super.key,
    required this.screen,
    required this.logo,
    required this.tagline,
    required this.images,
    required this.rtl,
  });

  static const size = Size(1024, 500);

  final ui.Image screen;
  final ui.Image logo;
  final String tagline;
  final Map<String, ui.Image> images;
  final bool rtl;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Stack(
        children: [
          const Positioned.fill(child: _Backdrop(scale: 0.45)),
          PositionedDirectional(
            start: 70,
            top: 40,
            width: 430,
            height: 420,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 270,
                  height: 270,
                  child: RawImage(image: logo, fit: BoxFit.contain),
                ),
                const SizedBox(height: 8),
                BalancedText(
                  TextSpan(
                    text: tagline,
                    style: const TextStyle(
                      fontFamily: AppFont.family,
                      fontWeight: FontWeight.w700,
                      fontSize: 38,
                      height: 1.15,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          PositionedDirectional(
            end: 150,
            top: 46,
            width: 250,
            child: Transform.rotate(
              angle: (rtl ? -7 : 7) * math.pi / 180,
              child: DeviceFrame(screen: screen, scale: 0.28),
            ),
          ),
          PositionedDirectional(
            end: 50,
            top: 26,
            width: 150,
            height: 150,
            child: RawImage(image: images['tiles']!, fit: BoxFit.contain),
          ),
          PositionedDirectional(
            end: 360,
            top: 340,
            width: 110,
            height: 110,
            child: RawImage(image: images['star']!, fit: BoxFit.contain),
          ),
        ],
      ),
    );
  }
}
