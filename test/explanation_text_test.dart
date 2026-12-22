import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:avto_test_mobil/widgets/explanation_text.dart';

void main() {
  const strong = TextStyle(fontWeight: FontWeight.w700);
  String plain(List<TextSpan> spans) => spans.map((span) => span.text).join();
  List<String> bold(List<TextSpan> spans) =>
      spans.where((span) => span.style == strong).map((span) => span.text!).toList();

  test('abzaslar bo‘sh qator bo‘yicha ajraladi', () {
    expect(explanationParagraphs('bir\nikki\r\n\r\nuch\n\n\n'), ['bir\nikki', 'uch']);
  });

  test('belgi bilan boshlangan sarlavha qalin chiqadi', () {
    final spans = explanationSpans('📌 Qoida: sariq chiroq.\nOddiy qator: davomi', strong);
    expect(plain(spans), '📌 Qoida: sariq chiroq.\nOddiy qator: davomi');
    expect(bold(spans), ['📌 Qoida:']);
  });

  test('yulduzcha va boshqa belgilar matnda ko‘rinmaydi', () {
    final spans = explanationSpans('## Sarlavha\n- **Muhim** so‘z va [havola](https://example.com)', strong);
    expect(plain(spans), 'Sarlavha\n• Muhim so‘z va havola');
    expect(bold(spans), ['Sarlavha', 'Muhim']);
  });
}
