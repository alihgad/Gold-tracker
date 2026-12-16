import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Shared motion tokens (UI-UX Pro Max: motion conveys meaning, entrance
/// slower than exit, reduced-motion renders the final state immediately).
const goldEnterDuration = Duration(milliseconds: 320);
const goldExitDuration = Duration(milliseconds: 200);
const goldMicroDuration = Duration(milliseconds: 180);
const goldCurve = Curves.easeOutCubic;
const goldEnterCurve = Curves.easeOutBack;

/// One-shot entrance: fade + rise + settle. Runs once per mount, never
/// loops (looping tweens would starve `pumpAndSettle` in widget tests and
/// distract on a finance screen). Skipped entirely when the platform asks
/// for reduced motion.
///
/// Implemented with a plain [AnimationController] — not Timer-based
/// helpers — so widget tests that only `pump()` finish with no pending
/// timers, and the delay is folded into the animation's interval.
class GoldEntrance extends StatefulWidget {
  const GoldEntrance({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.rise = 0.05,
  });

  final Widget child;
  final Duration delay;
  final double rise;

  @override
  State<GoldEntrance> createState() => _GoldEntranceState();
}

class _GoldEntranceState extends State<GoldEntrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.delay + goldEnterDuration,
  )..forward();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return widget.child;
    final totalMs = (widget.delay + goldEnterDuration).inMilliseconds;
    final begin = totalMs == 0 ? 0.0 : widget.delay.inMilliseconds / totalMs;
    final fade = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, 1, curve: goldCurve),
    );
    final settle = CurvedAnimation(
      parent: _controller,
      curve: Interval(begin, 1, curve: goldEnterCurve),
    );
    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, widget.rise),
          end: Offset.zero,
        ).animate(fade),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(settle),
          child: widget.child,
        ),
      ),
    );
  }
}

/// Immediate-final-state crossfade for values that change in place
/// (amounts after a quote refresh, screen titles). The incoming child is
/// present from the first frame, so finders and taps never wait on it.
class GoldValueSwitch extends StatelessWidget {
  const GoldValueSwitch({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final disabled = MediaQuery.disableAnimationsOf(context);
    return AnimatedSwitcher(
      duration: disabled ? Duration.zero : const Duration(milliseconds: 220),
      reverseDuration: disabled ? Duration.zero : goldExitDuration,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, current!],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.12),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: animation, curve: goldCurve)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}

/// Page transition for pushed routes: fade + gentle rise, enter slower
/// than exit, instant under reduced motion.
CustomTransitionPage<void> goldPage({
  required LocalKey key,
  required Widget child,
}) => CustomTransitionPage<void>(
  key: key,
  child: child,
  transitionDuration: goldEnterDuration,
  reverseTransitionDuration: goldExitDuration,
  transitionsBuilder: (context, animation, secondary, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(parent: animation, curve: goldCurve);
    final reverse = CurvedAnimation(parent: secondary, curve: goldCurve);
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0).animate(reverse),
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.035),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      ),
    );
  },
);
