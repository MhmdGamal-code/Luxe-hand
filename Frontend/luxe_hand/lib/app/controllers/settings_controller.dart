import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsController extends GetxController {
  SettingsController(this._preferences)
      : isDark = (_preferences.getBool('lux_hand_dark_theme') ?? true).obs,
        fontScale = (_preferences.getDouble('lux_hand_font_scale') ?? 1.0).obs;

  final SharedPreferences _preferences;
  final RxBool isDark;
  final RxDouble fontScale;

  Future<void> toggleTheme(bool value) async {
    isDark.value = value;
    await _preferences.setBool('lux_hand_dark_theme', value);
  }

  Future<void> changeFontScale(double delta) async {
    final next = (fontScale.value + delta).clamp(.9, 1.2).toDouble();
    fontScale.value = next;
    await _preferences.setDouble('lux_hand_font_scale', next);
  }
}
