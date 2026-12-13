import 'package:flutter/widgets.dart';

import '../../app/theme/tokens.dart';

/// The six shell colors (`toy.shell.*`). A shell has one base color; rim,
/// well and highlight are derived from it by one rule.
enum ShellColor {
  yellow(Color(0xFFF7C948)),
  pink(Color(0xFFF59BB7)),
  blue(Color(0xFF6DB7F2)),
  green(Color(0xFF8CCB6B)),
  orange(Color(0xFFF6A15A)),
  // The rule gives too little contrast under the tiles, so the well is set.
  transparent(
    Color(0xFFE3F0F2),
    opacity: 0.55,
    wellOverride: Color(0xFF848B8C),
  );

  const ShellColor(this.base, {this.opacity = 1, this.wellOverride});

  final Color base;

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
}
