import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/progress/save_service.dart';
import '../../core/widgets/art_icon.dart';
import '../../l10n/app_localizations.dart';
import 'shell_style.dart';
import 'shell_names.dart';

/// The six shells as swatches: the chosen one has a ring, a locked one
/// a lock and what unlocks it. Choosing saves at once.
class ShellPicker extends StatelessWidget {
  const ShellPicker({
    super.key,
    required this.save,
    this.textColor = AppColors.textMuted,
  });

  final SaveService save;

  /// [AppColors.text] where the picker sits straight on a room background.
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: save,
      builder: (context, _) => Wrap(
        spacing: AppSpace.s3,
        runSpacing: AppSpace.s3,
        children: [
          for (final style in ShellStyle.values)
            _Swatch(
              style: style,
              selected: save.settings.shellStyle == style,
              unlocked: save.unlockedShells.contains(style),
              onChosen: () =>
                  save.saveSettings(save.settings.copyWith(shellStyle: style)),
              textColor: textColor,
            ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.style,
    required this.selected,
    required this.unlocked,
    required this.onChosen,
    required this.textColor,
  });

  static const _width = 96.0;

  final ShellStyle style;
  final bool selected;
  final bool unlocked;
  final VoidCallback onChosen;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final name = l10n.shellName(style);
    final condition = l10n.shellCondition(style);
    final label = !unlocked && condition != null
        ? l10n.shellSwatchLocked(name, condition)
        : selected
        ? l10n.shellSwatchSelected(name)
        : name;
    return Semantics(
      label: label,
      button: unlocked,
      selected: selected,
      excludeSemantics: true,
      onTap: unlocked ? onChosen : null,
      child: InkResponse(
        onTap: unlocked ? onChosen : null,
        child: SizedBox(
          width: _width,
          child: Column(
            spacing: AppSpace.s1,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpace.s1),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected
                        ? AppColors.selectedEdge
                        : Colors.transparent,
                    width: AppBorder.edge,
                  ),
                ),
                child: Opacity(
                  opacity: unlocked ? 1 : ToyTokens.levelLockedOpacity,
                  child: Container(
                    width: AppSize.touchMin,
                    height: AppSize.touchMin,
                    alignment: Alignment.center,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: style.base.withValues(alpha: style.opacity),
                    ),
                    foregroundDecoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: style.rim,
                        width: AppBorder.selected,
                      ),
                    ),
                    child: CustomPaint(
                      painter: _PatternPainter(style),
                      child: unlocked
                          ? const SizedBox.expand()
                          : const Center(
                              child: ArtIcon(
                                Art.lock,
                                size: AppSize.iconArtSmall,
                              ),
                            ),
                    ),
                  ),
                ),
              ),
              Text(
                name,
                style: AppText.label.copyWith(color: textColor),
                textAlign: TextAlign.center,
              ),
              if (!unlocked && condition != null)
                Text(
                  condition,
                  style: AppText.caption.copyWith(color: textColor),
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PatternPainter extends CustomPainter {
  _PatternPainter(this.style);

  final ShellStyle style;

  @override
  void paint(Canvas canvas, Size size) => paintShellPattern(
    canvas,
    style,
    Offset.zero & size,
    cell: size.width / 4,
  );

  @override
  bool shouldRepaint(_PatternPainter oldDelegate) => oldDelegate.style != style;
}
