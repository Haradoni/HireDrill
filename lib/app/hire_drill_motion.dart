import 'dart:ui' show ImageFilter;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

abstract final class Motion {
  static const page = Cubic(.22, 1, .36, 1);
  static const stagger = Duration(milliseconds: 40);
  static const travel = 10.0;
  static const press = Duration(milliseconds: 75);
  static const quick = Duration(milliseconds: 150);
  static const feedback = Duration(milliseconds: 180);
  static const exit = Duration(milliseconds: 220);
  static const glide = Duration(milliseconds: 270);
  static const view = Duration(milliseconds: 310);
  static const milestone = Duration(milliseconds: 380);
  static const settle = Cubic(.32, .72, 0, 1);
  static const out = Curves.easeOutQuart;
  static final release = SpringDescription.withDurationAndBounce(
    duration: feedback,
    bounce: .08,
  );
  static AnimationStyle disclosure(BuildContext context) => AnimationStyle(
    duration: time(context, exit),
    reverseDuration: time(context, feedback),
    curve: out,
    reverseCurve: Curves.easeInQuart,
  );
  static Duration time(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

class Tactile extends StatefulWidget {
  const Tactile(this.child, {super.key});
  final Widget child;
  @override
  State<Tactile> createState() => _TactileState();
}

class _TactileState extends State<Tactile> with SingleTickerProviderStateMixin {
  late final scale = AnimationController.unbounded(vsync: this, value: 1);
  int? pointer;
  bool hover = false;

  void update() {
    final target = pointer != null
        ? .97
        : hover
        ? 1.008
        : 1.0;
    if (pointer != null) {
      scale.animateTo(target, duration: Motion.press, curve: Motion.out);
    } else {
      scale.animateWith(
        SpringSimulation(Motion.release, scale.value, target, scale.velocity),
      );
    }
  }

  void release(PointerEvent event) {
    if (event.pointer != pointer) return;
    pointer = null;
    update();
  }

  @override
  void dispose() {
    scale.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = widget.child;
    final disabled =
        MediaQuery.disableAnimationsOf(context) ||
        child is ButtonStyleButton && !child.enabled ||
        child is IconButton && child.onPressed == null;
    return MouseRegion(
      onEnter: (_) {
        hover = true;
        if (!disabled) update();
      },
      onExit: (_) {
        hover = false;
        if (!disabled) update();
      },
      child: Listener(
        onPointerDown: (event) {
          if (disabled || pointer != null || event.buttons != 1) return;
          pointer = event.pointer;
          if (scale.value == 1) scale.value = .988;
          update();
        },
        onPointerMove: (event) {
          if (pointer == event.pointer &&
              !(Offset.zero & context.size!).contains(event.localPosition)) {
            release(event);
          }
        },
        onPointerUp: release,
        onPointerCancel: release,
        child: ScaleTransition(
          scale: disabled ? const AlwaysStoppedAnimation(1.0) : scale,
          child: child,
        ),
      ),
    );
  }
}

class Rise extends StatelessWidget {
  const Rise({super.key, required this.child, this.order = 0});
  final Widget child;
  final int order;
  @override
  Widget build(BuildContext context) {
    final delay = Motion.stagger * order;
    final total = Motion.exit + delay;
    return TweenAnimationBuilder<double>(
      duration: Motion.time(context, total),
      tween: Tween(begin: 0, end: 1),
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: Motion.out,
      ),
      child: child,
      builder: (_, t, content) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, Motion.travel * (1 - t)),
          child: content,
        ),
      ),
    );
  }
}

class MomentumBar extends StatelessWidget {
  const MomentumBar({
    super.key,
    required this.value,
    this.color,
    this.height = 8,
    this.initial = 0,
  });
  final double value, height, initial;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final ink = color ?? Theme.of(context).colorScheme.primary;
    final radius = BorderRadius.circular(height / 2);
    return Semantics(
      value: '${(100 * value).round()}%',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: radius,
          child: ColoredBox(
            color: ink.withValues(alpha: .15),
            child: TweenAnimationBuilder<double>(
              duration: Motion.time(context, Motion.glide),
              curve: Motion.settle,
              tween: Tween(begin: initial, end: value),
              child: DecoratedBox(
                decoration: BoxDecoration(color: ink, borderRadius: radius),
              ),
              builder: (_, t, fill) => FractionalTranslation(
                translation: Offset(t - 1, 0),
                child: fill,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<T?> glassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  transitionDuration: Motion.time(context, Motion.view),
  pageBuilder: (context, _, _) => SafeArea(child: builder(context)),
  transitionBuilder: (context, animation, _, child) {
    return _RouteProgress(
      animation: animation,
      builder: (t) => FadeTransition(
        opacity: t,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!MediaQuery.highContrastOf(context))
              IgnorePointer(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: const SizedBox.expand(),
                ),
              ),
            ScaleTransition(
              scale: Tween(begin: .96, end: 1.0).animate(t),
              child: child,
            ),
          ],
        ),
      ),
    );
  },
);

