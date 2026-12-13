part of 'practice_catalog.dart';

class _PracticeHistory extends StatefulWidget {
  const _PracticeHistory({
    super.key,
    required this.store,
    required this.now,
    required this.onPassed,
    required this.onClear,
    required this.onRecommend,
  });

  final PracticeStore store;
  final Duration Function() now;
  final bool Function(PracticeKind, int) onPassed;
  final VoidCallback onClear;
  final Future<void> Function(PracticeKind) onRecommend;

  @override
  State<_PracticeHistory> createState() => _PracticeHistoryState();
}

class _PracticeHistoryState extends State<_PracticeHistory> {
  final _entries = <SessionEntry>[];
  bool _busy = false;
  bool _failed = false;
  bool _more = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool reset = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final entries = await widget.store.history(
        before: reset || _entries.isEmpty ? null : _entries.last.id,
      );
      if (!mounted) return;
      setState(() {
        if (reset) _entries.clear();
        _entries.addAll(entries);
        _more = entries.length == 30;
      });
    } on Exception {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _open(SessionEntry entry) async {
    final interrupted = entry.status == SessionStatus.interrupted;
    await Navigator.of(context).push<void>(
      drillRoute(
        builder: (_) => _Practice(
          kind: entry.kind,
          level: entry.level,
          store: widget.store,
          now: widget.now,
          onPassed: (level) => widget.onPassed(entry.kind, level),
          reviewId: interrupted ? null : entry.id,
          restartTimed: interrupted,
        ),
      ),
    );
    if (mounted) await _load(reset: true);
  }

  Future<void> _clear(AppStrings strings) async {
    if (_busy) return;
    final synced = PracticeSyncScope.of(context)?.notifier != null;
    final confirmed = await glassDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.clearHistory),
        content: Text(
          synced
              ? 'Riwayat, draf, dan XP di perangkat ini akan dihapus. Salinan sesi yang sama di akun akan dihapus saat sinkronisasi.'
              : strings.clearHistoryBody,
        ),
        actions: [
          Tactile(
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(strings.cancel),
            ),
          ),
          Tactile(
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.delete),
            ),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() => _busy = true);
    try {
      await widget.store.clear();
      widget.onClear();
      if (!mounted) return;
      setState(() {
        _entries.clear();
        _failed = false;
        _more = false;
      });
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(strings.storageError)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final date = MaterialLocalizations.of(context).formatShortDate;
    final scores = <PracticeKind, List<int>>{};
    for (final entry in _entries.take(30)) {
      if (entry.correct case final score?) {
        (scores[entry.kind] ??= []).add(score);
      }
    }
    final priorities = [
      for (final entry in scores.entries)
        (
          kind: entry.key,
          count: entry.value.length,
          mean: entry.value.reduce((a, b) => a + b) / entry.value.length,
        ),
    ]..sort((a, b) => a.mean.compareTo(b.mean));
    final recommendation = priorities.isEmpty || priorities.first.mean >= 8
        ? null
        : priorities.first;
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.history),
        backgroundColor: Colors.transparent,
      ),
      body: _Page(
        children: [
          if (_entries.isEmpty && !_busy && !_failed)
            _Panel(
              child: Column(
                spacing: 14,
                children: [
                  const Icon(Icons.history_rounded, color: _lime, size: 38),
                  Text(
                    strings.emptyHistory,
                    textAlign: TextAlign.center,
                    style: _body(context, 16),
                  ),
                ],
              ),
            ),
          if (recommendation != null) ...[
            const _Heading('Rekomendasi latihan', compact: true),
            const SizedBox(height: 10),
            _Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    practiceTitle(strings, recommendation.kind),
                    style: _title(context, 22),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rata-rata ${recommendation.mean.toStringAsFixed(1).replaceAll('.', ',')}/$practiceLength dari ${recommendation.count} sesi. Latih lagi untuk memperbaiki skor.',
                    style: _body(context, 14),
                  ),
                  const SizedBox(height: 12),
                  Tactile(
                    OutlinedButton.icon(
                      onPressed: _busy
                          ? null
                          : () async {
                              await widget.onRecommend(recommendation.kind);
                              if (mounted) await _load(reset: true);
                            },
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Latih lagi'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
          if (_entries.isNotEmpty) ...[
            const _Heading('Sesi latihan', compact: true),
            const SizedBox(height: 10),
          ],
          for (final entry in _entries) ...[
            HireDrillGlass(
              radius: 20,
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                leading: Icon(
                  entry.mode == PracticeMode.timed
                      ? Icons.timer_outlined
                      : Icons.check_circle_outline,
                  color: _accent(context, entry.kind),
                ),
                title: Text(
                  '${practiceTitle(strings, entry.kind)} · ${strings.level(entry.level)}',
                ),
                subtitle: Text(
                  [
                    date(entry.date),
                    entry.mode == PracticeMode.timed
                        ? strings.timedMode
                        : strings.untimedMode,
                    if (entry.correct == null) strings.interruptedSession,
                  ].join(' · '),
                ),
                trailing: entry.correct != null
                    ? Text(
                        '${entry.correct}/$practiceLength',
                        style: _title(context, 16),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _busy ? null : () => _open(entry),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_busy) const LinearProgressIndicator(),
          if (_failed) ...[
            Text(strings.storageError),
            Tactile(
              TextButton(
                onPressed: () => _load(reset: true),
                child: Text(strings.retry),
              ),
            ),
          ] else if (_more && !_busy)
            Tactile(
              TextButton(onPressed: _load, child: Text(strings.loadMore)),
            ),
          const SizedBox(height: 24),
          Tactile(
            OutlinedButton(
              onPressed: _busy ? null : () => _clear(strings),
              child: Text(strings.clearHistory),
            ),
          ),
        ],
      ),
    );
  }
}
