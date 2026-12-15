import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';

class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpace.s4,
              children: [
                Row(
                  spacing: AppSpace.s3,
                  children: [
                    AppIconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: l10n.back,
                      onPressed: () => context.go('/settings'),
                    ),
                    Text(l10n.credits, style: AppText.title),
                  ],
                ),
                Center(
                  child: Image.asset(
                    'assets/images/logo_tile_toy.png',
                    width: 240,
                    height: 240,
                    semanticLabel: 'Tile Toy',
                  ),
                ),
                AppCard(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpace.s4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: AppSpace.s3,
                      children: [
                        Text(l10n.creditsImages),
                        Text(l10n.creditsSounds),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
