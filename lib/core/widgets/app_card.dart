import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// The cream card. Never nest one inside another.
class AppCard extends StatelessWidget {
  const AppCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpace.s4),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.all(color: AppColors.outline, width: AppBorder.hairline),
        boxShadow: AppShadow.card,
      ),
      // So list tiles and their ink draw on the card, not under it.
      child: Material(type: MaterialType.transparency, child: child),
    );
  }
}

/// A 48 px round card-colored button with a Material rounded icon, or an
/// illustrated one. [label] is what screen readers announce.
class AppIconButton extends StatelessWidget {
  const AppIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final Widget icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      tooltip: label,
      icon: icon,
      style: IconButton.styleFrom(
        fixedSize: const Size.square(AppSize.touchMin),
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.text,
        disabledBackgroundColor: AppColors.disabled,
        disabledForegroundColor: AppColors.onDisabled,
        side: const BorderSide(color: AppColors.outline),
      ),
    );
  }
}

/// A small pill that states a short status. Not tappable.
class AppChip extends StatelessWidget {
  const AppChip({super.key, required this.icon, required this.label});

  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: AppSize.chip),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.s2),
      decoration: const ShapeDecoration(
        color: AppColors.chip,
        shape: StadiumBorder(),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: AppSpace.s1,
        children: [
          IconTheme(
            data: const IconThemeData(
              size: AppSize.chipIcon,
              color: AppColors.onChip,
            ),
            child: icon,
          ),
          Text(label, style: AppText.label.copyWith(color: AppColors.onChip)),
        ],
      ),
    );
  }
}

/// A card pill with a small icon and a number, for Moves and time.
class Counter extends StatelessWidget {
  const Counter({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$label: $value',
      excludeSemantics: true,
      child: Container(
        height: AppSize.touchMin,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s4),
        decoration: const ShapeDecoration(
          color: AppColors.card,
          shape: StadiumBorder(side: BorderSide(color: AppColors.outline)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.textMuted),
            const SizedBox(width: AppSpace.s2),
            Text(
              value,
              // Equal-width digits, so the number does not shift as it changes.
              style: AppText.title.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
