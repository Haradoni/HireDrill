import '../../app/hire_drill_motion.dart';
import 'calendar_stub.dart' if (dart.library.js_interop) 'calendar_web.dart';
import '../../app/hire_drill_surfaces.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import '../../app/hire_drill_type.dart';
import '../../data/onboarding_preferences.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'dart:math';

import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/practice_store.dart';
import '../../data/practice_sync.dart';
import '../../data/practice_progress.dart';
import '../../l10n/app_strings.dart';
import 'practice_labels.dart';
import 'rotation_figure.dart';

part 'practice_history.dart';
part 'practice_visuals.dart';
part 'practice_home.dart';
part 'profile_progress.dart';
part 'profile_editor.dart';

class PracticeCatalog extends StatefulWidget {
  const PracticeCatalog({
    super.key,
    required this.store,
    this.monotonicNow,
    this.preferences,
    this.settingsStore,
  });

  final PracticeStore store;
  final Duration Function()? monotonicNow;
  final OnboardingPreferences? preferences;
  final OnboardingStore? settingsStore;

  @override
  State<PracticeCatalog> createState() => _PracticeCatalogState();
}

String _description(AppStrings strings, PracticeKind kind) => switch (kind) {
  PracticeKind.numbers => strings.catalogDescription,
  PracticeKind.arithmetic => strings.arithmeticDescription,
  PracticeKind.letters => strings.letterDescription,
  PracticeKind.rotation => strings.rotationDescription,
  PracticeKind.characters => strings.characterDescription,
  PracticeKind.missing => 'Isi celah dalam deret.',
  PracticeKind.compare => 'Bandingkan nilai dua ekspresi.',
  PracticeKind.percent => 'Hitung bagian dari seratus.',
  PracticeKind.ratio => 'Temukan nilai yang sebanding.',
  PracticeKind.fraction => 'Jumlahkan dua pecahan.',
  PracticeKind.intruder => 'Cari angka di luar pola.',
  PracticeKind.syllogism => 'Tarik kesimpulan dari premis.',
  PracticeKind.deduction => 'Urutkan berdasarkan petunjuk.',
  PracticeKind.shapes => 'Lanjutkan urutan arah.',
  PracticeKind.analogy => 'Terapkan transformasi gambar.',
  PracticeKind.odd => 'Temukan kelompok yang berbeda.',
  PracticeKind.mirror => 'Cerminkan arah tiap panah.',
  PracticeKind.rapid => 'Jumlahkan digit berdekatan sebelum waktu habis.',
  PracticeKind.clerical => 'Temukan perbedaan dua kode.',
  PracticeKind.words => 'Pilih makna kata terdekat.',
};

class _PracticeCatalogState extends State<PracticeCatalog> {
  final _clock = Stopwatch()..start();
  Map<PracticeKind, int> _unlocked = {};
  late Future<void> _loading = _load();

  Future<void> _load() async {
    await widget.store.recoverInterrupted();
    _unlocked = await widget.store.unlockedLevels();
  }

  int _level(PracticeKind kind) => _unlocked[kind] ?? 1;

  bool _passed(PracticeKind kind, int level) {
    if (level < _level(kind) || _level(kind) == lastLevel) return false;
    _unlocked[kind] = min(lastLevel, level + 1);
    return level < lastLevel;
  }

  Duration _now() => widget.monotonicNow?.call() ?? _clock.elapsed;

  Future<void> _openTraining(PracticeKind kind) async {
    final latest = await widget.store.unlockedLevels();
    if (!mounted) return;
    _unlocked = latest;
    await Navigator.of(context).push<void>(
      drillRoute(
        builder: (_) => _Practice(
          kind: kind,
          store: widget.store,
          now: _now,
          level: 1,
          chooseDifficulty: true,
          onPassed: (level) => _passed(kind, level),
        ),
      ),
    );
    if (mounted) setState(() => _revision++);
  }

  int _revision = 0;

