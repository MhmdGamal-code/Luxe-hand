import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/bindings/app_binding.dart';
import 'app/controllers/settings_controller.dart';
import 'app/data/services/session_store.dart';
import 'app/routes/app_pages.dart';
import 'app/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final preferences = await SharedPreferences.getInstance();
  Get.put(SettingsController(preferences), permanent: true);
  Get.put(
    SessionStore(const FlutterSecureStorage()),
    permanent: true,
  );
  runApp(const LuxHandApp());
}

class LuxHandApp extends StatelessWidget {
  const LuxHandApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = Get.find<SettingsController>();
    return Obx(
      () => GetMaterialApp(
        title: 'Lux Hand',
        debugShowCheckedModeBanner: false,
        theme: LuxTheme.light,
        darkTheme: LuxTheme.dark,
        themeMode: settings.isDark.value ? ThemeMode.dark : ThemeMode.light,
        initialBinding: AppBinding(),
        initialRoute: AppPages.initialRoute,
        getPages: AppPages.pages,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => Obx(
          () => Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(settings.fontScale.value),
              ),
              child: child ?? const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
  }
}
