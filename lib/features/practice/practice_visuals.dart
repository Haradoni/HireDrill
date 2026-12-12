part of 'practice_catalog.dart';

const _difficultyColors = [
  Color(0xff20b84b),
  Color(0xffffca08),
  Color(0xffef3038),
  Color(0xff9148ff),
];

Color _difficultyColor(double intensity) {
  final position = intensity * (_difficultyColors.length - 1);
  final lower = position.floor();
  final upper = min(lower + 1, _difficultyColors.length - 1);
  return Color.lerp(
    _difficultyColors[lower],
    _difficultyColors[upper],
    position - lower,
  )!;
}

class _DifficultyPortrait extends StatelessWidget {
  const _DifficultyPortrait({required this.intensity});

  final double intensity;

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(child: CustomPaint(painter: _DifficultyFace(intensity)));
}

class _DifficultyFace extends CustomPainter {
  const _DifficultyFace(this.intensity);

  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);
    final tone = _difficultyColor(intensity);
    final ink = Paint()..color = const Color(0xff101016);
    final paint = Paint()..color = tone;
    const center = Offset(54, 59);
    if (intensity > 0) {
      for (final side in [-1, 1]) {
        final horn = Path()
          ..moveTo(54 + side * 12, 38)
          ..quadraticBezierTo(
            54 + side * 22,
            33 - 16 * intensity,
            54 + side * (20 + 12 * intensity),
            34 - 27 * intensity,
          )
          ..quadraticBezierTo(54 + side * 33, 28, 54 + side * 26, 49)
          ..close();
        canvas.drawPath(horn, ink);
      }
    }
    canvas.drawCircle(center, 35, ink);
    canvas.drawCircle(center, 32, paint);

    final line = Paint()
      ..color = ink.color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    for (final side in [-1, 1]) {
      final x = 54.0 + side * 16;
      canvas.save();
      canvas.translate(x, 56);
      canvas.rotate(-side * intensity * .38);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset.zero,
          width: 15,
          height: 18 - 4 * intensity,
        ),
        ink,
      );
      canvas.drawCircle(
        const Offset(-2, -3),
        2.8,
        Paint()..color = Colors.white,
      );
      canvas.restore();
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x + side * 4, 67), width: 9, height: 4),
        Paint()..color = const Color(0x80ffadc1),
      );
      canvas.drawLine(
        Offset(x + side * 7, 42 - 7 * intensity),
        Offset(x - side * 6, 40 + 8 * intensity),
        line,
      );
    }
    canvas.drawPath(
      Path()
        ..moveTo(47, 70 + 5 * intensity)
        ..quadraticBezierTo(54, 83 - 17 * intensity, 61, 70 + 5 * intensity),
      line,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DifficultyFace oldDelegate) =>
      oldDelegate.intensity != intensity;
}

List<String> _markedDigits(PracticeQuestion item) {
  if (item is! CatalogQuestion) return const [];
  final lines = item.prompt.split('\n');
  final marked = lines
      .skip(1)
      .where((line) => line.startsWith('→'))
      .map((line) => line.substring(1).trim())
      .toList();
  if (marked.length == 2) return marked;
  final legacy = RegExp(r'baris (\d+) dan (\d+)').firstMatch(lines.first);
  if (legacy == null) return const [];
  return [
    for (var group = 1; group <= 2; group++)
      lines[int.parse(legacy[group]!)].trim(),
  ];
}

class _RapidBoard extends StatelessWidget {
  const _RapidBoard({required this.session, required this.ordinal});

  final Session session;
  final int ordinal;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final pair = _markedDigits(session.questions[ordinal]);
    if (pair.length != 2) return _itemPrompt(session.questions[ordinal]);
    final preceding = ordinal > 0
        ? _markedDigits(session.questions[ordinal - 1])
        : const <String>[];
    final following = ordinal + 1 < session.questions.length
        ? _markedDigits(session.questions[ordinal + 1])
        : const <String>[];
    final rows = [
      if (preceding.length == 2 && preceding.last == pair.first)
        preceding.first
      else
        '',
      ...pair,
      if (following.length == 2 && following.first == pair.last)
        following.last
      else
        '',
    ];
    return Semantics(
      label: 'Pasangan aktif ${pair.first} dan ${pair.last}',
      excludeSemantics: true,
      child: Column(
        children: [
          for (var row = 0; row < rows.length; row++)
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              constraints: const BoxConstraints(minHeight: 37),
              color: row == 1 || row == 2 ? colors.primaryContainer : null,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 26,
                    child: row == 1 || row == 2
                        ? Icon(
                            Icons.arrow_right_rounded,
                            size: 21,
                            color: colors.onPrimaryContainer,
                          )
                        : null,
                  ),
                  Text(
                    rows[row],
                    style: _title(context, row == 1 || row == 2 ? 33 : 20)
                        .copyWith(
                          color: row == 1 || row == 2
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                  const SizedBox(width: 26),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
