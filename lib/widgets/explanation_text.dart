import 'package:flutter/material.dart';

import '../core/app_colors.dart';

/// "📌 Qoida:" kabi belgi bilan boshlangan qator sarlavhasi.
final _label = RegExp(r'^\p{Extended_Pictographic}\uFE0F?\s*[^:*\n]{2,40}:', unicode: true);
final _inline = RegExp(r'\*\*(.+?)\*\*|\*([^*\n]+)\*|`([^`\n]+)`|\[([^\]\n]+)\]\([^)\n]+\)');

/// Matnni abzaslarga bo'ladi (orada bo'sh qator bo'lsa, yangi abzas).
List<String> explanationParagraphs(String text) => text
    .replaceAll('\r\n', '\n')
    .split(RegExp(r'\n\s*\n'))
    .map((part) => part.trim())
    .where((part) => part.isNotEmpty)
    .toList();

/// Bitta abzasni bo'laklarga ajratadi. Saytdagi belgilar ham tushuniladi:
/// **qalin**, *qiya*, `kod`, [havola](manzil), # sarlavha, - ro'yxat, > iqtibos.
List<TextSpan> explanationSpans(String paragraph, TextStyle strong) {
  final spans = <TextSpan>[];
  final lines = paragraph.split('\n');
  for (var i = 0; i < lines.length; i++) {
    var line = lines[i].trim();
    final heading = RegExp(r'^#{1,6}\s+').firstMatch(line);
    if (heading != null) {
      line = line.substring(heading.end);
    } else {
      line = line.replaceFirst(RegExp(r'^>\s?'), '').replaceFirst(RegExp(r'^[-*]\s+'), '• ');
    }

    final label = _label.firstMatch(line);
    if (label != null) {
      spans.add(TextSpan(text: label[0], style: strong));
      line = line.substring(label.end);
    }

    var last = 0;
    for (final match in _inline.allMatches(line)) {
      if (match.start > last) {
        spans.add(TextSpan(text: line.substring(last, match.start), style: heading != null ? strong : null));
      }
      spans.add(
        TextSpan(
          text: match[1] ?? match[2] ?? match[3] ?? match[4],
          style: match[1] != null || heading != null
              ? strong
              : match[2] != null
              ? const TextStyle(fontStyle: FontStyle.italic)
              : null,
        ),
      );
      last = match.end;
    }
    if (last < line.length) {
      spans.add(TextSpan(text: line.substring(last), style: heading != null ? strong : null));
    }
    if (i < lines.length - 1) spans.add(const TextSpan(text: '\n'));
  }
  return spans;
}

/// Matnli izohni o'qishga qulay ko'rinishda chiqaradi: sarlavhalar qalin, qolgan matn oddiy
/// va yumshoqroq rangda, abzaslar orasi ochiq.
class ExplanationText extends StatelessWidget {
  const ExplanationText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Mavzu almashganda qayta chizilsin.
    final style = TextStyle(
      fontSize: 16.5,
      fontWeight: FontWeight.w400,
      height: 1.65,
      color: Color.lerp(AppColors.text, AppColors.surface, 0.12),
    );
    final strong = TextStyle(fontWeight: FontWeight.w700, color: AppColors.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in explanationParagraphs(text))
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Text.rich(TextSpan(children: explanationSpans(paragraph, strong)), style: style),
          ),
      ],
    );
  }
}
