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
    this.radius = SurfaceTokens.panelRadius,
    this.floating = false,
  });
  final Widget child;
  final double radius;
  final bool floating;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(radius);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final solid = MediaQuery.highContrastOf(context);
    final base = dark ? const Color(0xff191d25) : Colors.white;
    final panel = Material(type: MaterialType.transparency, child: child);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: corners,
        boxShadow: floating ? SurfaceTokens.raised : null,
      ),
      child: ClipRRect(
        borderRadius: corners,
        child: BackdropFilter(
          enabled: floating && !solid,
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: corners,
              color: base.withValues(alpha: floating && !solid ? .84 : 1),
              border: Border.all(
                color: theme.colorScheme.onSurface.withValues(
                  alpha: solid
                      ? .55
                      : dark
                      ? .105
                      : .085,
                ),
              ),
            ),
            child: panel,
          ),
        ),
      ),
    );
  }
}

abstract final class SurfaceTokens {
  static const raised = [
    BoxShadow(color: Color(0x20040813), offset: Offset(0, 10), blurRadius: 28),
    BoxShadow(color: Color(0x14040813), offset: Offset(0, 2), blurRadius: 5),
  ];
  static const actionRadius = 18.0;
  static const panelRadius = 24.0;
}
