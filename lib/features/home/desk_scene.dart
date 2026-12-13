import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// The corner of a wooden study desk behind the toy on Home. It fades into
/// the page color at the bottom, where the cards begin.
class DeskScene extends StatelessWidget {
  const DeskScene({super.key});

  /// How much of the height, from the bottom, the fade covers.
  static const _fadeFraction = 0.3;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/home_scene.png',
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          excludeFromSemantics: true,
        ),
        const Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: _fadeFraction,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00F4EBD6), AppColors.page],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
