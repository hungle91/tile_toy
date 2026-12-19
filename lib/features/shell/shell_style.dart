import 'package:flutter/widgets.dart';

import '../../app/theme/tokens.dart';

enum ShellPattern { dots, stripes, checks, waves }

/// The six shells (`toy.shell.*`). A shell has one base color; rim, well,
/// highlight and the pattern's color are derived from it by one rule.
enum ShellStyle {
  yellow(Color(0xFFF7C948)),
  dots(Color(0xFFF59BB7), pattern: ShellPattern.dots),
  stripes(Color(0xFF6DB7F2), pattern: ShellPattern.stripes),
  checks(Color(0xFF8CCB6B), pattern: ShellPattern.checks),
  waves(Color(0xFFF6A15A), pattern: ShellPattern.waves),
  // The rule gives too little contrast under the tiles, so the well is set.
  transparent(
    Color(0xFFE3F0F2),
    opacity: 0.55,
    wellOverride: Color(0xFF848B8C),
  );

  const ShellStyle(
    this.base, {
    this.pattern,
    this.opacity = 1,
    this.wellOverride,
  });

  final Color base;

  /// Painted on the shell face in [patternColor], or null for a plain shell.
  final ShellPattern? pattern;

  /// Opacity of the shell body.
  final double opacity;
  final Color? wellOverride;

  static const _black = Color(0xFF000000);
  static const _white = Color(0xFFFFFFFF);

  /// The body edge and embossed details.
  Color get rim => Color.lerp(base, _black, ToyTokens.shellRimDarken)!;

  /// The floor under the tiles.
  Color get well =>
      wellOverride ?? Color.lerp(base, _black, ToyTokens.shellWellDarken)!;

  Color get highlight =>
      Color.lerp(base, _white, ToyTokens.shellHighlightLighten)!;

  Color get patternColor =>
      Color.lerp(base, _white, ToyTokens.shellPatternLighten)!;
}

/// Paints [style]'s pattern over [area]. It spills past the edges, so the
/// caller clips. [cell] is the pattern's repeat distance. A plain shell
/// paints nothing.
void paintShellPattern(
  Canvas canvas,
  ShellStyle style,
  Rect area, {
  required double cell,
}) {
  final pattern = style.pattern;
  if (pattern == null) return;
  final fill = Paint()..color = style.patternColor;
  final stroke = Paint()
    ..color = style.patternColor
    ..style = PaintingStyle.stroke;
  final rows = (area.height / cell).ceil() + 1;
  final columns = (area.width / cell).ceil() + 1;
  switch (pattern) {
    case ShellPattern.dots:
      for (var row = 0; row < rows; row++) {
        for (var column = 0; column < columns; column++) {
          canvas.drawCircle(
            area.topLeft +
                Offset((column + (row.isOdd ? 0.5 : 0)) * cell, row * cell),
            cell * 0.24,
            fill,
          );
        }
      }
    case ShellPattern.stripes:
      stroke.strokeWidth = cell * 0.5;
      final step = cell * 1.5;
      // The lines run one cell past the top and bottom, so their square
      // ends fall outside the clip.
      final reach = area.height + 2 * cell;
      for (var x = area.left; x < area.right + reach; x += step) {
        canvas.drawLine(
          Offset(x, area.top - cell),
          Offset(x - reach, area.bottom + cell),
          stroke,
        );
      }
    case ShellPattern.checks:
      for (var row = 0; row < rows; row++) {
        for (var column = row % 2; column < columns; column += 2) {
          canvas.drawRect(
            Rect.fromLTWH(
              area.left + column * cell,
              area.top + row * cell,
              cell,
              cell,
            ),
            fill,
          );
        }
      }
    case ShellPattern.waves:
      stroke
        ..strokeWidth = cell * 0.26
        ..strokeCap = StrokeCap.round;
      for (var row = 0; row < rows; row++) {
        final y = area.top + (row + 0.5) * cell;
        final path = Path()..moveTo(area.left, y);
        for (var column = 0; column < columns; column++) {
          path.relativeQuadraticBezierTo(
            cell / 2,
            cell * (column.isEven ? -0.6 : 0.6),
            cell,
            0,
          );
        }
        canvas.drawPath(path, stroke);
      }
  }
}
