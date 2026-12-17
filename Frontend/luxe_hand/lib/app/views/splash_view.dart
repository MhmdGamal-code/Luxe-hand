import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_theme.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _animation;
  late final Animation<double> _opacity;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _opacity = CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic);
    _animation.forward();
    _timer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) Get.offAllNamed('/home');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: FadeTransition(
            opacity: _opacity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    border: Border.all(color: LuxColors.gold, width: 1.2),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Icon(Icons.spa_outlined, size: 34, color: LuxColors.gold),
                ),
                const SizedBox(height: 22),
                Text('Lux Hand', style: Theme.of(context).textTheme.headlineMedium?.copyWith(letterSpacing: 2, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text('صُنع بحبّ في اليمن', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: LuxColors.stone)),
              ],
            ),
          ),
        ),
      );
}
