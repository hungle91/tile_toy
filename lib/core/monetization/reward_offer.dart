import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';
import '../../app/toast.dart';
import '../../l10n/app_localizations.dart';
import '../widgets/raised_button.dart';
import 'ads_service.dart';

/// Keeps a rewarded ad loaded while the player is [eligible] for a reward and
/// this part of the screen shows, and builds with whether the offer can be
/// taken now.
class RewardOffer extends StatefulWidget {
  const RewardOffer({
    super.key,
    required this.ads,
    required this.eligible,
    required this.builder,
  });

  final AdsService ads;
  final bool eligible;
  final Widget Function(BuildContext context, bool offerReady) builder;

  @override
  State<RewardOffer> createState() => _RewardOfferState();
}

class _RewardOfferState extends State<RewardOffer> {
  bool _showing = false;

  // Runs again when a hidden tab is opened, so a failed load is retried.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final showing = TickerMode.valuesOf(context).enabled;
    if (showing && !_showing) _load();
    _showing = showing;
  }

  @override
  void didUpdateWidget(RewardOffer old) {
    super.didUpdateWidget(old);
    if (_showing && !old.eligible) _load();
  }

  // After the frame: a load may change what is being built.
  void _load() {
    if (!widget.eligible) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => widget.ads.loadRewarded(),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: widget.ads.rewardedReady,
    builder: (context, ready, _) =>
        widget.builder(context, widget.eligible && ready),
  );
}

/// Asks whether to watch an ad, and grants the reward when the ad reports
/// completion. [placement] names the offer for analytics, [offer] says what
/// the ad earns, [thanks] what was given.
Future<void> showRewardDialog(
  BuildContext context,
  AdsService ads, {
  required String placement,
  required String offer,
  required String thanks,
  required Future<void> Function() grant,
}) async {
  final l10n = AppLocalizations.of(context)!;
  final messenger = ScaffoldMessenger.of(context);
  final watch = await showDialog<bool>(
    context: context,
    builder: (context) => Dialog(
      child: Padding(
        padding: const EdgeInsets.all(AppSpace.s6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s3,
          children: [
            Text(
              l10n.rewardTitle,
              style: AppText.heading,
              textAlign: TextAlign.center,
            ),
            Text(offer, textAlign: TextAlign.center),
            Row(
              spacing: AppSpace.s3,
              children: [
                Expanded(
                  child: RaisedButton(
                    label: l10n.notNow,
                    onPressed: () => Navigator.pop(context, false),
                  ),
                ),
                Expanded(
                  child: RaisedButton(
                    label: l10n.watchAd,
                    variant: RaisedButtonVariant.primary,
                    onPressed: () => Navigator.pop(context, true),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  if (watch != true) return;
  final earned = await ads.showRewarded(grant, placement: placement);
  if (messenger.mounted) {
    showToast(messenger, earned ? thanks : l10n.noReward);
  }
}
