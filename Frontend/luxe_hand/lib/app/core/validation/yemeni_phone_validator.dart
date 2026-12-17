class YemeniPhoneValidator {
  YemeniPhoneValidator._();

  static final RegExp _pattern = RegExp(r'^7\d{8}$');

  static bool isValid(String value) => _pattern.hasMatch(value.trim());
}
