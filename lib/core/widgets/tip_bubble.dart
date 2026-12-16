import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// A small card pill with a tail, for a tip. It pops in, or fades in when the
/// device asks for reduced motion.
class TipBubble extends StatelessWidget {
  const TipBubble({super.key, required this.text, this.pointsUp = false});

  final String text;

  /// The tail points up from near the left end, for a tip under a small
  /// target. Otherwise it points down from the middle.
  final bool pointsUp;

  static const _tail = Size(16, 8);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final pill = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpace.s4,
        vertical: AppSpace.s2,
      ),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.outline, width: AppBorder.hairline),
        boxShadow: AppShadow.card,
      ),
      child: Text(text, style: AppText.body, textAlign: TextAlign.center),
    );
    final tail = CustomPaint(size: _tail, painter: _TailPainter());
    final bubble = pointsUp
        ? Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: AppSpace.s4),
                child: Transform.flip(flipY: true, child: tail),
              ),
              pill,
            ],
          )
        : Column(mainAxisSize: MainAxisSize.min, children: [pill, tail]);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: still ? AppMotion.fade : AppMotion.pop,
      curve: still ? AppMotion.fadeCurve : AppMotion.popCurve,
      builder: (context, t, child) => still
          ? Opacity(opacity: t, child: child)
          : Transform.scale(
              scale: t,
              alignment: pointsUp ? Alignment.topLeft : Alignment.bottomCenter,
              child: child,
            ),
      child: bubble,
    );
  }
}

class _TailPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final tail = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas
      ..drawPath(tail, Paint()..color = AppColors.card)
      // The two slanted sides only; the top joins the pill.
      ..drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(size.width / 2, size.height)
          ..lineTo(size.width, 0),
        Paint()
          ..color = AppColors.outline
          ..style = PaintingStyle.stroke
          ..strokeWidth = AppBorder.hairline,
      );
  }

  @override
  bool shouldRepaint(_TailPainter oldDelegate) => false;
}
