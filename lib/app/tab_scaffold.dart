import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/widgets/app_tab_bar.dart';
import '../core/widgets/art_icon.dart';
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

    final bar = AppTabBar(
      axis: rail ? Axis.vertical : Axis.horizontal,
      currentIndex: shell.currentIndex,
      onSelected: (index) =>
          shell.goBranch(index, initialLocation: index == shell.currentIndex),
      tabs: [
        (
          icon: const ArtIcon(Art.home, size: AppSize.iconArtSmall),
          label: l10n.tabHome,
        ),
        (
          icon: const ArtIcon(Art.journey, size: AppSize.iconArtSmall),
          label: l10n.tabJourney,
        ),
        (
          icon: const ArtIcon(Art.daily, size: AppSize.iconArtSmall),
          label: l10n.tabDaily,
        ),
        (
          icon: const ArtIcon(Art.photos, size: AppSize.iconArtSmall),
          label: l10n.tabPhotos,
        ),
        (
          icon: const ArtIcon(Art.toybox, size: AppSize.iconArtSmall),
          label: l10n.tabToyBox,
        ),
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
