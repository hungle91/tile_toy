import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

enum RaisedButtonVariant { primary, secondary, danger }

/// The pill button raised by a 4 px darker bottom edge. Pressed, the face
/// moves down onto the edge. Disabled when [onPressed] is null.
///
/// Use at most one primary button per screen.
class RaisedButton extends StatefulWidget {
  const RaisedButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = RaisedButtonVariant.secondary,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final RaisedButtonVariant variant;
  final Widget? icon;

  @override
  State<RaisedButton> createState() => _RaisedButtonState();
}

class _RaisedButtonState extends State<RaisedButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (widget.onPressed != null) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final (face, edge, on) = switch (widget.variant) {
      _ when !enabled => (
        AppColors.disabled,
        AppColors.disabledEdge,
        AppColors.onDisabled,
      ),
      RaisedButtonVariant.primary => (
        AppColors.primary,
        AppColors.primaryEdge,
        AppColors.onPrimary,
      ),
      RaisedButtonVariant.secondary => (
        AppColors.secondary,
        AppColors.secondaryEdge,
        AppColors.onSecondary,
      ),
      RaisedButtonVariant.danger => (
        AppColors.danger,
        AppColors.dangerEdge,
        AppColors.onDanger,
      ),
    };
    final lift = _pressed ? 0.0 : AppBorder.edge;
    // Reduced motion: no travel animation, the face just changes place.
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.press;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressed(true),
        onTapCancel: () => _setPressed(false),
        onTapUp: (_) => _setPressed(false),
        onTap: widget.onPressed,
        child: SizedBox(
          height: AppSize.button + AppBorder.edge,
          child: AnimatedPadding(
            duration: duration,
            curve: AppMotion.pressCurve,
            padding: EdgeInsets.only(top: AppBorder.edge - lift),
            child: DecoratedBox(
              // The edge is the same pill, showing below the face.
              decoration: ShapeDecoration(
                color: edge,
                shape: const StadiumBorder(),
              ),
              child: AnimatedPadding(
                duration: duration,
                curve: AppMotion.pressCurve,
                padding: EdgeInsets.only(bottom: lift),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: face,
                    shape: StadiumBorder(side: BorderSide(color: edge)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.s5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          IconTheme(
                            data: IconThemeData(color: on, size: AppSize.icon),
                            child: widget.icon!,
                          ),
                          const SizedBox(width: AppSpace.s2),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppText.body.copyWith(
                              fontWeight: FontWeight.w700,
                              color: on,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
