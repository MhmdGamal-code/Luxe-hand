import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Fade with a gentle scale, used when the home screen is revealed.
class HomeRevealTransition extends CustomTransition {
  const HomeRevealTransition();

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

/// Fade with a short upward rise, used for every pushed screen.
class ScreenRiseTransition extends CustomTransition {
  const ScreenRiseTransition();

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
      child: SlideTransition(
        position: curved.drive(Tween<Offset>(begin: const Offset(0, .05), end: Offset.zero)),
        child: child,
      ),
    );
  }
}
