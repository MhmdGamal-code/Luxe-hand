import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  // Matches the outer edge of app_icon.png so the icon blends into the screen.
  static const _splashInk = Color(0xFF181A14);
  static const _iconSize = 128.0;

  late final AnimationController _animation;
  late final AnimationController _exit;
  late final Animation<double> _iconOpacity;
  late final Animation<double> _iconScale;
  late final Animation<double> _textOpacity;
  late final Animation<Offset> _textSlide;
  late final Animation<double> _exitOpacity;
  late final Animation<double> _exitScale;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _iconOpacity = CurvedAnimation(parent: _animation, curve: const Interval(0, .55, curve: Curves.easeOutCubic));
    _iconScale = Tween<double>(begin: .92, end: 1).animate(
      CurvedAnimation(parent: _animation, curve: const Interval(0, .6, curve: Curves.easeOutCubic)),
    );
    _textOpacity = CurvedAnimation(parent: _animation, curve: const Interval(.3, .85, curve: Curves.easeOutCubic));
    _textSlide = Tween<Offset>(begin: const Offset(0, .25), end: Offset.zero).animate(
      CurvedAnimation(parent: _animation, curve: const Interval(.3, .9, curve: Curves.easeOutCubic)),
    );
    _exit = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
    _exitOpacity = ReverseAnimation(CurvedAnimation(parent: _exit, curve: Curves.easeInCubic));
    _exitScale = Tween<double>(begin: 1, end: 1.08).animate(
      CurvedAnimation(parent: _exit, curve: Curves.easeInCubic),
    );
    _animation.forward();
    _timer = Timer(const Duration(milliseconds: 1900), () {
      if (!mounted) return;
      _exit.forward();
      Get.offNamed('/home');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    _exit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: _splashInk,
      body: FadeTransition(
        opacity: _exitOpacity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final centerY = constraints.maxHeight / 2;
            return Stack(
              children: [
                Positioned(
                  top: centerY - _iconSize / 2,
                  left: 0,
                  right: 0,
                  child: Center(
                    child: ScaleTransition(
                      scale: _exitScale,
                      child: FadeTransition(
                        opacity: _iconOpacity,
                        child: ScaleTransition(
                          scale: _iconScale,
                          child: Image.asset(
                            'assets/icon/app_icon.png',
                            width: _iconSize,
                            height: _iconSize,
                            fit: BoxFit.cover,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: centerY + _iconSize / 2 + 28,
                  left: 24,
                  right: 24,
                  child: FadeTransition(
                    opacity: _textOpacity,
                    child: SlideTransition(
                      position: _textSlide,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Lux Hand',
                            style: textTheme.headlineMedium?.copyWith(
                              color: LuxColors.cream,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(width: 36, height: 1.5, color: LuxColors.gold.withValues(alpha: .7)),
                          const SizedBox(height: 14),
                          Text(
                            'صُنع بحبّ في اليمن',
                            style: textTheme.bodyMedium?.copyWith(color: LuxColors.stone),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 56,
                  child: FadeTransition(
                    opacity: _textOpacity,
                    child: const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 1.6, color: LuxColors.gold),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