  @override
  Widget build(BuildContext context) {
    final syncRevision = PracticeSyncScope.of(context)?.notifier?.revision ?? 0;
    final strings = AppStrings.of(context)!;
    return FutureBuilder<void>(
      future: _loading,
      builder: (context, state) {
        if (state.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: _night,
            body: Center(child: CircularProgressIndicator(color: _lime)),
          );
        }
        if (state.hasError) {
          return Scaffold(
            body: _Page(
              children: [
                Text(strings.storageError),
                Tactile(
                  FilledButton(
                    onPressed: () => setState(() => _loading = _load()),
                    child: Text(strings.retry),
                  ),
                ),
              ],
            ),
          );
        }
        return _Home(
          store: widget.store,
          preferences: widget.preferences,
          settingsStore: widget.settingsStore,
          revision: _revision + syncRevision,
          onOpen: _openTraining,
          history: _PracticeHistory(
            key: ValueKey(syncRevision),
            store: widget.store,
            now: _now,
            onPassed: _passed,
            onRecommend: _openTraining,
            onClear: () => _unlocked = {},
          ),
        );
      },
    );
  }
}

class _Practice extends StatefulWidget {
  const _Practice({
    required this.kind,
    required this.level,
    required this.store,
    required this.now,
    required this.onPassed,
    this.reviewId,
    this.chooseDifficulty = false,
    this.restartTimed = false,
  });

  final PracticeKind kind;
  final int level;
  final PracticeStore store;
  final Duration Function() now;
  final bool Function(int) onPassed;
  final bool chooseDifficulty;
  final int? reviewId;
  final bool restartTimed;

  @override
  State<_Practice> createState() => _PracticeState();
}

class _PracticeState extends State<_Practice> {
  static const _levels = [1, 9, 17, 25];
  static const _names = ['Easy', 'Hard', 'Insane', 'Nightmare'];
  double _difficulty = 0;
  bool _draggingDifficulty = false;
  final _teasers = <int, PracticeQuestion>{};
  int get _level =>
      widget.chooseDifficulty ? _levels[_difficulty.round()] : widget.level;
  Session? _session;
  int? _id;
  final _random = Random.secure();
  late final AppLifecycleListener _lifecycle;
  Timer? _ticker;
  PracticeDeadline? _deadline;
  Duration? _started;
  PracticeMode _mode = PracticeMode.untimed;
  int _seconds = 0;
  bool _expired = false;
  bool _loading = true;
  bool _saving = false;
  Future<void> Function()? _retry;
  int? _selected;
  int? _feedback;
  bool _failed = false;
  bool _unlocked = false;
  bool _allowPop = false;
  bool _confirming = false;
  final _headingFocus = FocusNode();

