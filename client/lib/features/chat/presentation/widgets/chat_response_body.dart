import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../../../../app/app_theme.dart';
import '../../../../shared/widgets/wellness_ui.dart';

/// Rich response content without a second scroll view or text-input focus.
class ChatResponseBody extends StatelessWidget {
  const ChatResponseBody({required this.text, super.key});
  final String text;
  static final _markdown = RegExp(
    r'(^|\n)\s*(#{1,6}\s|[-*+]\s|\d+[.)]\s|>\s|```)|\*\*|__|`|\[[^\]]+\]\(',
    multiLine: true,
  );
  @override
  Widget build(BuildContext context) {
    final body = Theme.of(
      context,
    ).textTheme.bodyLarge?.copyWith(color: AppTheme.ink, height: 1.5);
    if (!_markdown.hasMatch(text)) {
      return Text(text, textAlign: TextAlign.left, style: body);
    }
    return MarkdownBody(
      data: text,
      selectable: false, // The enclosing SelectionArea owns the native toolbar.
      shrinkWrap: true,
      fitContent: true,
      softLineBreak: true,
      imageBuilder: (_, title, alt) => Text(alt ?? title ?? '', style: body),
      onTapLink: (_, href, _) {
        final uri = Uri.tryParse(href ?? '');
        if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
          openResource(context, uri.toString());
        }
      },
      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
        p: body,
        pPadding: EdgeInsets.zero,
        blockSpacing: 12,
        listIndent: 22,
        listBullet: body?.copyWith(color: AppTheme.forest),
        listBulletPadding: const EdgeInsets.only(right: 7),
        strong: body?.copyWith(fontWeight: FontWeight.w700),
        h1: body?.copyWith(fontSize: 21, fontWeight: FontWeight.w700),
        h2: body?.copyWith(fontSize: 19, fontWeight: FontWeight.w700),
        h3: body?.copyWith(fontSize: 17, fontWeight: FontWeight.w700),
        h1Padding: const EdgeInsets.only(top: 8, bottom: 4),
        h2Padding: const EdgeInsets.only(top: 6, bottom: 4),
        h3Padding: const EdgeInsets.only(top: 4, bottom: 2),
        a: body?.copyWith(
          color: AppTheme.forest,
          decoration: TextDecoration.underline,
        ),
        blockquote: body?.copyWith(color: AppTheme.mutedInk),
        blockquotePadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 8,
        ),
        blockquoteDecoration: const BoxDecoration(
          color: AppTheme.mint,
          border: Border(left: BorderSide(color: AppTheme.green, width: 3)),
        ),
        code: body?.copyWith(
          fontFamily: 'monospace',
          fontSize: 13,
          backgroundColor: AppTheme.mint,
        ),
        codeblockDecoration: BoxDecoration(
          color: AppTheme.mint,
          borderRadius: BorderRadius.circular(10),
        ),
        codeblockPadding: const EdgeInsets.all(12),
      ),
    );
  }
}
