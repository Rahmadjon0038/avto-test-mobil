import 'dart:math' as math;

import 'package:avto_test_mobil/utils/option_shuffle.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  List<int> order(List<String> options, int seed) => shuffledOptionOrder(options, math.Random(seed));

  test('har bir variant aynan bir marta chiqadi va tartib o‘zgaradi', () {
    const options = ['A', 'B', 'C', 'D'];
    final seen = <String>{};
    for (var seed = 0; seed < 50; seed++) {
      final result = order(options, seed);
      expect(result.toSet(), {0, 1, 2, 3});
      seen.add(result.join());
    }
    expect(seen.length, greaterThan(5));
  });

  test('"yuqoridagi barcha" variantlari o‘z joyida qoladi', () {
    for (final last in [
      'Yuqoridagi barcha holatlar',
      'Sanab o‘tilgan hamma harakatlarni bajarishi',
      'Юқоридаги барча ҳолатлар',
      'Все перечисленные действия',
    ]) {
      final options = ['A', 'B', 'C', last];
      for (var seed = 0; seed < 30; seed++) {
        expect(order(options, seed)[3], 3, reason: last);
      }
    }
  });

  test('variant raqamiga ishora qiluvchi savol aralashtirilmaydi', () {
    const options = ['A', 'B', '1 va 2-javoblar to‘g‘ri'];
    for (var seed = 0; seed < 20; seed++) {
      expect(order(options, seed), [0, 1, 2]);
    }
  });
}
