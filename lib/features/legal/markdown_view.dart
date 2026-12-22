import 'package:flutter/gestures.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens.dart';

/// Draws markdown in the app's text styles: headings, paragraphs, lists,
/// tables, rules, bold, italic and links. A tap on a link gives its href,
/// as written, to [onLink].
class MarkdownView extends StatefulWidget {
  const MarkdownView({super.key, required this.data, required this.onLink});

  final String data;
  final ValueChanged<String> onLink;

  @override
  State<MarkdownView> createState() => _MarkdownViewState();
}

class _MarkdownViewState extends State<MarkdownView> {
  final _recognizers = <TapGestureRecognizer>[];
  late List<Widget> _children = _parse();

  @override
  void didUpdateWidget(MarkdownView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data != oldWidget.data) _children = _parse();
  }

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  /// Built only when the markdown changes, so a link's recognizer lives as
  /// long as the text that holds it.
  List<Widget> _parse() {
    _disposeRecognizers();
    // GitHub's tables without its autolinks, as on the website.
    final nodes = md.Document(
      extensionSet: md.ExtensionSet(
        md.ExtensionSet.gitHubFlavored.blockSyntaxes,
        const [],
      ),
    ).parse(widget.data);
    return _blocks(nodes);
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpace.s3,
    children: _children,
  );

  /// One widget per block; loose text and inline elements, as in a tight
  /// list item, make one paragraph.
  List<Widget> _blocks(List<md.Node> nodes) {
    final widgets = <Widget>[];
    final inline = <md.Node>[];
    void flush() {
      if (inline.isEmpty) return;
      widgets.add(_text(List.of(inline), AppText.body));
      inline.clear();
    }

    for (final node in nodes) {
      if (node is md.Element && _blockTags.contains(node.tag)) {
        flush();
        widgets.add(_block(node));
      } else {
        inline.add(node);
      }
    }
    flush();
    return widgets;
  }

  static const _blockTags = {
    'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'p', 'ul', 'ol', 'li', 'table', //
    'hr', 'blockquote', 'pre',
  };

  Widget _block(md.Element element) {
    final children = element.children ?? const <md.Node>[];
    return switch (element.tag) {
      'h1' => Semantics(header: true, child: _text(children, AppText.title)),
      'h2' => Semantics(
        header: true,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpace.s2),
          child: _text(children, AppText.heading),
        ),
      ),
      'h3' || 'h4' || 'h5' || 'h6' => Semantics(
        header: true,
        child: _text(
          children,
          AppText.body.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      'ul' || 'ol' => _list(element),
      'table' => _table(element),
      'hr' => const Divider(color: AppColors.outline),
      'blockquote' => Container(
        padding: const EdgeInsets.only(left: AppSpace.s3),
        decoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppColors.outline, width: AppBorder.edge),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.s2,
          children: _blocks(children),
        ),
      ),
      'li' => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpace.s2,
        children: _blocks(children),
      ),
      _ => _text(children, AppText.body),
    };
  }

  Widget _list(md.Element list) {
    final ordered = list.tag == 'ol';
    final first = int.tryParse(list.attributes['start'] ?? '') ?? 1;
    final items = (list.children ?? const <md.Node>[]).whereType<md.Element>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpace.s2,
      children: [
        for (final (index, item) in items.indexed)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpace.s2,
            children: [
              Text(ordered ? '${first + index}.' : '•', style: AppText.body),
              Expanded(child: _block(item)),
            ],
          ),
      ],
    );
  }

  Widget _table(md.Element table) {
    final rows = [
      for (final section
          in (table.children ?? const <md.Node>[]).whereType<md.Element>())
        ...(section.children ?? const <md.Node>[]).whereType<md.Element>(),
    ];
    return Table(
      border: TableBorder.all(color: AppColors.outline),
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: [
        for (final row in rows)
          TableRow(
            children: [
              for (final cell
                  in (row.children ?? const <md.Node>[])
                      .whereType<md.Element>())
                Padding(
                  padding: const EdgeInsets.all(AppSpace.s2),
                  child: _text(
                    cell.children ?? const [],
                    cell.tag == 'th'
                        ? AppText.body.copyWith(fontWeight: FontWeight.w700)
                        : AppText.body,
                  ),
                ),
            ],
          ),
      ],
    );
  }

  Widget _text(List<md.Node> nodes, TextStyle style) =>
      Text.rich(TextSpan(children: _spans(nodes, style, null)), style: style);

  List<InlineSpan> _spans(
    List<md.Node> nodes,
    TextStyle style,
    TapGestureRecognizer? link,
  ) => [
    for (final node in nodes)
      switch (node) {
        md.Element(tag: 'br') => const TextSpan(text: '\n'),
        md.Element(tag: 'a', :final children, :final attributes) => TextSpan(
          children: _spans(
            children ?? const [],
            style.copyWith(
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.underline,
            ),
            _tap(attributes['href'] ?? ''),
          ),
        ),
        md.Element(:final tag, :final children) => TextSpan(
          children: _spans(children ?? const [], switch (tag) {
            'strong' => style.copyWith(fontWeight: FontWeight.w700),
            'em' => style.copyWith(fontStyle: FontStyle.italic),
            'del' => style.copyWith(decoration: TextDecoration.lineThrough),
            _ => style,
          }, link),
        ),
        _ => TextSpan(
          text: _unescape(node.textContent),
          style: style,
          recognizer: link,
        ),
      },
  ];

  TapGestureRecognizer _tap(String href) {
    final recognizer = TapGestureRecognizer()
      ..onTap = () => widget.onLink(href);
    _recognizers.add(recognizer);
    return recognizer;
  }
}

/// The parser escapes text for HTML; the app shows it as written.
String _unescape(String text) => text.replaceAllMapped(
  RegExp(r'&(amp|lt|gt|quot|#39|#x27);'),
  (match) => switch (match[1]) {
    'amp' => '&',
    'lt' => '<',
    'gt' => '>',
    'quot' => '"',
    _ => "'",
  },
);
