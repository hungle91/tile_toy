import 'package:flutter/widgets.dart';

import '../../app/theme/tokens.dart';
import 'shell_color.dart';

/// Where each part of the toy sits, as fractions of the shell width.
class _ShellGeometry {
  _ShellGeometry(this.width);

  /// Height of the whole toy, key-ring loop included, per unit of width.
  static const heightRatio = 1.34;

  final double width;

  double get _loopRise => width * 0.06;
  double get _padding => width * 0.06;

  Rect get body => Rect.fromLTWH(0, _loopRise, width, width * 1.28);
  double get cornerRadius => width * ToyTokens.shellCornerRadiusRatio;

  Rect get preview =>
      Rect.fromLTWH(_padding, body.top + _padding, width * 0.2, width * 0.2);

  /// The square floor under the tiles.
  Rect get well {
    final side = width - 2 * _padding;
    return Rect.fromLTWH(_padding, body.bottom - _padding - side, side, side);
  }

  /// Space between the well's edge and the outer tiles.
  double get wellInset => width * 0.012;

  Offset get loopCenter => Offset(width * 0.84, body.top);
  double get loopRadius => width * 0.05;
  Offset get labelCenter => Offset(width * 0.6, body.top + width * 0.16);
}

/// The plastic toy: body, key-ring loop, embossed label, the preview picture
/// in the top-left corner and the [board] in the well.
class ToyShell extends StatelessWidget {
  const ToyShell({
    super.key,
    required this.color,
    required this.board,
    this.preview,
    this.scratches = true,
  });

  final ShellColor color;

  /// Fills the well. Normally a BoardView.
  final Widget board;

  /// Fills the red-framed preview square.
  final Widget? preview;

  /// Light scratches on the plastic.
  final bool scratches;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / _ShellGeometry.heightRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = _ShellGeometry(constraints.maxWidth);
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _ShellPainter(color, scratches)),
              ),
              Positioned.fromRect(
                rect: geometry.preview,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: ToyTokens.tileFace,
                    borderRadius: BorderRadius.circular(
                      ToyTokens.previewCornerRadius,
                    ),
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      ToyTokens.previewCornerRadius,
                    ),
                    border: Border.all(
                      color: ToyTokens.previewFrame,
                      width: ToyTokens.previewFrameWidth,
                    ),
                  ),
                  child: preview,
                ),
              ),
              Positioned.fromRect(
                rect: geometry.well.deflate(geometry.wellInset),
                child: board,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShellPainter extends CustomPainter {
  _ShellPainter(this.color, this.scratches);

  final ShellColor color;
  final bool scratches;

  /// Scratch lines as (x1, y1, x2, y2), fractions of the shell width from
  /// the body's top-left. Fixed, so every toy wears the same way.
  static const _scratches = [
    (0.30, 0.10, 0.42, 0.13),
    (0.70, 0.27, 0.86, 0.23),
    (0.04, 0.55, 0.05, 0.70),
    (0.95, 0.80, 0.96, 0.92),
    (0.22, 1.24, 0.38, 1.25),
    (0.74, 1.23, 0.80, 1.255),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final g = _ShellGeometry(size.width);
    final w = size.width;
    final rimWidth = w * 0.012;

    // Key-ring loop, drawn first so the body covers its lower half.
    canvas.drawCircle(
      g.loopCenter,
      g.loopRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.024
        ..color = color.rim,
    );
    canvas.drawArc(
      Rect.fromCircle(center: g.loopCenter, radius: g.loopRadius),
      3.6,
      1.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.008
        ..color = color.highlight,
    );

    final body = RRect.fromRectAndRadius(
      g.body,
      Radius.circular(g.cornerRadius),
    );
    canvas.drawRRect(
      body,
      Paint()..color = color.base.withValues(alpha: color.opacity),
    );
    canvas.drawRRect(
      body.deflate(rimWidth / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth
        ..color = color.rim,
    );

    // One soft highlight band near the top-left corner.
    canvas.drawLine(
      Offset(g.cornerRadius, g.body.top + w * 0.032),
      Offset(w * 0.46, g.body.top + w * 0.032),
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.014
        ..color = color.highlight.withValues(alpha: 0.85),
    );

    if (scratches) {
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.004
        ..color = color.highlight.withValues(
          alpha: ToyTokens.shellScratchOpacity,
        );
      for (final (x1, y1, x2, y2) in _scratches) {
        canvas.drawLine(
          Offset(x1 * w, g.body.top + y1 * w),
          Offset(x2 * w, g.body.top + y2 * w),
          paint,
        );
      }
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(g.well, Radius.circular(w * 0.03)),
      Paint()..color = color.well,
    );

    // Embossed label: a light copy one step down-right of the dark one.
    // The only all-caps text in the app.
    for (final (shade, shift) in [(color.highlight, 1.0), (color.rim, 0.0)]) {
      final label = TextPainter(
        text: TextSpan(
          text: 'PUZZLE',
          style: TextStyle(
            fontFamily: AppFont.family,
            fontSize: w * 0.085,
            fontWeight: FontWeight.w700,
            letterSpacing: w * 0.012,
            color: shade,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        g.labelCenter - label.size.center(Offset.zero) + Offset(shift, shift),
      );
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(_ShellPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.scratches != scratches;
}
