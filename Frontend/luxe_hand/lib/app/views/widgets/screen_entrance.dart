import 'package:flutter/material.dart';

/// Drives a short, staggered entrance for a screen's content.
///
/// One controller per screen; [EntranceAnimation.at] returns lazy interval
/// animations, so no extra tickers or listeners are created per element.
class ScreenEntrance extends StatefulWidget {
  const ScreenEntrance({
    super.key,
    required this.builder,
    this.duration = const Duration(milliseconds: 480),
  });

  final Widget Function(BuildContext context, EntranceAnimation entrance) builder;
  final Duration duration;

  @override
  State<ScreenEntrance> createState() => _ScreenEntranceState();
}

class _ScreenEntranceState extends State<ScreenEntrance> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, EntranceAnimation(_controller));
}

/// Maps a screen's entrance progress to per-element interval animations.
class EntranceAnimation {
  const EntranceAnimation(this._parent);

  final Animation<double> _parent;

  /// A 0..1 animation that starts at [start] and spans [span] of the entrance.
  Animation<double> at(double start, {double span = .55}) {
    final begin = start.clamp(0.0, 0.9).toDouble();
    final end = (begin + span).clamp(begin + 0.05, 1.0).toDouble();
    return _parent.drive(CurveTween(curve: Interval(begin, end, curve: Curves.easeOutCubic)));
  }
}
