import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../services/app_prefs.dart';

/// "Yuqoridagi barcha holatlar" kabi boshqa variantlarga ishora qiluvchi javob o'z joyida qoladi.
final RegExp _pointsAtList = RegExp(
  r'yuqorida|sanab o.?tilgan|barcha javoblar|hamma javoblar|'
  r'юқорида|санаб ўтилган|барча жавоблар|ҳамма жавоблар|'
  r'вышеперечисл|вышеуказан|перечисленн|все ответы',
  caseSensitive: false,
);

/// "1 va 2-javoblar" kabi variant raqamiga ishora bo'lsa, savol umuman aralashtirilmaydi.
final RegExp _pointsAtNumbers = RegExp(
  r'\d\s*(va|ва|и)\s*\d\s*-?\s*(javob|жавоб|ответ)|(javob|жавоб|ответ)\S*\s+\d\s*(va|ва|и)\s*\d',
  caseSensitive: false,
);

/// Ekrandagi har bir o'rinda qaysi variant (asl raqami bo'yicha) turishini qaytaradi.
List<int> shuffledOptionOrder(List<String> options, math.Random random) {
  final order = List<int>.generate(options.length, (index) => index);
  if (options.any(_pointsAtNumbers.hasMatch)) return order;
  final places = order.where((index) => !_pointsAtList.hasMatch(options[index])).toList();
  final shuffled = List<int>.of(places)..shuffle(random);
  for (var i = 0; i < places.length; i++) {
    order[places[i]] = shuffled[i];
  }
  return order;
}

/// Test sahifalari uchun. Javoblar asl raqami bilan saqlanadi, faqat ko'rsatish tartibi o'zgaradi.
/// Bitta urinish davomida tartib o'zgarmaydi; test qayta ochilganda yoki boshlanganda yangilanadi.
mixin OptionShuffle<T extends StatefulWidget> on State<T> {
  final math.Random _random = math.Random();
  Expando<List<int>> _orders = Expando<List<int>>();

  List<int> optionOrder(List<String> options) {
    if (!AppPrefs.shuffleOptions.value) {
      return List<int>.generate(options.length, (index) => index);
    }
    return _orders[options] ??= shuffledOptionOrder(options, _random);
  }

  void reshuffleOptions() => _orders = Expando<List<int>>();

  @override
  void initState() {
    super.initState();
    AppPrefs.shuffleOptions.addListener(_onShuffleChanged);
  }

  @override
  void dispose() {
    AppPrefs.shuffleOptions.removeListener(_onShuffleChanged);
    super.dispose();
  }

  void _onShuffleChanged() {
    if (!mounted) return;
    setState(reshuffleOptions);
  }
}
