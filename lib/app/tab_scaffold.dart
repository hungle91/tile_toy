import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/app_tab_bar.dart';
import '../l10n/app_localizations.dart';
import 'theme/tokens.dart';

/// The frame around the five tabs. The bar sits at the bottom, or becomes a
/// rail on the left on a tablet in landscape.
class TabScaffold extends StatelessWidget {
  const TabScaffold({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final size = MediaQuery.sizeOf(context);
    final rail =
        size.width >= AppLayout.railMinWidth && size.width > size.height;

    // The illustrated tab icons of issue E6-4 are not made yet.
    final bar = AppTabBar(
      axis: rail ? Axis.vertical : Axis.horizontal,
      currentIndex: shell.currentIndex,
      onSelected: (index) =>
          shell.goBranch(index, initialLocation: index == shell.currentIndex),
      tabs: [
        (icon: Icons.home_rounded, label: l10n.tabHome),
        (icon: Icons.map_rounded, label: l10n.tabJourney),
        (icon: Icons.calendar_month_rounded, label: l10n.tabDaily),
        (icon: Icons.photo_library_rounded, label: l10n.tabPhotos),
        (icon: Icons.inventory_2_rounded, label: l10n.tabToyBox),
      ],
    );

    return Scaffold(
      body: rail
          ? Row(
              children: [
                bar,
                Expanded(child: shell),
              ],
            )
          : Column(
              children: [
                Expanded(child: shell),
                bar,
              ],
            ),
    );
  }
}

/// Stands in for a tab whose feature is not built yet.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title, style: AppText.title),
          const SizedBox(height: AppSpace.s2),
          Text(
            AppLocalizations.of(context)!.comingSoon,
            style: AppText.caption,
          ),
        ],
      ),
    );
  }
}