// Keep a departing page alive only for its exit. Reversing direction reuses
// the same element and retargets from its current position and opacity.
class SideBySide extends StatefulWidget {
  const SideBySide({
    super.key,
    required this.index,
    required this.child,
    this.fill = false,
  });
  final int index;
  final Widget child;
  final bool fill;
  @override
  State<SideBySide> createState() => _SideBySideState();
}

class _SideBySideState extends State<SideBySide> {
  final departing = <int, Widget>{};
  int direction = 0;
  @override
  void didUpdateWidget(SideBySide old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    direction = (widget.index - old.index).sign;
    departing.remove(widget.index);
    departing[old.index] = old.child;
  }

  Widget layer(int index, Widget child) {
    final active = index == widget.index;
    final start = Offset(direction * Motion.travel, direction == 0 ? 1 : 0);
    final end = active
        ? const Offset(0, 1)
        : Offset((index - widget.index).sign * Motion.travel, 0);
    return Positioned(
      key: ValueKey(index),
      left: active ? null : 0,
      right: active ? null : 0,
      top: active ? null : 0,
      bottom: !active && widget.fill ? 0 : null,
      child: IgnorePointer(
        ignoring: !active,
        child: ExcludeFocus(
          excluding: !active,
          child: ExcludeSemantics(
            excluding: !active,
            child: TweenAnimationBuilder<Offset>(
              tween: Tween(begin: start, end: end),
              duration: active ? Motion.glide : Motion.quick,
              curve: Motion.page,
              onEnd: () {
                if (mounted && departing.containsKey(index))
                  setState(() => departing.remove(index));
              },
              builder: (_, position, content) => Transform.translate(
                offset: Offset(position.dx, 0),
                child: Opacity(
                  opacity: position.dy.clamp(0, 1),
                  child: content,
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) {
      departing.clear();
      direction = 0;
    }
    return ClipRect(
      child: Stack(
        fit: widget.fill ? StackFit.expand : StackFit.passthrough,
        children: [
          for (final entry in departing.entries) layer(entry.key, entry.value),
          layer(widget.index, widget.child),
        ],
      ),
    );
  }
}

class SlidingPill extends StatelessWidget {
  const SlidingPill({super.key, required this.index, required this.count});
  final int index, count;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: Align(
        alignment: Alignment.centerLeft,
        child: AnimatedSlide(
          duration: Motion.time(context, Motion.glide),
          curve: Motion.settle,
          offset: Offset(index.toDouble(), 0),
          child: FractionallySizedBox(
            widthFactor: 1 / count,
            heightFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: colors.primary.withValues(alpha: .24),
                ),
                color: colors.primary.withValues(alpha: .16),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Route<T> drillRoute<T>({required WidgetBuilder builder, bool sheet = false}) =>
    PageRouteBuilder<T>(
      transitionDuration: Motion.view,
      reverseTransitionDuration: Motion.exit,
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (context, animation, secondary, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        return _RouteProgress(
          animation: animation,
          builder: (progress) => FadeTransition(
            opacity: progress,
            child: SlideTransition(
              position: Tween(
                begin: sheet ? const Offset(0, .045) : const Offset(.05, 0),
                end: Offset.zero,
              ).animate(progress),
              child: child,
            ),
          ),
        );
      },
    );

// CurvedAnimation holds the current curve when a gesture reverses mid-flight.
class _RouteProgress extends StatefulWidget {
  const _RouteProgress({required this.animation, required this.builder});
  final Animation<double> animation;
  final Widget Function(Animation<double>) builder;
  @override
  State<_RouteProgress> createState() => _RouteProgressState();
}

class _RouteProgressState extends State<_RouteProgress> {
  late final progress = CurvedAnimation(
    parent: widget.animation,
    curve: Motion.page,
    reverseCurve: Motion.page.flipped,
  );
  @override
  void dispose() {
    progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(progress);
}

class TrackReveal extends StatelessWidget {
  const TrackReveal({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: 1),
    duration: Motion.time(context, Motion.milestone),
    curve: Motion.out,
    child: RepaintBoundary(child: child),
    builder: (_, t, content) =>
        ClipRect(clipper: _TrackClip(t), child: content),
  );
}

class _TrackClip extends CustomClipper<Rect> {
  const _TrackClip(this.fraction);
  final double fraction;
  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(0, 0, size.width * fraction, size.height);
  @override
  bool shouldReclip(_TrackClip old) => old.fraction != fraction;
}
