import 'hire_drill_motion.dart';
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
    duration: Motion.milestone,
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
      widget.child,
      if (!_done)
        IgnorePointer(
          child: ExcludeSemantics(
            child: AnimatedBuilder(
              animation: _motion,
              builder: (_, _) {
                final t = _motion.value;
                final title = const Interval(
                  0,
                  .44,
                  curve: Curves.easeOutCubic,
                ).transform(t);
                final exit = const Interval(
                  .45,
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
                            child: Transform.scale(
                              scale: .94 + .06 * title,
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
