import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../app/theme/tokens.dart';
import '../../core/config.dart';
import 'shell_style.dart';

/// Where each part of the toy sits, as fractions of the shell width.
@visibleForTesting
class ShellGeometry {
  ShellGeometry(this.width, this.size);

  /// Height of the whole toy, key-ring loop included, per unit of width.
  /// The tallest Parking slot, at the smallest board size, sets it.
  static const heightRatio = 1.36;

  static final _smallestSize = AppConfig.shuffleMovesBySize.keys.reduce(
    math.min,
  );

  final double width;

  /// Tiles per side of the board.
  final int size;

  double get _loopRise => width * 0.06;
  double get _padding => width * 0.06;

  Rect get body => Rect.fromLTRB(0, _loopRise, width, width * heightRatio);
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

  double _cellFor(int tiles) => (well.width - 2 * wellInset) / tiles;

  /// Where the board's child goes: the grid, and one row above it whose
  /// last cell holds the Parked tile.
  Rect get board {
    final grid = well.deflate(wellInset);
    return Rect.fromLTRB(
      grid.left,
      grid.top - _cellFor(size),
      grid.right,
      grid.bottom,
    );
  }

  /// The recess above the last column that holds the Parked tile. It joins
  /// the well and leaves the tile the same margin the grid has.
  Rect get slot => _slotFor(size);

  Rect _slotFor(int tiles) {
    final cell = _cellFor(tiles);
    return Rect.fromLTRB(
      well.right - 2 * wellInset - cell,
      well.top - cell,
      well.right,
      well.top,
    );
  }

  Offset get loopCenter => Offset(width * 0.84, body.top);
  double get loopRadius => width * 0.05;
  double get loopStroke => width * 0.024;

  /// The whole loop, including the half behind the body that shows through
  /// the Transparent shell.
  Rect get loop =>
      Rect.fromCircle(center: loopCenter, radius: loopRadius + loopStroke / 2);

  /// The box the embossed label is centered in: beside the preview and clear
  /// of the widest Parking slot, so it sits still at every size.
  Rect get label {
    final gap = width * 0.03;
    return Rect.fromLTRB(
      preview.right + gap,
      preview.top,
      _slotFor(_smallestSize).left - gap,
      preview.bottom,
    );
  }

  /// Two lines, so it stays large in the narrow box: one line would have to
  /// shrink to about two thirds of this size.
  static const labelText = 'TILE\nTOY';

  TextStyle labelStyle(Color color) => TextStyle(
    fontFamily: AppFont.family,
    fontSize: width * 0.075,
    fontWeight: FontWeight.w700,
    height: 1,
    letterSpacing: width * 0.01,
    color: color,
  );
}

/// The plastic toy: body, key-ring loop, embossed label, the preview picture
/// in the top-left corner, and the [board] in the well with the Parking slot
/// above its last column.
class ToyShell extends StatelessWidget {
  const ToyShell({
    super.key,
    required this.style,
    required this.size,
    required this.board,
    this.preview,
    this.scratches = true,
  });

  final ShellStyle style;

  /// Tiles per side of the board, which sets the Parking slot's size.
  final int size;

  /// Fills the well and the row above it, whose last cell is the Parking
  /// slot. Normally a BoardView.
  final Widget board;

  /// Fills the red-framed preview square.
  final Widget? preview;

  /// Light scratches on the plastic.
  final bool scratches;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1 / ShellGeometry.heightRatio,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = ShellGeometry(constraints.maxWidth, size);
          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _ShellPainter(style, scratches, size),
                ),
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
              Positioned.fromRect(rect: geometry.board, child: board),
            ],
          );
        },
      ),
    );
  }
}

class _ShellPainter extends CustomPainter {
  _ShellPainter(this.style, this.scratches, this.boardSize);

  final ShellStyle style;
  final bool scratches;
  final int boardSize;

