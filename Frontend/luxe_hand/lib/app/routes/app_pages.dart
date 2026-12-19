import 'package:flutter/material.dart';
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

class AppPages {
  AppPages._();

  static const initialRoute = '/splash';
  static final pages = <GetPage<dynamic>>[
    GetPage(name: '/splash', page: () => const SplashView()),
    GetPage(
      name: '/home',
      page: () => const HomeView(),
      customTransition: const _HomeRevealTransition(),
      transitionDuration: const Duration(milliseconds: 480),
    ),
    GetPage(name: '/login', page: () => const LoginView()),
    GetPage(name: '/register', page: () => const RegisterView()),
    GetPage(name: '/verify-email', page: () => const VerifyEmailView()),
    GetPage(name: '/forgot-password', page: () => const ForgotPasswordView()),
    GetPage(name: '/reset-password', page: () => const ResetPasswordView()),
    GetPage(name: '/cart', page: () => const CartView()),
    GetPage(name: '/checkout', page: () => const CheckoutView()),
    GetPage(name: '/settings', page: () => const SettingsView()),
    GetPage(name: '/admin', page: () => const AdminView()),
  ];
}

class _HomeRevealTransition extends CustomTransition {
  const _HomeRevealTransition();

  @override
  Widget buildTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: curved.drive(Tween<double>(begin: 1.03, end: 1)),
        child: child,
      ),
    );
  }
}
