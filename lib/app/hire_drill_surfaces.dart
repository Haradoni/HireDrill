import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

const hireDrillPageDecoration = BoxDecoration(
  gradient: RadialGradient(
    center: Alignment.topRight,
    radius: 1,
    colors: [Color(0x18639dff), Color(0x00639dff)],
  ),
);

class HireDrillGlass extends StatelessWidget {
  const HireDrillGlass({
    required this.child,
    this.radius = 24,
    this.floating = false,
  });
  final Widget child;
  final double radius;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    return ClipRRect(
      borderRadius: corners,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: floating ? 26 : 16,
          sigmaY: floating ? 26 : 16,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: corners,
            border: Border.all(
              color: Theme.of(
                context,
              ).colorScheme.onSurface.withValues(alpha: .11),
            ),
            color: floating
                ? Theme.of(context).colorScheme.surface.withValues(alpha: .65)
                : null,
            gradient: floating
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0x38ffffff),
                      Color(0x12609aff),
                      Color(0x22ffffff),
                    ],
                  )
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      for (final alpha in [.075, .035])
                        Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: alpha),
                    ],
                  ),
          ),
          child: Material(type: MaterialType.transparency, child: child),
        ),
      ),
    );
  }
}
