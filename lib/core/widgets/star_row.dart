import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// Three stars, [stars] of them earned. [label] says the count in words, so
/// color is not the only signal.
///
/// With [animate] the earned stars appear one after another.
class StarRow extends StatefulWidget {
  const StarRow({
    super.key,
    required this.stars,
    required this.label,
    this.size = AppSize.star,
    this.animate = false,
  });

  final int stars;
  final String label;
  final double size;
  final bool animate;

  @override
  State<StarRow> createState() => _StarRowState();
}

class _StarRowState extends State<StarRow> with SingleTickerProviderStateMixin {
  static const _count = 3;

  late final AnimationController _appear = AnimationController(
    vsync: this,
    value: widget.animate ? 0 : 1,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started || !widget.animate) return;
    _started = true;
    _appear
      ..duration = _fade
          ? AppMotion.fade
          : AppMotion.starStagger * (_count - 1) + AppMotion.pop
      ..forward();
  }

  @override
  void dispose() {
    _appear.dispose();
    super.dispose();
  }

  /// Reduced motion: the earned stars fade in together instead of popping
  /// one after another.
  bool get _fade => MediaQuery.disableAnimationsOf(context);

  /// When star [index] pops, as a part of the whole run.
  Animation<double> _pop(int index) {
    final total = _appear.duration!.inMilliseconds;
    final start = AppMotion.starStagger.inMilliseconds * index;
    return CurvedAnimation(
      parent: _appear,
      curve: Interval(
        start / total,
        (start + AppMotion.pop.inMilliseconds) / total,
        curve: AppMotion.popCurve,
      ),
    );
  }

  Widget _star(Color face, Color edge) => Stack(
    alignment: Alignment.center,
    children: [
      Icon(Icons.star_rounded, size: widget.size, color: edge),
      Icon(Icons.star_rounded, size: widget.size * 0.76, color: face),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final earned = _star(AppColors.star, AppColors.starEdge);
    return Semantics(
      label: widget.label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _count; i++)
            Stack(
              children: [
                _star(AppColors.starEmpty, AppColors.starEmpty),
                if (i < widget.stars)
                  if (!widget.animate)
                    earned
                  else if (_fade)
                    FadeTransition(
                      opacity: CurvedAnimation(
                        parent: _appear,
                        curve: AppMotion.fadeCurve,
                      ),
                      child: earned,
                    )
                  else
                    ScaleTransition(scale: _pop(i), child: earned),
              ],
            ),
        ],
      ),
    );
  }
}