  bool get _locked => _saving || _retry != null;
  bool get _reviewOnly => widget.reviewId != null;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _tick);
    _load();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _lifecycle.dispose();
    _headingFocus.dispose();
    super.dispose();
  }

  void _focusHeading() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _headingFocus.context != null)
        _headingFocus.requestFocus();
    });
  }

  Future<bool> _write(
    Future<void> Function() operation,
    Future<void> Function() retry,
  ) async {
    if (_saving) return false;
    setState(() {
      _saving = true;
      _retry = null;
    });
    try {
      await operation();
      return mounted;
    } on Exception {
      if (mounted) setState(() => _retry = retry);
      return false;
    } on StateError {
      if (mounted) setState(() => _retry = retry);
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _load() async {
    await _write(() async {
      if (widget.restartTimed || widget.chooseDifficulty) return;
      final id =
          widget.reviewId ?? await widget.store.draftId(widget.kind, _level);
      if (id == null) return;
      final session = await widget.store.read(id);
      if (!mounted) return;
      _id = id;
      _session = session;
    }, _load);
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _start(PracticeMode mode) async {
    final ok = await _write(() async {
      if (widget.chooseDifficulty &&
          _session == null &&
          mode == PracticeMode.untimed) {
        final draft = await widget.store.draftId(widget.kind, _level);
        if (draft != null) {
          final resumed = await widget.store.read(draft);
          if (!mounted) return;
          _id = draft;
          _session = resumed;
          _started = widget.now();
          return;
        }
      }
      final recent = await widget.store.recent(widget.kind);
      if (!mounted) return;
      final Session session;
      try {
        session = generateSession(
          widget.kind,
          seed: 1 + _random.nextInt(2147483646),
          level: _level,
          recent: recent,
        );
      } on GenerationExhausted {
        _session = null;
        _id = null;
        _failed = true;
        return;
      }
      final id = await widget.store.start(session, mode);
      if (!mounted) return;
      _id = id;
      _session = session;
      _mode = mode;
      _selected = null;
      _feedback = null;
      _unlocked = false;
      _expired = false;
      _failed = false;
      _started = widget.now();
      _deadline = mode == PracticeMode.timed
          ? PracticeDeadline(widget.now, timedPracticeDuration)
          : null;
      _seconds = timedPracticeDuration.inSeconds;
      if (_deadline != null) {
        _ticker?.cancel();
        _ticker = Timer.periodic(
          const Duration(milliseconds: 250),
          (_) => _tick(),
        );
      }
    }, () => _start(mode));
    if (ok) _focusHeading();
  }

  void _tick() {
    final session = _session;
    final deadline = _deadline;
    if (!mounted || session == null || deadline == null || session.completed)
      return;
    final seconds = (deadline.remaining.inMilliseconds + 999) ~/ 1000;
    if (seconds != _seconds) setState(() => _seconds = seconds);
    if (!deadline.expired || _locked) return;
    _expired = true;
    for (var i = session.position; i < session.questions.length; i++) {
      session.submit(i, null);
    }
    _ticker?.cancel();
    unawaited(_save(session));
  }

  void _submit(
    PracticeSession<PracticeQuestion> session,
    int ordinal,
    int? choice,
  ) {
    if (_locked || !identical(session, _session)) return;
    if (_deadline?.expired ?? false) {
      _tick();
      return;
    }
    if (!session.submit(ordinal, choice)) return;
    _selected = null;
    _feedback = _mode == PracticeMode.untimed ? ordinal : null;
    if (session.completed) _ticker?.cancel();
    unawaited(_save(session));
  }

  Future<void> _save(Session session) async {
    final elapsed = _mode == PracticeMode.timed
        ? timedPracticeDuration - _deadline!.remaining
        : _started == null
        ? Duration.zero
        : widget.now() - _started!;
    final ok = await _write(
      () => widget.store.save(_id!, session, elapsed),
      () => _save(session),
    );
    if (!ok) return;
    if (session.completed && session.score.passed) {
      setState(() => _unlocked = widget.onPassed(_level));
    }
    _tick();
    _focusHeading();
  }

  Future<void> _confirmExit(AppStrings strings) async {
    if (_confirming || _saving) return;
    _confirming = true;
    final leave = await glassDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.leaveTitle),
        content: Text(strings.leaveBody),
        actions: [
          Tactile(
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(strings.stay),
            ),
          ),
          Tactile(
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(strings.leave),
            ),
          ),
        ],
      ),
    );
    _confirming = false;
    if (!mounted ||
        leave != true ||
        (_session?.completed == true && _retry == null))
      return;
    _ticker?.cancel();
    await _abandon();
  }

  Future<void> _abandon() async {
    if (!await _write(() => widget.store.abandon(_id!), _abandon)) return;
    if (!mounted) return;
    if (widget.chooseDifficulty) {
      _returnToSetup();
      return;
    }
    setState(() => _allowPop = true);
    Navigator.of(context).pop();
  }

  void _returnToSetup() {
    _ticker?.cancel();
    setState(() {
      _session = null;
      _id = null;
      _deadline = null;
      _feedback = null;
      _mode = PracticeMode.untimed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final session = _session;
    final complete = session != null && session.completed && _feedback == null;
    final Widget content = switch (session) {
      _
          when _loading ||
              (_saving &&
                  (session == null ||
                      widget.kind != PracticeKind.rapid ||
                      session.completed)) =>
        const Center(child: CircularProgressIndicator()),
      _ when _retry != null => _Page(
        children: [
          Text(strings.storageError),
          Tactile(FilledButton(onPressed: _retry, child: Text(strings.retry))),
        ],
      ),
      null => _instructions(strings),
      final Session active when complete => _results(strings, active),
      final Session active => _question(
        strings,
        active,
        _feedback ?? active.position,
      ),
    };
    return PopScope<void>(
      canPop:
          _allowPop ||
          (!_saving &&
              (session == null || (session.completed && _retry == null))),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit(strings);
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 10,
            children: [
              _SubjectIcon(widget.kind, small: true),
              Flexible(child: Text(practiceTitle(strings, widget.kind))),
            ],
          ),
        ),
        body: content,
      ),
    );
  }

  Widget _instructions(AppStrings strings) {
    final rapid = widget.kind == PracticeKind.rapid;
    final selected = _difficulty.round();
    final colors = Theme.of(context).colorScheme;
    final teaser = _teasers.putIfAbsent(
      _level,
      () => widget.kind.title.isNotEmpty
          ? catalogExample(widget.kind, SeededRandom(31), _level)
          : generateSession(
              widget.kind,
              seed: 31,
              level: _level,
            ).questions.first,
    );
    return _Page(
      key: const ValueKey('setup'),
      children: [
        _Heading('Sekilas permainan', focus: _headingFocus),
        const SizedBox(height: 12),
        _itemPrompt(teaser),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final choice in teaser.choices.take(rapid ? 10 : 4))
              if (teaser is RotationQuestion)
                RotationFigure(mask: choice, size: 42)
              else
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Text(_choice(teaser, choice)),
                  ),
                ),
          ],
        ),
        const SizedBox(height: 14),
        ExpansionTile(
          expansionAnimationStyle: Motion.disclosure(context),
          shape: const RoundedRectangleBorder(),
          collapsedShape: const RoundedRectangleBorder(),
          tilePadding: EdgeInsets.zero,
          leading: const Icon(Icons.book_outlined, size: 20),
          title: const Text('Cara bermain'),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                rapid
                    ? 'Jumlahkan dua angka yang disorot. Ketuk angka satuannya untuk maju ke pasangan berikutnya.'
                    : '${_description(strings, widget.kind)} Pilih jawaban, lalu periksa atau lewati soal.',
                style: _body(context, 15),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
        if (widget.chooseDifficulty) ...[
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: colors.outlineVariant.withValues(alpha: .55),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pilih kesulitan',
                            style: Theme.of(context).textTheme.labelLarge
                                ?.copyWith(color: colors.onSurfaceVariant),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _names[selected],
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: -.8,
                                ),
                          ),
                        ],
                      ),
                    ),
                    ExcludeSemantics(
                      child: SizedBox.square(
                        dimension: 105,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: _difficulty / 3),
                          duration:
                              _draggingDifficulty ||
                                  MediaQuery.disableAnimationsOf(context)
                              ? Duration.zero
                              : Motion.feedback,
                          curve: Motion.out,
                          builder: (_, intensity, _) =>
                              _DifficultyPortrait(intensity: intensity),
                        ),
                      ),
                    ),
                  ],
                ),
                Divider(
                  height: 16,
                  thickness: .6,
                  color: colors.outlineVariant,
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 5,
                    inactiveTrackColor: colors.surfaceContainerHighest,
                    thumbColor: colors.onSurface,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 10,
                    ),
                  ),
                  child: Slider(
                    value: _difficulty,
                    max: 3,
                    activeColor: _difficultyColor(_difficulty / 3),
                    semanticFormatterCallback: (value) => _names[value.round()],
                    onChanged: (value) => setState(() => _difficulty = value),
                    onChangeStart: (_) =>
                        setState(() => _draggingDifficulty = true),
                    onChangeEnd: (value) => setState(() {
                      _draggingDifficulty = false;
                      _difficulty = value.roundToDouble();
                    }),
                  ),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Text('Easy'), Text('Nightmare')],
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        if (_failed)
          Semantics(liveRegion: true, child: Text(strings.generationError)),
        if (!widget.restartTimed && !rapid) ...[
          Tactile(
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.onSurface,
                foregroundColor: colors.surface,
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => _start(PracticeMode.untimed),
              child: Text(strings.start),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Tactile(
          OutlinedButton.icon(
            onPressed: () => _start(PracticeMode.timed),
            icon: const Icon(Icons.timer_outlined),
            label: Text(strings.startTimed),
          ),
        ),
      ],
    );
  }

  Widget _rapidQuestion(AppStrings strings, Session session, int ordinal) {
    final item = session.questions[ordinal];
    final time =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';
    return _Page(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                strings.progress(ordinal + 1, session.questions.length),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                strings.timeRemaining(time),
                style: _body(
                  context,
                  14,
                  bold: true,
                  color: _seconds <= 15
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const _Heading('Jumlahkan pasangan', compact: true),
        Text('Ketuk angka satuannya.', style: _body(context, 14)),
        const SizedBox(height: 12),
        _RapidBoard(session: session, ordinal: ordinal),
        const SizedBox(height: 12),
        for (final digits in [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
          [0],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 5),
            child: Row(
              spacing: 8,
              children: [
                for (final digit in digits)
                  Expanded(
                    child: Tactile(
                      OutlinedButton(
                        onPressed: _locked
                            ? null
                            : () => _submit(
                                session,
                                ordinal,
                                item.choices.indexWhere(
                                  (choice) => _choice(item, choice) == '$digit',
                                ),
                              ),
                        child: Text('$digit'),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Tactile(
          TextButton(
            onPressed: () => _submit(session, ordinal, null),
            child: Text(strings.skip),
          ),
        ),
      ],
    );
  }

  Widget _question(
    AppStrings strings,
    PracticeSession<PracticeQuestion> session,
    int ordinal,
  ) {
    final item = session.questions[ordinal];
    final checking = _feedback != null;
    if (widget.kind == PracticeKind.rapid && !checking) {
      return _rapidQuestion(strings, session, ordinal);
    }
    return _Page(
      key: ValueKey((session.seed, ordinal)),
      reveal: true,
      children: [
        Text(
          strings.progress(ordinal + 1, session.questions.length),
          style: _body(
            context,
            14,
            color: Theme.of(context).colorScheme.primary,
            bold: true,
          ),
        ),
        if (_mode == PracticeMode.timed)
          Text(
            strings.timeRemaining(
              '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}',
            ),
            style: _title(context, 22).copyWith(
              color: _seconds <= 15
                  ? Theme.of(context).colorScheme.error
                  : Theme.of(context).colorScheme.onSurface,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        const SizedBox(height: 8),
        ExcludeSemantics(
          child: MomentumBar(
            initial:
                (checking || _mode == PracticeMode.timed
                    ? max(0, session.position - 1)
                    : session.position) /
                session.questions.length,
            value: session.position / session.questions.length,
          ),
        ),
        const SizedBox(height: 24),
        _Heading(switch (item) {
          CatalogQuestion(:final kind) => kind.title,
          SequenceQuestion() => strings.prompt,
          LetterQuestion() => strings.letterPrompt,
          ArithmeticQuestion(:final target) =>
            target == null ? strings.arithmeticPrompt : strings.operandPrompt,
          RotationQuestion() => strings.rotationPrompt,
          CharacterQuestion(:final family) =>
            family == CharacterFamily.missing
                ? strings.characterMissingPrompt
                : strings.characterCountPrompt,
        }, focus: checking ? null : _headingFocus),
        _itemPrompt(item),
        const SizedBox(height: 24),
        if (checking) ...[
          Row(
            spacing: 12,
            children: [
              _AnswerMark(_answerState(session, ordinal), animate: true),
              Expanded(
                child: _Heading(
                  _status(strings, session, ordinal),
                  focus: _headingFocus,
                ),
              ),
            ],
          ),
          _Explanation(item),
          const SizedBox(height: 24),
          Tactile(
            FilledButton(
              onPressed: () {
                if (_feedback != ordinal) return;
                setState(() {
                  _feedback = null;
                  _selected = null;
                });
                _focusHeading();
              },
              child: Text(session.completed ? strings.finish : strings.next),
            ),
          ),
        ] else ...[
          for (var index = 0; index < item.choices.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Semantics(
                selected: _selected == index,
                child: Tactile(
                  OutlinedButton(
                    style: _selected == index
                        ? OutlinedButton.styleFrom(
                            backgroundColor: const Color(0x22669aff),
                            foregroundColor: Theme.of(
                              context,
                            ).colorScheme.primary,
                            side: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 1.5,
                            ),
                          )
                        : null,
                    onPressed: () => setState(() => _selected = index),
                    child: item is RotationQuestion
                        ? Row(
                            children: [
                              Expanded(
                                child: Text(strings.figureOption(index + 1)),
                              ),
                              const SizedBox(width: 12),
                              RotationFigure(
                                mask: item.choices[index],
                                size: 68,
                              ),
                            ],
                          )
                        : Row(
                            children: [
                              const SizedBox(width: 24),
                              Expanded(
                                child: Text(
                                  _choice(item, item.choices[index]),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              AnimatedScale(
                                scale: _selected == index ? 1 : .85,
                                duration: Motion.time(context, Motion.feedback),
                                curve: Motion.out,
                                child: AnimatedOpacity(
                                  opacity: _selected == index ? 1 : 0,
                                  duration: Motion.time(context, Motion.quick),
                                  curve: Motion.out,
                                  child: const Icon(
                                    Icons.check_circle_rounded,
                                    size: 24,
                                  ),
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
          Tactile(
            FilledButton(
              onPressed: _selected == null
                  ? null
                  : () => _submit(session, ordinal, _selected),
              child: Text(strings.check),
            ),
          ),
          Tactile(
            TextButton(
              onPressed: () => _submit(session, ordinal, null),
              child: Text(strings.skip),
            ),
          ),
        ],
      ],
    );
  }

  Widget _results(
    AppStrings strings,
    PracticeSession<PracticeQuestion> session,
  ) {
    final score = session.score;
    return _Page(
      key: ValueKey((session.seed, "results")),
      reveal: true,
      children: [
        _Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _Heading(strings.results, focus: _headingFocus),
              Text(
                strings.score(score.correct, score.total),
                style: Theme.of(context).textTheme.displaySmall,
              ),
              Text(strings.breakdown(score.incorrect, score.skipped)),
              const SizedBox(height: 16),
              MomentumBar(
                color: _unlocked ? _xpColor(context) : null,
                value: score.correct / score.total,
              ),
            ],
          ),
        ),
        if (!_reviewOnly) ...[
          const SizedBox(height: 12),
          Rise(order: 2, child: _XpReward(key: ValueKey(session.seed))),
        ],
        if (_unlocked)
          Rise(
            order: 3,
            child: Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                spacing: 8,
                children: [
                  Icon(
                    Icons.lock_open_rounded,
                    size: 21,
                    color: _xpColor(context),
                  ),
                  Expanded(
                    child: Text(
                      strings.nextUnlocked(_level + 1),
                      style: _body(
                        context,
                        15,
                        color: _xpColor(context),
                        bold: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 24),
        if (_expired) Text(strings.timeUp),
        if (!_reviewOnly) ...[
          Tactile(
            FilledButton(
              onPressed: () => _start(_mode),
              child: Text(strings.replay),
            ),
          ),
          const SizedBox(height: 16),
        ],
        Tactile(
          OutlinedButton(
            onPressed: widget.chooseDifficulty
                ? _returnToSetup
                : () => Navigator.pop(context),
            child: Text(
              _reviewOnly ? strings.backToHistory : strings.backToLevels,
            ),
          ),
        ),
        const SizedBox(height: 32),
        _Heading(strings.review, compact: true),
        for (var ordinal = 0; ordinal < session.questions.length; ordinal++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: HireDrillGlass(
              radius: 18,
              child: ExpansionTile(
                expansionAnimationStyle: Motion.disclosure(context),
                leading: _AnswerMark(_answerState(session, ordinal)),
                title: Text(
                  strings.progress(ordinal + 1, session.questions.length),
                ),
                subtitle: Text(_status(strings, session, ordinal)),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _itemPrompt(session.questions[ordinal]),
                  if (session.responses[ordinal] case final int index)
                    Text(
                      strings.yourAnswer(
                        _choice(
                          session.questions[ordinal],
                          session.questions[ordinal].choices[index],
                        ),
                      ),
                    ),
                  _Explanation(session.questions[ordinal]),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _status(
    AppStrings strings,
    PracticeSession<PracticeQuestion> session,
    int ordinal,
  ) {
    return switch (_answerState(session, ordinal)) {
      null => strings.skipped,
      true => strings.correct,
      false => strings.incorrect,
    };
  }

  bool? _answerState(PracticeSession<PracticeQuestion> session, int ordinal) {
    final choice = session.responses[ordinal];
    final item = session.questions[ordinal];
    return choice == null ? null : item.choices[choice] == item.answer;
  }
}

class _AnswerMark extends StatelessWidget {
  const _AnswerMark(this.correct, {this.animate = false});
  final bool? correct;
  final bool animate;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (icon, ink) = switch (correct) {
      true => (
        Icons.check_rounded,
        Theme.of(context).brightness == Brightness.dark
            ? const Color(0xff63e6ad)
            : const Color(0xff006441),
      ),
      false => (Icons.close_rounded, colors.error),
      null => (Icons.remove_rounded, colors.onSurfaceVariant),
    };
    final mark = DecoratedBox(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ink.withValues(alpha: .14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(7),
        child: Icon(icon, size: 20, color: ink),
      ),
    );
    if (!animate || MediaQuery.disableAnimationsOf(context)) return mark;
    return TweenAnimationBuilder<double>(
      duration: Motion.exit,
      tween: Tween(begin: 0, end: 1),
      curve: Motion.out,
      child: mark,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.rotate(
          angle: correct == true ? -.24 * (1 - t) : 0,
          child: Transform.scale(scale: .84 + .16 * t, child: child),
        ),
      ),
    );
  }
}

String _choice(PracticeQuestion item, int value) => switch (item) {
  CatalogQuestion(:final labels) => labels[value],
  LetterQuestion() => displayLetter(value),
  CharacterQuestion(family: CharacterFamily.missing) => String.fromCharCode(
    value,
  ),
  RotationQuestion() => (item.choices.indexOf(value) + 1).toString(),
  _ => value.toString(),
};

Widget _itemPrompt(PracticeQuestion item) => switch (item) {
  SequenceQuestion(:final terms) => _PromptStrip(
    terms: [for (final term in terms) term?.toString()],
    kind: PracticeKind.numbers,
  ),
  LetterQuestion(:final terms) => _PromptStrip(
    terms: [
      for (final term in terms) term == null ? null : displayLetter(term),
    ],
    kind: PracticeKind.letters,
  ),
  ArithmeticQuestion(:final prompt) => _PromptStrip(
    terms: [for (final token in prompt) token == '?' ? null : token],
    kind: PracticeKind.arithmetic,
  ),
  final CatalogQuestion question => _CatalogStimulus(question),
  final RotationQuestion question => _RotationPrompt(question),
  final CharacterQuestion question => _CharacterPrompt(question),
};

class _CatalogStimulus extends StatelessWidget {
  const _CatalogStimulus(this.item);
  final CatalogQuestion item;

  @override
  Widget build(BuildContext context) {
    final parts = item.prompt.split('\n');
    final rapid = item.kind == PracticeKind.rapid;
    final accent = _accent(context, item.kind);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(parts.first, style: _body(context, 18, bold: true)),
        if (parts.length > 1) ...[
          const SizedBox(height: 12),
          for (final line in parts.skip(1))
            Text(
              line,
              textAlign: TextAlign.center,
              style: _title(context, rapid ? 24 : 22).copyWith(
                color: rapid && line.startsWith('→') ? accent : null,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ],
    );
    return _Panel(
      child: MediaQuery.disableAnimationsOf(context)
          ? content
          : TweenAnimationBuilder<double>(
              key: ValueKey(item.fingerprint),
              tween: Tween(begin: 0, end: 1),
              duration: rapid ? Motion.quick : Motion.exit,
              curve: Motion.out,
              child: content,
              builder: (context, t, child) => Transform.translate(
                offset: Offset(0, (1 - t) * 6),
                child: child,
              ),
            ),
    );
  }
}

class _RotationPrompt extends StatelessWidget {
  const _RotationPrompt(this.item);
  final RotationQuestion item;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    String step(int turn) => turn == -1
        ? strings.turnCounterclockwise
        : strings.turnClockwise(turn * 90);
    final turns = item.turns;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RotationFigure(mask: item.shape, size: 112),
        const SizedBox(height: 8),
        Text(
          turns.length == 1
              ? step(turns.first)
              : strings.twoTurns(step(turns[0]), step(turns[1])),
        ),
      ],
    );
  }
}

class _CharacterPrompt extends StatelessWidget {
  const _CharacterPrompt(this.item);
  final CharacterQuestion item;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final missing = item.family == CharacterFamily.missing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(missing ? strings.characterReference : strings.characterTarget),
        const SizedBox(height: 4),
        _PromptStrip(
          terms: item.reference.split(''),
          kind: PracticeKind.characters,
        ),
        const SizedBox(height: 12),
        Text(strings.characterSample),
        const SizedBox(height: 4),
        _PromptStrip(
          terms: item.sample.split(''),
          kind: PracticeKind.characters,
        ),
      ],
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation(this.item);

  final PracticeQuestion item;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final rule = switch (item) {
      CatalogQuestion(:final reason) => reason,
      SequenceQuestion(:final family, :final ruleValue) => switch (family) {
        SequenceFamily.arithmetic => strings.arithmeticRule(ruleValue),
        SequenceFamily.geometric => strings.geometricRule(ruleValue),
        SequenceFamily.increasing => strings.increasingRule(ruleValue),
      },
      final LetterQuestion question => _letterRule(strings, question),
      ArithmeticQuestion(:final family) => switch (family) {
        ArithmeticFamily.precedence => strings.timesFirst,
        ArithmeticFamily.brackets => strings.bracketsFirst,
        ArithmeticFamily.missing => strings.replaceOperand,
        _ => null,
      },
      RotationQuestion() => strings.rotationRule,
      CharacterQuestion(:final family, :final reference, :final answer) =>
        family == CharacterFamily.missing
            ? strings.characterMissingRule(String.fromCharCode(answer))
            : strings.characterCountRule(reference, answer),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.answer(_choice(item, item.answer)),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (rule != null) ...[const SizedBox(height: 8), Text(rule)],
        if (item case ArithmeticQuestion(:final solution)) ...[
          const SizedBox(height: 12),
          _PromptStrip(terms: solution, kind: PracticeKind.arithmetic),
        ],
        if (item case RotationQuestion(:final answer)) ...[
          const SizedBox(height: 12),
          RotationFigure(mask: answer, size: 112),
        ],
      ],
    );
  }

  String _letterRule(AppStrings strings, LetterQuestion question) {
    final rule = question.rule;
    String step(int value) =>
        value > 0 ? strings.forwardSteps(value) : strings.backwardSteps(-value);
    return switch (question.family) {
      LetterFamily.forward ||
      LetterFamily.backward => strings.letterConstant(step(rule[0])),
      LetterFamily.alternating => strings.letterAlternate(
        step(rule[0]),
        step(rule[1]),
      ),
      LetterFamily.increasing => strings.letterIncreasing(rule[0]),
      LetterFamily.interleaved => strings.letterInterleaved(
        step(rule[0]),
        step(rule[1]),
      ),
    };
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text, {this.compact = false, this.focus});

  final String text;
  final bool compact;
  final FocusNode? focus;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    final heading = Semantics(
      header: true,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          text,
          style: compact ? typography.titleLarge : typography.headlineMedium,
        ),
      ),
    );
    return focus == null
        ? heading
        : Focus(
            focusNode: focus,
            skipTraversal: true,
            child: Semantics(liveRegion: true, child: heading),
          );
  }
}

class _PromptStrip extends StatelessWidget {
  const _PromptStrip({required this.terms, required this.kind});

  final List<String?> terms;
  final PracticeKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context)!;
    final missing = kind == PracticeKind.letters
        ? strings.missingLetter
        : strings.missing;
    const charcoal = Color(0xff18191c);
    const ivory = Color(0xfff3f1e8);
    const lime = Color(0xff84baff);
    return Semantics(
      label: terms
          .map(
            (term) => switch (term) {
              '+' => strings.plus,
              '−' => strings.minus,
              '×' => strings.times,
              '÷' => strings.divide,
              '=' => strings.equals,
              '(' => strings.openParenthesis,
              ')' => strings.closeParenthesis,
              _ => term ?? missing,
            },
          )
          .join(kind == PracticeKind.arithmetic ? ' ' : ', '),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: charcoal,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              for (final term in terms)
                Text(
                  term ?? '?',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: term == null ? lime : ivory,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Page extends StatelessWidget {
  const _Page({super.key, required this.children, this.reveal = false});
  final bool reveal;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final page = DecoratedBox(
      decoration: hireDrillPageDecoration,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
    return reveal ? Rise(child: page) : page;
  }
}
