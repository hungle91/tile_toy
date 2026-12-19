import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme/tokens.dart';
import '../../core/widgets/app_card.dart';
import '../../l10n/app_localizations.dart';
import 'legal_loader.dart';
import 'markdown_view.dart';

/// Opens a web page in an in-app browser view (Custom Tabs on Android,
/// Safari view on iOS) and anything else, such as `mailto:`, in its own
/// app. False when nothing could open it.
Future<bool> openLegalLink(Uri uri) async {
  try {
    return await launchUrl(
      uri,
      mode: uri.isScheme('https') || uri.isScheme('http')
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );
  } on Exception {
    return false;
  }
}

/// The Privacy Policy or the Terms of Use, drawn in the app from markdown:
/// the copy at hand first, then the website's newer one (LegalLoader).
/// [language] picks a translation, as a link between the documents does;
/// without one the page follows the app language.
class LegalPage extends StatefulWidget {
  const LegalPage({
    super.key,
    required this.document,
    required this.loader,
    this.language,
    this.openLink = openLegalLink,
  });

  final LegalDocument document;
  final LegalLoader loader;
  final String? language;
  final Future<bool> Function(Uri uri) openLink;

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  static final _language = RegExp(r'^[a-z]{2,3}$');
  static final _markdownFile = RegExp(r'^([a-z]{2,3})\.md$');

  String? _shown;
  Stream<String>? _texts;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requested = widget.language;
    // It comes from a route, so it also names a file and a URL.
    final language = requested != null && _language.hasMatch(requested)
        ? requested
        : Localizations.localeOf(context).languageCode;
    if (language == _shown) return;
    _shown = language;
    _texts = widget.loader.watch(widget.document, language);
  }

  /// Where [href], as written in the markdown, points from this document.
  Uri _resolve(String href) => widget.loader.base
      .resolve('${widget.document.folder}/$_shown.md')
      .resolve(href);

  Future<void> _follow(String href) async {
    final target = _resolve(href);
    final base = widget.loader.base;
    final segments = target.pathSegments;
    if (target.scheme == base.scheme &&
        target.authority == base.authority &&
        target.path.startsWith(base.path) &&
        segments.length >= 2) {
      final document = LegalDocument.byFolder(segments[segments.length - 2]);
      final file = _markdownFile.firstMatch(segments.last);
      if (document != null && file != null) {
        context.go('/settings/${document.name}?language=${file[1]}');
        return;
      }
    }
    final messenger = ScaffoldMessenger.of(context);
    final failed = AppLocalizations.of(context)!.linkFailed;
    if (!await widget.openLink(target)) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return StreamBuilder<String>(
      stream: _texts,
      builder: (context, snapshot) {
        final text = snapshot.data;
        final heading = text == null
            ? null
            : RegExp(r'^# (.+)\n*', multiLine: true).firstMatch(text);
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
                        Expanded(
                          child: Semantics(
                            header: true,
                            child: Text(
                              heading?[1] ??
                                  switch (widget.document) {
                                    LegalDocument.privacy => l10n.privacyPolicy,
                                    LegalDocument.terms => l10n.termsOfUse,
                                  },
                              style: AppText.title,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (text != null)
                      AppCard(
                        child: MarkdownView(
                          // The title is drawn above, beside the back button.
                          data: heading == null
                              ? text
                              : text.replaceRange(
                                  heading.start,
                                  heading.end,
                                  '',
                                ),
                          onLink: _follow,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
