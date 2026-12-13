import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

typedef AppTab = ({IconData icon, String label});

/// The tab bar of rounded tiles. Horizontal at the bottom of the screen, or
/// vertical as a rail on the left of a tablet in landscape.
class AppTabBar extends StatelessWidget {
  const AppTabBar({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
    this.axis = Axis.horizontal,
  });

  final List<AppTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final Axis axis;

  @override
  Widget build(BuildContext context) {
    final horizontal = axis == Axis.horizontal;
    final tiles = [
      for (final (index, tab) in tabs.indexed)
        _TabTile(
          tab: tab,
          selected: index == currentIndex,
          onTap: () => onSelected(index),
          expand: horizontal,
        ),
    ];
    return SafeArea(
      top: !horizontal,
      right: false,
      child: horizontal
          ? SizedBox(
              height: AppSize.tabBar,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.s2,
                  vertical: AppSpace.s1,
                ),
                child: Row(children: tiles),
              ),
            )
          : SizedBox(
              width: AppSize.tabBar + AppSpace.s6,
              child: Padding(
                padding: const EdgeInsets.all(AppSpace.s2),
                child: Column(children: tiles),
              ),
            ),
    );
  }
}

class _TabTile extends StatelessWidget {
  const _TabTile({
    required this.tab,
    required this.selected,
    required this.onTap,
    required this.expand,
  });

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final tile = Padding(
      padding: const EdgeInsets.all(AppSpace.s1),
      child: Semantics(
        button: true,
        selected: selected,
        label: tab.label,
        excludeSemantics: true,
        onTap: onTap,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            height: expand ? null : AppSize.tabBar,
            decoration: BoxDecoration(
              color: selected ? AppColors.selected : AppColors.card,
              borderRadius: BorderRadius.circular(AppRadius.tab),
              border: Border.all(
                color: selected ? AppColors.selectedEdge : AppColors.outline,
                width: selected ? AppBorder.selected : AppBorder.hairline,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  tab.icon,
                  size: AppSize.iconArtSmall,
                  color: selected ? AppColors.text : AppColors.textMuted,
                ),
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.label.copyWith(
                    color: selected ? AppColors.text : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return expand ? Expanded(child: tile) : tile;
  }
}