  /// Scratch lines as (x1, y1, x2, y2), fractions of the shell width from
  /// the body's top-left. Fixed, so every toy wears the same way.
  static const _scratches = [
    (0.30, 0.10, 0.42, 0.13),
    (0.40, 0.31, 0.56, 0.28),
    (0.04, 0.55, 0.05, 0.70),
    (0.95, 0.80, 0.96, 0.92),
    (0.22, 1.26, 0.38, 1.27),
    (0.74, 1.25, 0.80, 1.275),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final g = ShellGeometry(size.width, boardSize);
    final w = size.width;
    final rimWidth = w * 0.012;

    // Key-ring loop, drawn first so the body covers its lower half.
    canvas.drawCircle(
      g.loopCenter,
      g.loopRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = g.loopStroke
        ..color = style.rim,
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
        ..color = style.highlight,
    );

    final body = RRect.fromRectAndRadius(
      g.body,
      Radius.circular(g.cornerRadius),
    );
    canvas.drawRRect(
      body,
      Paint()..color = style.base.withValues(alpha: style.opacity),
    );
    if (style.pattern != null) {
      canvas
        ..save()
        ..clipRRect(body);
      paintShellPattern(canvas, style, g.body, cell: w * 0.085);
      canvas.restore();
      // A plain plate keeps the embossed label readable.
      canvas.drawRRect(
        RRect.fromRectAndRadius(g.label, Radius.circular(w * 0.03)),
        Paint()..color = style.base,
      );
    }
    canvas.drawRRect(
      body.deflate(rimWidth / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = rimWidth
        ..color = style.rim,
    );

    // One soft highlight band near the top-left corner.
    canvas.drawLine(
      Offset(g.cornerRadius, g.body.top + w * 0.032),
      Offset(w * 0.46, g.body.top + w * 0.032),
      Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.014
        ..color = style.highlight.withValues(alpha: 0.85),
    );

    if (scratches) {
      final paint = Paint()
        ..strokeCap = StrokeCap.round
        ..strokeWidth = w * 0.004
        ..color = style.highlight.withValues(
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

    canvas.drawPath(
      _recess(g.well, g.slot, w * 0.03),
      Paint()..color = style.well,
    );

    // Embossed label: a light copy one step down-right of the dark one.
    // The only all-caps text in the app.
    for (final (shade, shift) in [(style.highlight, 1.0), (style.rim, 0.0)]) {
      final label = TextPainter(
        text: TextSpan(
          text: ShellGeometry.labelText,
          style: g.labelStyle(shade),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      label.paint(
        canvas,
        g.label.center - label.size.center(Offset.zero) + Offset(shift, shift),
      );
      label.dispose();
    }
  }

  /// The well and the Parking slot as one recess, every corner rounded by
  /// [radius], the inside one where they meet too.
  static Path _recess(Rect well, Rect slot, double radius) {
    final r = Radius.circular(radius);
    return Path()
      ..moveTo(well.left, well.top + radius)
      ..arcToPoint(Offset(well.left + radius, well.top), radius: r)
      ..lineTo(slot.left - radius, well.top)
      ..arcToPoint(
        Offset(slot.left, well.top - radius),
        radius: r,
        clockwise: false,
      )
      ..lineTo(slot.left, slot.top + radius)
      ..arcToPoint(Offset(slot.left + radius, slot.top), radius: r)
      ..lineTo(slot.right - radius, slot.top)
      ..arcToPoint(Offset(slot.right, slot.top + radius), radius: r)
      ..lineTo(well.right, well.bottom - radius)
      ..arcToPoint(Offset(well.right - radius, well.bottom), radius: r)
      ..lineTo(well.left + radius, well.bottom)
      ..arcToPoint(Offset(well.left, well.bottom - radius), radius: r)
      ..close();
  }

  @override
  bool shouldRepaint(_ShellPainter oldDelegate) =>
      oldDelegate.style != style ||
      oldDelegate.scratches != scratches ||
      oldDelegate.boardSize != boardSize;
}
