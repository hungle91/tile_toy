import 'package:flutter/widgets.dart';

/// The corner of a wooden study desk behind the toy on Home.
///
/// A flat stand-in drawn in code until the illustrated scene of issue E6-4
/// exists. Its colors belong to the illustration, so they are not tokens.
class DeskScene extends StatelessWidget {
  const DeskScene({super.key});

  static const _wall = Color(0xFFEADCC2);
  static const _wood = Color(0xFFC99B6A);
  static const _woodEdge = Color(0xFFA9794B);
  static const _glass = Color(0xFFDCEFF5);

  /// How much of the height the desk top takes.
  static const _deskFraction = 0.28;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: ColoredBox(color: _wall)),
        // A window, low enough to clear the status bar.
        Positioned(
          left: 24,
          top: 56,
          child: Container(
            width: 96,
            height: 120,
            decoration: BoxDecoration(
              color: _glass,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _wood, width: 6),
            ),
          ),
        ),
        const Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            widthFactor: 1,
            heightFactor: _deskFraction,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: _wood,
                border: Border(top: BorderSide(color: _woodEdge, width: 6)),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
