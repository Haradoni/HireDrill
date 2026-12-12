part of 'practice_catalog.dart';

class _ProfileProgress extends StatefulWidget {
  const _ProfileProgress({super.key, required this.store});

  final PracticeStore store;

  @override
  State<_ProfileProgress> createState() => _ProfileProgressState();
}

class _ProfileProgressState extends State<_ProfileProgress> {
  late DateTime _now = DateTime.now();
  late Future<PracticeProgress> _progress = widget.store.progress(_now);

  void _reload() => setState(() {
    _now = DateTime.now();
    _progress = widget.store.progress(_now);
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    return FutureBuilder<PracticeProgress>(
      future: _progress,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.storageError),
                TextButton(onPressed: _reload, child: Text(s.retry)),
              ],
            ),
          );
        }
        final progress = snapshot.data;
        if (progress == null) {
          return const _Panel(
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            _ProfileLevelCard(progress: progress),
            _WeeklyProgressCard(progress: progress, now: _now),
          ],
        );
      },
    );
  }
}

Color _xpColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? const Color(0xffffcc29)
    : const Color(0xff795800);

class _ProfileLevelCard extends StatelessWidget {
  const _ProfileLevelCard({required this.progress});

  final PracticeProgress progress;

  @override
  Widget build(BuildContext context) {
    final gold = _xpColor(context);
    final s = AppStrings.of(context)!;
    final label = s.profileLevelXp(
      progress.levelXp,
      xpPerProfileLevel,
      progress.level + 1,
    );
    final fraction = progress.levelXp / xpPerProfileLevel;
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Row(
            spacing: 14,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: gold.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: gold.withValues(alpha: .3)),
                ),
                child: SizedBox.square(
                  dimension: 52,
                  child: Icon(Icons.bolt_rounded, color: gold, size: 30),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        s.profileLevel(progress.level),
                        style: _body(context, 14, color: gold, bold: true),
                      ),
                    ),
                    Text(
                      s.profileTotalXp(progress.totalXp),
                      style: _title(context, 27).copyWith(color: gold),
                    ),
                  ],
                ),
              ),
            ],
          ),
          ExcludeSemantics(
            child: _ProgressMotion(
              duration: const Duration(milliseconds: 650),
              builder: (context, t) => LinearProgressIndicator(
                value: t * fraction,
                minHeight: 8,
                color: gold,
                backgroundColor: gold.withValues(alpha: .15),
              ),
            ),
          ),
          Text(label, style: _body(context, 13, color: gold)),
        ],
      ),
    );
  }
}

class _WeeklyProgressCard extends StatelessWidget {
  const _WeeklyProgressCard({required this.progress, required this.now});

