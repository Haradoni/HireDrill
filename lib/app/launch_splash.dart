import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'hire_drill_type.dart';

class LaunchSplash extends StatefulWidget {
  const LaunchSplash({super.key, required this.child});
  final Widget child;

  @override
  State<LaunchSplash> createState() => _LaunchSplashState();
}

class _LaunchSplashState extends State<LaunchSplash>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1650),
  );
  bool _done = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations) {
        try {
          await _motion.forward().orCancel;
        } on TickerCanceled {
          return;
        }
      }
      if (mounted) setState(() => _done = true);
    });
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    textDirection: TextDirection.ltr,
    fit: StackFit.expand,
    children: [
      ExcludeSemantics(
        excluding: !_done,
        child: ExcludeFocus(excluding: !_done, child: widget.child),
      ),
      if (!_done)
        AbsorbPointer(
          child: Semantics(
            label: 'Membuka HireDrill',
            textDirection: TextDirection.ltr,
            child: AnimatedBuilder(
              animation: _motion,
              builder: (_, _) {
                final t = _motion.value;
                final title = const Interval(
                  .28,
                  .66,
                  curve: Curves.easeOutCubic,
                ).transform(t);
                final exit = const Interval(
                  .78,
                  1,
                  curve: Curves.easeInOut,
                ).transform(t);
                return Opacity(
                  opacity: 1 - exit,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        radius: .82,
                        colors: [Color(0xff192638), Color(0xff090a0c)],
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 132,
                            child: CustomPaint(
                              painter: _Orbit(t),
                              child: Center(
                                child: Image.asset(
                                  'assets/branding/logo-h.png',
                                  width: 76,
                                  height: 76,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                          Opacity(
                            opacity: title,
                            child: Transform.translate(
                              offset: Offset(0, 8 * (1 - title)),
                              child: Text(
                                'HireDrill',
                                textDirection: TextDirection.ltr,
                                style: HireDrillType.heading(
                                  fontSize: 26,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
    ],
  );
}

class _Orbit extends CustomPainter {
  const _Orbit(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final pulse = math.sin(math.pi * t);
    final radius =
        size.shortestSide * (.32 + .14 * Curves.easeOut.transform(t));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6
      ..color = const Color(0xff85baff).withValues(alpha: pulse * .75);
    for (var i = 0; i < 3; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        (i * 2 / 3 + t * .8) * math.pi,
        pulse * 1.35,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Orbit oldDelegate) => oldDelegate.t != t;
}
