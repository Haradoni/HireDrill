import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_strings.dart';

class RotationFigure extends StatelessWidget {
  const RotationFigure({super.key, required this.mask, required this.size});

  final int mask;
  final double size;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final palette = Theme.of(context).colorScheme;
    final occupied = [
      for (var i = 0; i < figureSide * figureSide; i++)
        if (mask & (1 << i) != 0)
          strings.figureCell(i ~/ figureSide + 1, i % figureSide + 1),
    ];
    return Semantics(
      image: true,
      label: strings.figureGrid(occupied.join('; ')),
      child: CustomPaint(
        size: Size.square(size),
        painter: _GridPainter(
          mask,
          palette.surface,
          palette.onSurface,
          palette.outline,
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  const _GridPainter(this.mask, this.background, this.foreground, this.outline);

  final int mask;
  final Color background;
  final Color foreground;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide / figureSide;
    final fill = Paint();
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = outline;
    for (var i = 0; i < figureSide * figureSide; i++) {
      final cell = Rect.fromLTWH(
        i % figureSide * side,
        i ~/ figureSide * side,
        side,
        side,
      );
      fill.color = mask & (1 << i) == 0 ? background : foreground;
      canvas.drawRect(cell, fill);
      canvas.drawRect(cell.deflate(0.5), line);
    }
  }

  @override
  bool shouldRepaint(_GridPainter oldDelegate) =>
      mask != oldDelegate.mask ||
      background != oldDelegate.background ||
      foreground != oldDelegate.foreground ||
      outline != oldDelegate.outline;
}
