import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/progress/save_service.dart';
import '../core/progress/settings.dart';
import '../l10n/app_localizations.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

class TileToyApp extends StatelessWidget {
  const TileToyApp({
    super.key,
    required this.router,
    required this.save,
    this.messengerKey,
  });

  final GoRouter router;

  /// Its language setting picks the app's locale.
  final SaveService save;

  final GlobalKey<ScaffoldMessengerState>? messengerKey;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(listenable: save, builder: _build);
  }

  Widget _build(BuildContext context, Widget? _) {
    return MaterialApp.router(
      locale: switch (save.settings.language) {
        AppLanguage.device => null,
        final language => Locale(language.name),
      },
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: messengerKey,
      routerConfig: router,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      theme: buildAppTheme(),
      // Not AppLocalizations.localizationsDelegates: gen-l10n still lists the
      // deprecated flutter_localizations delegates, which material_ui widgets
      // do not accept.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => _PhonePortraitLock(
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: AppLayout.textScaleMax,
          child: child!,
        ),
      ),
    );
  }
}

/// Phones are locked to portrait; tablets rotate freely.
class _PhonePortraitLock extends StatefulWidget {
  const _PhonePortraitLock({required this.child});

  final Widget child;

  @override
  State<_PhonePortraitLock> createState() => _PhonePortraitLockState();
}

class _PhonePortraitLockState extends State<_PhonePortraitLock> {
  bool? _isPhone;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final shortestSide = MediaQuery.sizeOf(context).shortestSide;
    // Zero before the first layout on some devices; wait for a real size.
    if (shortestSide == 0) return;
    final isPhone = shortestSide < AppLayout.tabletMinShortestSide;
    if (isPhone == _isPhone) return;
    _isPhone = isPhone;
    SystemChrome.setPreferredOrientations(
      isPhone ? [DeviceOrientation.portraitUp] : [],
    );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
