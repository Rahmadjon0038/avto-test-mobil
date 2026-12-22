import 'package:flutter_test/flutter_test.dart';
import 'package:avto_test_mobil/utils/uz_phone.dart';

void main() {
  test('operator 99 8.. raqamlari kesilmaydi', () {
    expect(normalizeUzPhoneDigits('99 812 34 56'), '998123456');
    expect(formatUzPhoneDigits('998'), '99 8');
  });

  test('+998 bilan yopishtirilgan raqam qisqaradi', () {
    expect(normalizeUzPhoneDigits('+998 90 123 45 67'), '901234567');
    expect(normalizeUzPhoneDigits('998998123456'), '998123456');
  });
}
