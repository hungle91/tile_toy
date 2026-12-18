import 'package:material_ui/material_ui.dart';

/// The top of a wooden study desk behind the toy on Home. It fades out at the
/// bottom, where the cards begin on the room background.
class DeskScene extends StatelessWidget {
  const DeskScene({super.key});

  /// How much of the height, from the bottom, the fade covers.
  static const _fadeFraction = 0.3;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (bounds) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0x00FFFFFF)],
        stops: [1 - _fadeFraction, 1],
      ).createShader(bounds),
      child: Image.asset(
        'assets/images/home_scene.webp',
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      ),
    );
  }
}