  final PracticeProgress progress;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    final loc = MaterialLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final previousColor = colors.onSurfaceVariant.withValues(alpha: .76);
    final current = progress.thisWeek;
    final previous = progress.lastWeek;
    final peak = [...current, ...previous].reduce(max);
    final step = max(1, (peak / 2).ceil());
    final monday = DateTime(now.year, now.month, now.day - now.weekday + 1);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Semantics(
            header: true,
            child: Text(s.profileWeeklyProgress, style: _title(context, 21)),
          ),
          Column(
            spacing: 6,
            children: [
              for (final (label, values, color, solid) in [
                (s.profileThisWeek, current, colors.primary, true),
                (s.profileLastWeek, previous, previousColor, false),
              ])
                Row(
                  spacing: 8,
                  children: [
                    Container(
                      width: solid ? 8 : 11,
                      height: solid ? 8 : 2,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Expanded(child: Text(label, style: _body(context, 13))),
                    Expanded(
                      child: Text(
                        s.profileSessions(
                          values.fold(0, (sum, count) => sum + count),
                        ),
                        textAlign: TextAlign.end,
                        style: _body(context, 13, bold: true),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          Semantics(
            label: [
              for (var day = 0; day < 7; day++)
                s.profileWeekDaySummary(
                  loc.formatFullDate(
                    DateTime(monday.year, monday.month, monday.day + day),
                  ),
                  current[day],
                  previous[day],
                ),
            ].join(' '),
            child: ExcludeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 5,
                children: [
                  SizedBox(
                    height: 108,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        for (final count in [step * 2, step, 0])
                          Text(
                            loc.formatDecimal(count),
                            style: _body(context, 10),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      spacing: 4,
                      children: [
                        SizedBox(
                          height: 108,
                          child: RepaintBoundary(
                            child: _ProgressMotion(
                              duration: const Duration(milliseconds: 850),
                              builder: (context, t) => CustomPaint(
                                painter: _WeeklyLines(
                                  current: current,
                                  previous: previous,
                                  ceiling: step * 2,
                                  primary: colors.primary,
                                  secondary: previousColor,
                                  grid: colors.onSurface.withValues(alpha: .14),
                                  reveal: t,
                                  labelInset:
                                      MediaQuery.textScalerOf(
                                        context,
                                      ).scale(10) *
                                      .675,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (var day = 0; day < 7; day++)
                              Expanded(
                                child: Text(
                                  loc.narrowWeekdays[(day + 1) % 7],
                                  textAlign: TextAlign.center,
                                  style: _body(context, 11),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (peak == 0) Text(s.profileWeeklyEmpty, style: _body(context, 13)),
        ],
      ),
    );
  }
}

class _WeeklyLines extends CustomPainter {
  const _WeeklyLines({
    required this.current,
    required this.previous,
    required this.ceiling,
    required this.primary,
    required this.secondary,
    required this.grid,
    required this.reveal,
    required this.labelInset,
  });

  final List<int> current;
  final List<int> previous;
  final int ceiling;
  final Color primary;
  final Color secondary;
  final Color grid;
  final double reveal;
  final double labelInset;

  @override
  void paint(Canvas canvas, Size size) {
    final bottom = size.height - labelInset;
    final height = bottom - labelInset;
    for (final y in [labelInset, size.height / 2, bottom]) {
      canvas.drawLine(
        Offset(0, y),
        Offset(size.width, y),
        Paint()..color = grid,
      );
    }
    final spacing = size.width / 7;
    Offset point(int day, int count) =>
        Offset(spacing * (day + .5), bottom - height * count / ceiling);

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Path path(List<int> counts) {
      final start = point(0, counts.first);
      final curve = Path()..moveTo(start.dx, start.dy);
      for (var day = 1; day < counts.length; day++) {
        final end = point(day, counts[day]);
        curve.lineTo(end.dx, end.dy);
      }
      return curve;
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * reveal, size.height));
    final dashed = path(previous).computeMetrics().first;
    line
      ..color = secondary
      ..strokeWidth = 1.5;
    for (double distance = 0; distance < dashed.length; distance += 9) {
      canvas.drawPath(
        dashed.extractPath(distance, min(distance + 4, dashed.length)),
        line,
      );
    }
    line
      ..color = primary
      ..strokeWidth = 2.4;
    canvas.drawPath(path(current), line);
    for (var day = 0; day < current.length; day++) {
      canvas.drawCircle(
        point(day, current[day]),
        3.2,
        Paint()..color = primary,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WeeklyLines old) =>
      old.current != current ||
      old.previous != previous ||
      old.ceiling != ceiling ||
      old.primary != primary ||
      old.secondary != secondary ||
      old.grid != grid ||
      old.reveal != reveal ||
      old.labelInset != labelInset;
}

class _XpReward extends StatelessWidget {
  const _XpReward({super.key});

  @override
  Widget build(BuildContext context) {
    final color = _xpColor(context);
    final s = AppStrings.of(context)!;
    final reward = s.practiceEarnedXp(xpPerCompletion);
    return Semantics(
      liveRegion: true,
      child: _Panel(
        child: Row(
          spacing: 16,
          children: [
            SizedBox.square(
              dimension: 56,
              child: _ProgressMotion(
                duration: const Duration(milliseconds: 740),
                builder: (context, t) => Stack(
                  alignment: Alignment.center,
                  children: [
                    Transform.scale(
                      scale: .5 + .5 * t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: color.withValues(alpha: .6 * (1 - t)),
                            width: 2,
                          ),
                        ),
                        child: const SizedBox.expand(),
                      ),
                    ),
                    Transform.scale(
                      scale: .72 + .28 * t,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: .17),
                          shape: BoxShape.circle,
                        ),
                        child: SizedBox.square(
                          dimension: 44,
                          child: Icon(
                            Icons.bolt_rounded,
                            color: color,
                            size: 28,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
                children: [
                  Text(
                    reward,
                    style: _title(context, 25).copyWith(color: color),
                  ),
                  Text(s.practiceXpReward, style: _body(context, 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressMotion extends StatelessWidget {
  const _ProgressMotion({required this.duration, required this.builder});

  final Duration duration;
  final Widget Function(BuildContext, double) builder;

  @override
  Widget build(BuildContext context) => MediaQuery.disableAnimationsOf(context)
      ? builder(context, 1)
      : TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: duration,
          curve: Curves.easeOutQuart,
          builder: (context, value, _) => builder(context, value),
        );
}
