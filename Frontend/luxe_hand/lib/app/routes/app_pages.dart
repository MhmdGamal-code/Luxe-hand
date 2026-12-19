import 'package:get/get.dart';

import '../views/admin/admin_view.dart';
import '../views/auth/forgot_password_view.dart';
import '../views/auth/login_view.dart';
import '../views/auth/register_view.dart';
import '../views/auth/reset_password_view.dart';
import '../views/auth/verify_email_view.dart';
import '../views/cart/cart_view.dart';
import '../views/cart/checkout_view.dart';
import '../views/home/home_view.dart';
import '../views/settings/settings_view.dart';
import '../views/splash_view.dart';
import 'app_transitions.dart';

class AppPages {
  AppPages._();

  static const initialRoute = '/splash';
  static const _screenTransition = ScreenRiseTransition();
  static const _screenTransitionDuration = Duration(milliseconds: 360);

  static final pages = <GetPage<dynamic>>[
    GetPage(name: '/splash', page: () => const SplashView()),
    GetPage(
      name: '/home',
      page: () => const HomeView(),
      customTransition: const HomeRevealTransition(),
      transitionDuration: const Duration(milliseconds: 480),
    ),
    GetPage(
      name: '/login',
      page: () => const LoginView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/register',
      page: () => const RegisterView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/verify-email',
      page: () => const VerifyEmailView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/forgot-password',
      page: () => const ForgotPasswordView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/reset-password',
      page: () => const ResetPasswordView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/cart',
      page: () => const CartView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/checkout',
      page: () => const CheckoutView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/settings',
      page: () => const SettingsView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
    GetPage(
      name: '/admin',
      page: () => const AdminView(),
      customTransition: _screenTransition,
      transitionDuration: _screenTransitionDuration,
    ),
  ];
}
