import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../core/monetization/full_version.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/raised_button.dart';
import '../../l10n/app_localizations.dart';

/// The Full Version with the store's price, and Restore Purchases.
class ShopScreen extends StatefulWidget {
  const ShopScreen({super.key, required this.fullVersion});

  final FullVersion fullVersion;

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  void initState() {
    super.initState();
    widget.fullVersion.openShop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final fullVersion = widget.fullVersion;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpace.s4),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: ListenableBuilder(
              listenable: Listenable.merge([fullVersion, fullVersion.save]),
              builder: (context, _) {
                final owned = fullVersion.save.fullVersion;
                final state = fullVersion.state;
                final price = fullVersion.price;
                final idle = state == PurchaseState.idle;
                final line = switch (fullVersion.message) {
                  PurchaseMessage.unlocked => l10n.fullVersionUnlocked,
                  PurchaseMessage.restored => l10n.fullVersionRestored,
                  PurchaseMessage.failed => l10n.purchaseFailed,
                  PurchaseMessage.notRestored => l10n.fullVersionNotFound,
                  null when owned => null,
                  null when state == PurchaseState.pending =>
                    l10n.purchasePending,
                  null when price == null && !fullVersion.loadingPrice =>
                    l10n.storeUnavailable,
                  null => null,
                };
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpace.s4,
                  children: [
                    Row(
                      spacing: AppSpace.s3,
                      children: [
                        AppIconButton(
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: l10n.back,
                          onPressed: () => context.go('/'),
                        ),
                        Text(l10n.shop, style: AppText.title),
                      ],
                    ),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: AppSpace.s3,
                        children: [
                          Text(l10n.fullVersion, style: AppText.heading),
                          for (final benefit in [
                            l10n.fullVersionAds,
                            l10n.fullVersionHints,
                            l10n.fullVersionPhotos,
                            l10n.fullVersionShell,
                          ])
                            Row(
                              spacing: AppSpace.s2,
                              children: [
                                const Icon(
                                  Icons.check_rounded,
                                  color: AppColors.textMuted,
                                ),
                                Expanded(
                                  child: Text(benefit, style: AppText.body),
                                ),
                              ],
                            ),
                          if (owned)
                            Text(l10n.fullVersionOwned, style: AppText.body)
                          else ...[
                            RaisedButton(
                              label: price == null
                                  ? l10n.buy
                                  : l10n.fullVersionBuy(price),
                              icon:
                                  state == PurchaseState.buying ||
                                      fullVersion.loadingPrice
                                  ? const _Spinner()
                                  : null,
                              variant: RaisedButtonVariant.primary,
                              onPressed: idle && price != null
                                  ? fullVersion.buy
                                  : null,
                            ),
                            RaisedButton(
                              label: l10n.restorePurchases,
                              icon: state == PurchaseState.restoring
                                  ? const _Spinner()
                                  : null,
                              onPressed: idle ? fullVersion.restore : null,
                            ),
                          ],
                          if (line != null)
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                line,
                                style: AppText.caption,
                                textAlign: TextAlign.center,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Fills a disabled button's icon slot while the store works.
class _Spinner extends StatelessWidget {
  const _Spinner();

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: AppSize.icon,
    child: CircularProgressIndicator(color: AppColors.onDisabled),
  );
}
