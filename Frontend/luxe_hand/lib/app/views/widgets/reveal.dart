import 'package:flutter/material.dart';

/// Fades and lifts [child] into place as [animation] advances.
class Reveal extends StatelessWidget {
  const Reveal({
    super.key,
    required this.animation,
    required this.child,
    this.offset = 18,
    this.scaleFrom,
  });

  final Animation<double> animation;
  final Widget child;
  final double offset;
  final double? scaleFrom;

  @override
  Widget build(BuildContext context) {
    Widget result = FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(0, (1 - animation.value) * offset),
          child: child,
        ),
      ),
    );
    final from = scaleFrom;
    if (from != null) {
      result = AnimatedBuilder(
        animation: animation,
        child: result,
        builder: (context, child) => Transform.scale(
          scale: from + (1 - from) * animation.value,
          child: child,
        ),
      );
    }
    return result;
  }
}
