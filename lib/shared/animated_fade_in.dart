import 'dart:async';
import 'package:flutter/material.dart';

/// A widget that fades in and slides up its child with a configurable delay.
/// Use [delay] to create staggered entrance animations.
class AnimatedFadeIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final double slideOffset;

  const AnimatedFadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 220),
    this.slideOffset = 8,
  });

  @override
  State<AnimatedFadeIn> createState() => _AnimatedFadeInState();
}

class _AnimatedFadeInState extends State<AnimatedFadeIn>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _opacity;
  late Animation<Offset> _slideAnimation;
  Timer? _delay;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slideAnimation = Tween<Offset>(
      begin: Offset(0, widget.slideOffset / 100),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A route already animates the entire page; do not fade its content twice.
    final route = ModalRoute.of(context);
    final routeAnimation = route?.animation;
    final routeIsTransitioning =
        route?.offstage == true ||
        (routeAnimation != null &&
            routeAnimation.status != AnimationStatus.completed);
    if (MediaQuery.disableAnimationsOf(context) || routeIsTransitioning) {
      _delay?.cancel();
      _controller.value = 1;
      _started = true;
    } else if (!_started) {
      _started = true;
      // Long lists should not make the customer wait for staggered entrances.
      _delay = Timer(
        Duration(milliseconds: widget.delay.inMilliseconds.clamp(0, 120)),
        () => _controller.forward(),
      );
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _slideAnimation, child: widget.child),
    );
  }
}
