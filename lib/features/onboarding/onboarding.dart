import '../../data/practice_sync.dart';
import '../../app/hire_drill_surfaces.dart';
import '../../app/hire_drill_type.dart';
import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/onboarding_preferences.dart';
import '../../l10n/app_strings.dart';
import '../practice/practice_labels.dart';

TextStyle _display(double size) =>
    HireDrillType.heading(fontSize: size, height: 1.15);

class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    required this.store,
    required this.theme,
    required this.catalog,
  });

  final OnboardingStore store;
  final ThemeData theme;
  final Widget Function(OnboardingPreferences) catalog;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  late Future<OnboardingPreferences?> _loading = widget.store.readOnboarding();
  OnboardingPreferences? _finished;

  Future<void> _finish(
    OnboardingPreferences preferences, {
    bool google = false,
  }) async {
    final scope = PracticeSyncScope.of(context);
    await widget.store.saveOnboarding(preferences);
    if (google && scope != null) await scope.signInWithGoogle();
    if (mounted) setState(() => _finished = preferences);
  }

  @override
  Widget build(BuildContext context) {
    if (_finished case final preferences?) return widget.catalog(preferences);
    return FutureBuilder<OnboardingPreferences?>(
      future: _loading,
      builder: (context, result) {
        if (result.data case final preferences?)
          return widget.catalog(preferences);
        final strings = AppStrings.of(context)!;
        return Theme(
          data: widget.theme,
          child: switch (result.connectionState) {
            ConnectionState.done when result.hasError => Scaffold(
              body: SafeArea(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(strings.storageError),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: () => setState(
                            () => _loading = widget.store.readOnboarding(),
                          ),
                          child: Text(strings.retry),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ConnectionState.done => _Onboarding(onFinish: _finish),
            _ => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          },
        );
      },
    );
  }
}

enum _Step { intro, goal, topics, minutes, profile }

class _Onboarding extends StatefulWidget {
  const _Onboarding({required this.onFinish});

  final Future<void> Function(OnboardingPreferences, {bool google}) onFinish;

  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  final _name = TextEditingController();
  final _scroll = ScrollController();
  _Step _step = _Step.intro;
  RecruitmentGoal? _goal;
  final _topics = <PracticeKind>{};
  int? _minutes;
  double _direction = 1;
  bool _saving = false;
  bool _saveFailed = false;

  bool get _canAdvance => switch (_step) {
    _Step.intro || _Step.profile => true,
    _Step.goal => _goal != null,
    _Step.topics => _topics.isNotEmpty,
    _Step.minutes => _minutes != null,
  };

  void _move(int delta) {
    final next = _step.index + delta;
    if (_saving || next < 0 || next >= _Step.values.length) return;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _direction = delta.toDouble();
      _step = _Step.values[next];
      _saveFailed = false;
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _finish({bool google = false}) async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _saveFailed = false;
    });
    try {
      await widget.onFinish(
        OnboardingPreferences(
          name: _name.text.trim().isEmpty ? 'Tamu' : _name.text.trim(),
          goal: _goal,
          topics: _topics,
          dailyMinutes: _minutes,
        ),
        google: google,
      );
    } catch (_) {
      if (mounted) setState(() => _saveFailed = true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return PopScope(
      canPop: _step == _Step.intro && !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _move(-1);
      },
      child: Scaffold(
        body: DecoratedBox(
          decoration: hireDrillPageDecoration,
          child: SafeArea(
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _header(strings),
                      const SizedBox(height: 12),
                      _progress(strings, colors, reducedMotion),
                      const SizedBox(height: 24),
                      _slide(strings, reducedMotion),
                      const SizedBox(height: 24),
                      _actions(strings, colors),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(AppStrings strings) => Row(
    children: [
      Image.asset(
        'assets/branding/logo-h.png',
        width: 32,
        height: 32,
        cacheWidth: 96,
        excludeFromSemantics: true,
      ),
      const SizedBox(width: 10),
      Expanded(child: Text('HireDrill', style: _display(18))),
      TextButton(
        onPressed: _saving ? null : _finish,
        child: Text(strings.onboardSkip),
      ),
    ],
  );

  Widget _progress(
    AppStrings strings,
    ColorScheme colors,
    bool reducedMotion,
  ) => Semantics(
    label: strings.onboardProgress(_step.index + 1, _Step.values.length),
    child: ExcludeSemantics(
      child: Row(
        spacing: 6,
        children: [
          for (final step in _Step.values)
            Expanded(
              child: AnimatedContainer(
                duration: reducedMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 180),
                height: 3,
                decoration: BoxDecoration(
                  color: step.index <= _step.index
                      ? colors.primary
                      : colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _slide(AppStrings strings, bool reducedMotion) => ClipRect(
    child: AnimatedSwitcher(
      duration: reducedMotion
          ? Duration.zero
          : const Duration(milliseconds: 250),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final child in previous)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: ExcludeSemantics(child: child)),
            ),
          if (current != null) current,
        ],
      ),
      transitionBuilder: (child, animation) {
        if (reducedMotion) return child;
        final incoming = child.key == ValueKey(_step);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: Offset(_direction * (incoming ? 0.07 : -0.04), 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: ValueKey(_step), child: _buildSlide(strings)),
    ),
  );

  Widget _actions(AppStrings strings, ColorScheme colors) {
    final last = _step == _Step.profile;
    final sync = PracticeSyncScope.of(context);
    final offerGoogle = last && sync != null && sync.notifier == null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        if (_saveFailed)
          Semantics(
            liveRegion: true,
            child: Text(
              last
                  ? 'Belum bisa melanjutkan. Coba lagi atau lanjut tanpa login.'
                  : strings.storageError,
              style: TextStyle(color: colors.error),
            ),
          ),
        if (offerGoogle)
          OutlinedButton(
            onPressed: _saving ? null : () => _finish(google: true),
            child: const Text('Masuk dengan Google'),
          ),
        FilledButton(
          onPressed: _saving || !_canAdvance
              ? null
              : (last ? _finish : () => _move(1)),
          child: Text(
            _saving
                ? strings.onboardSaving
                : (last
                      ? (offerGoogle
                            ? 'Lanjut tanpa login'
                            : strings.onboardStart)
                      : strings.onboardNext),
            textAlign: TextAlign.center,
          ),
        ),
        if (_step != _Step.intro)
          OutlinedButton(
            onPressed: _saving ? null : () => _move(-1),
            child: Text(strings.onboardBack, textAlign: TextAlign.center),
          ),
      ],
    );
  }

  Widget _buildSlide(AppStrings strings) => switch (_step) {
    _Step.intro => const _Introduction(),
    _Step.profile => _Survey(
      title: 'Mau dipanggil siapa?',
      description: PracticeSyncScope.of(context)?.notifier != null
          ? 'Progres latihan akan disinkronkan ke akunmu.'
          : PracticeSyncScope.of(context) != null
          ? 'Masuk dengan Google untuk menyinkronkan progres di HP dan web, atau lanjut sebagai tamu.'
          : 'Kamu bisa langsung latihan sebagai tamu di perangkat ini.',
      choices: [
        TextField(
          controller: _name,
          maxLength: 32,
          enabled: !_saving,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Nama panggilan (opsional)',
            border: OutlineInputBorder(),
          ),
        ),
      ],
    ),
    _Step.goal => _Survey(
      title: strings.onboardGoal,
      choices: [
        for (final goal in RecruitmentGoal.values)
          _Choice(
            label: switch (goal) {
              RecruitmentGoal.privateSector => strings.onboardPrivate,
              RecruitmentGoal.bumn => strings.onboardBumn,
              RecruitmentGoal.cpns => strings.onboardCpns,
              RecruitmentGoal.general => strings.onboardGeneral,
            },
            icon: switch (goal) {
              RecruitmentGoal.privateSector => Icons.business_center_outlined,
              RecruitmentGoal.bumn => Icons.apartment_outlined,
              RecruitmentGoal.cpns => Icons.account_balance_outlined,
              RecruitmentGoal.general => Icons.track_changes_outlined,
            },
            selected: _goal == goal,
            onPressed: _saving ? null : () => setState(() => _goal = goal),
          ),
      ],
    ),
    _Step.topics => _Survey(
      title: strings.onboardTopics,
      description: strings.onboardMultiple,
      choices: [
        for (final topic in PracticeKind.values)
          _Choice(
            label: practiceTitle(strings, topic),
            icon: _topicIcon(topic),
            selected: _topics.contains(topic),
            multiple: true,
            onPressed: _saving
                ? null
                : () => setState(() {
                    if (!_topics.remove(topic)) _topics.add(topic);
                  }),
          ),
      ],
    ),
    _Step.minutes => _Survey(
      title: strings.onboardMinutes,
      choices: [
        for (final minutes in [10, 20, 30])
          _Choice(
            label: strings.onboardDuration(minutes),
            icon: Icons.schedule,
            selected: _minutes == minutes,
            onPressed: _saving
                ? null
                : () => setState(() => _minutes = minutes),
          ),
      ],
    ),
  };
}

IconData _topicIcon(PracticeKind topic) => switch (topic) {
  PracticeKind.numbers => Icons.tag,
  PracticeKind.arithmetic => Icons.calculate_outlined,
  PracticeKind.letters => Icons.text_fields,
  PracticeKind.rotation => Icons.rotate_right,
  PracticeKind.characters => Icons.manage_search,
  PracticeKind.rapid => Icons.calculate_outlined,
  PracticeKind.words => Icons.menu_book_outlined,
  _ => Icons.extension_outlined,
};

class _Survey extends StatelessWidget {
  const _Survey({required this.title, this.description, required this.choices});

  final String title;
  final String? description;
  final List<Widget> choices;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(title),
      if (description case final text?) ...[
        const SizedBox(height: 8),
        Text(text, style: Theme.of(context).textTheme.bodyLarge),
      ],
      const SizedBox(height: 24),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: choices,
      ),
    ],
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onPressed,
    this.multiple = false,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final bool multiple;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      selected: selected,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          minimumSize: const Size(48, 56),
          side: BorderSide(
            color: selected ? colors.primary : colors.outlineVariant,
          ),
          backgroundColor: selected ? colors.surfaceContainerHighest : null,
          foregroundColor: colors.onSurface,
        ),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected ? colors.primary : colors.onSurfaceVariant,
            ),
            Expanded(child: Text(label)),
            Icon(
              multiple
                  ? (selected ? Icons.check_box : Icons.check_box_outline_blank)
                  : (selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
              size: 22,
              color: selected ? colors.primary : colors.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }
}

class _Introduction extends StatelessWidget {
  const _Introduction();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context)!;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Heading(strings.onboardTitle),
        const SizedBox(height: 8),
        Text(
          strings.onboardDescription,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 20),
        const _SequencePreview(),
      ],
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    liveRegion: true,
    child: Text(label, style: Theme.of(context).textTheme.headlineMedium),
  );
}

class _SequencePreview extends StatelessWidget {
  const _SequencePreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final strings = AppStrings.of(context)!;
    final colors = theme.colorScheme;
    return HireDrillGlass(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.onboardExample, style: theme.textTheme.labelLarge),
            const SizedBox(height: 20),
            Semantics(
              label: '2, 5, 8, 11, ${strings.missing}',
              excludeSemantics: true,
              child: Row(
                spacing: 6,
                children: [
                  for (final term in ['2', '5', '8', '11', '?'])
                    Expanded(
                      child: Container(
                        height: 54,
                        alignment: Alignment.center,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: term == '?'
                              ? colors.primary
                              : colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            term,
                            style: _display(26).copyWith(
                              color: term == '?'
                                  ? colors.onPrimary
                                  : colors.onSurface,

                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
