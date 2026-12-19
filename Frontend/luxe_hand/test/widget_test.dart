import 'package:flutter_test/flutter_test.dart';
import 'package:luxe_hand/app/core/validation/yemeni_phone_validator.dart';

void main() {
  group('YemeniPhoneValidator', () {
    test('accepts a 9-digit local mobile number', () {
      expect(YemeniPhoneValidator.isValid('770030074'), isTrue);
    });

    test('rejects country codes, short values, and non-numeric values', () {
      expect(YemeniPhoneValidator.isValid('+967770030074'), isFalse);
      expect(YemeniPhoneValidator.isValid('77003007'), isFalse);
      expect(YemeniPhoneValidator.isValid('77A030074'), isFalse);
    });
  });
}
