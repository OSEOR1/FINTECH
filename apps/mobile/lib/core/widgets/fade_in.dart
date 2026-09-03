import 'package:flutter/material.dart';

/// Default motion timings for the app.
///
/// Kept short and low-travel on purpose: this is a wallet people open to
/// check a balance, so entrances should feel immediate, never staged.
class AppMotion {
  const AppMotion._();

  static const Duration fast = Duration(milliseconds: 180);
  static const Duration normal = Duration(milliseconds: 320);

  /// Gap between consecutive items in a staggered list.
  static const Duration stagger = Duration(milliseconds: 55);

  /// Longest an item is allowed to wait before appearing, so the tail of a
  /// long list never looks broken.
  static const Duration maxStagger = Duration(milliseconds: 330);

  static const Curve enter = Curves.easeOutCubic;
}

/// Fades a child in, optionally sliding it up a few pixels, once when it is
/// first built.
///
/// Deliberately a one-shot entrance rather than a rebuild-driven animation:
/// [AppState] notifies on every refresh, and re-running entrances on each
/// notification would make the whole screen flicker after every action.
class FadeIn extends StatefulWidget {
  const FadeIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = AppMotion.normal,
    this.offsetY = 12,
  });

  /// Not const: the delay is computed from [index] at construction time.
  FadeIn.staggered({
    Key? key,
    required Widget child,
    required int index,
    Duration duration = AppMotion.normal,
    double offsetY = 12,
  }) : this(
          key: key,
          delay: index <= 0
              ? Duration.zero
              : Duration(
                  milliseconds: (index * AppMotion.stagger.inMilliseconds)
                      .clamp(0, AppMotion.maxStagger.inMilliseconds),
                ),
          duration: duration,
          offsetY: offsetY,
          child: child,
        );

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// Pixels travelled upward while fading in. Pass 0 for a pure fade.
  final double offsetY;

  @override
  State<FadeIn> createState() => _FadeInState();
}

class _FadeInState extends State<FadeIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: AppMotion.enter);

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    if (widget.delay > Duration.zero) {
      await Future<void>.delayed(widget.delay);
      if (!mounted) return;
    }
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, child) {
        return Opacity(
          opacity: _curve.value,
          child: widget.offsetY == 0
              ? child
              : Transform.translate(offset: Offset(0, (1 - _curve.value) * widget.offsetY), child: child),
        );
      },
      child: widget.child,
    );
  }
}

/// Cross-fades between its children whenever [child] changes identity.
///
/// Used for values that update in place — a balance after a recharge, a
/// status pill after a payment — so the number changes without a hard cut.
class SoftSwitcher extends StatelessWidget {
  const SoftSwitcher({super.key, required this.child, this.duration = AppMotion.fast});

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: AppMotion.enter,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(sizeFactor: animation, axisAlignment: -1, child: child),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [...previous, if (current != null) current],
      ),
      child: child,
    );
  }
}
