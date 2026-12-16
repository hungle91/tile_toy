import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// The illustrated icons of the design system, section 10, and the tapping
/// hand of the first game.
enum Art {
  home('home'),
  journey('journey'),
  daily('daily'),
  photos('photos'),
  toybox('toybox'),
  shop('shop'),
  star('star'),
  hint('hint'),
  undo('undo'),
  streak('streak'),
  streakFreeze('streak_freeze'),
  lock('lock'),
  hand('hand');

  const Art(this.file);

  final String file;
}

/// An illustrated icon. It has no label of its own: the control or text
/// around it tells screen readers what it is.
///
/// Without [size] it takes the size of the surrounding [IconTheme]. A [tint]
/// paints the whole shape one flat color, for an empty star.
class ArtIcon extends StatelessWidget {
  const ArtIcon(this.art, {super.key, this.size, this.tint});

  final Art art;
  final double? size;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final side = size ?? IconTheme.of(context).size ?? AppSize.iconArt;
    return Image.asset(
      'assets/images/icon_${art.file}.png',
      width: side,
      height: side,
      color: tint,
      colorBlendMode: tint == null ? null : BlendMode.srcIn,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}
