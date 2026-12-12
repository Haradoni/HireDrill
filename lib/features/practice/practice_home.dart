part of 'practice_catalog.dart';

const _night = Color(0xff090a0c);
const _lime = Color(0xff649cff);

class AppearanceChanged extends Notification {
  AppearanceChanged(this.light);
  final bool light;
}

Color _accent(BuildContext context, PracticeKind kind) => Color(
  (Theme.of(context).brightness == Brightness.dark
      ? const [0xffad99ff, 0xffff956f, 0xffff86bd, 0xff65c1ff, 0xff59ddae]
      : const [
          0xff6344ca,
          0xffb64220,
          0xffb12b73,
          0xff1560ab,
          0xff057453,
        ])[kind.index % 5],
);
TextStyle _title(BuildContext context, double size) => HireDrillType.heading(
  fontSize: size,
  height: 1.18,
  color: Theme.of(context).colorScheme.onSurface,
);

TextStyle _body(
  BuildContext context,
  double size, {
  Color? color,
  bool bold = false,
}) => HireDrillType.body(
  fontSize: size,
  height: 1.35,
  color: color ?? Theme.of(context).colorScheme.onSurfaceVariant,
  fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
);

class _Home extends StatefulWidget {
  const _Home({
    required this.store,
    required this.preferences,
    required this.settingsStore,
    required this.onOpen,
    required this.history,
    required this.revision,
  });
  final PracticeStore store;
  final OnboardingPreferences? preferences;
  final OnboardingStore? settingsStore;
  final ValueChanged<PracticeKind> onOpen;
  final Widget history;
  final int revision;

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;
  late OnboardingPreferences prefs =
      widget.preferences ?? OnboardingPreferences();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppearanceChanged(prefs.light).dispatch(context);
    });
  }

  void _select(int index) => setState(() => _tab = index);
  Future<void> _edit(bool profile) async {
    final result = await Navigator.of(context).push<OnboardingPreferences>(
      _glassRoute(
        builder: (_) => _Editor(
          initial: prefs,
          profile: profile,
          store: widget.settingsStore,
        ),
      ),
    );
    if (mounted && result != null) {
      setState(() => prefs = result);
      AppearanceChanged(result.light).dispatch(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    final scale = MediaQuery.textScalerOf(context).scale(12);
    final bottom = 90.0 + scale * 1.5;

    final topics = prefs.topics;
    final ordered = [
      ...PracticeKind.values.where(topics.contains),
      ...PracticeKind.values.where((k) => !topics.contains(k)),
    ];
    final theme = Theme.of(
      context,
    ).copyWith(scaffoldBackgroundColor: Colors.transparent);
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(0);
      },
      child: Theme(
        data: theme,
        child: Scaffold(
          backgroundColor: Theme.of(context).colorScheme.surface,
          body: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.32, -1),
                radius: 0.95,
                colors: [Color(0x1c688df8), Color(0x00688df8)],
              ),
            ),
            child: SafeArea(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Reveal(
                    key: ValueKey(_tab),
                    child: _tab == 1
                        ? Padding(
                            padding: EdgeInsets.only(bottom: bottom),
                            child: widget.history,
                          )
                        : SingleChildScrollView(
                            key: PageStorageKey(_tab),
                            padding: EdgeInsets.fromLTRB(18, 18, 18, bottom),
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 660,
                                ),
                                child: FocusTraversalGroup(
                                  policy: OrderedTraversalPolicy(),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          HireDrillGlass(
                                            radius: 999,
                                            child: ColoredBox(
                                              color: Colors.white,
                                              child: SizedBox.square(
                                                dimension: 46,
                                                child: Center(
                                                  child: Text(
                                                    prefs.name.characters.first
                                                        .toUpperCase(),
                                                    style: const TextStyle(
                                                      color: const Color(
                                                        0xff172337,
                                                      ),
                                                      fontSize: 21,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              s.homeGreeting(prefs.name),
                                              style: _title(context, 23),
                                            ),
                                          ),
                                          FocusTraversalOrder(
                                            order: const NumericFocusOrder(10),
                                            child: HireDrillGlass(
                                              radius: 999,
                                              child: IconButton(
                                                tooltip: s.homeSettings,
                                                onPressed: () => _edit(false),
                                                icon: Icon(
                                                  Icons.settings_outlined,
                                                  color: Theme.of(
                                                    context,
                                                  ).colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 22),
                                      if (_tab == 0) ...[
                                        if (prefs.reminder)
                                          _Reminder(
                                            prefs: prefs,
                                            store: widget.store,
                                            key: ValueKey((
                                              prefs,
                                              widget.revision,
                                            )),
                                          ),
                                        if (prefs.showStreak)
                                          _Streak(
                                            key: ValueKey(widget.revision),
                                            store: widget.store,
                                          ),
                                        const SizedBox(height: 26),
                                        Semantics(
                                          header: true,
                                          child: Text(
                                            s.catalog,
                                            style: _title(context, 24),
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        for (final group
                                            in ordered
                                                .map(
                                                  (k) =>
                                                      k.testId.split('.').first,
                                                )
                                                .toSet()) ...[
                                          Semantics(
                                            header: true,
                                            child: Text(switch (group) {
                                              'num' => 'Numerik',
                                              'fig' => 'Figural',
                                              'log' => 'Logika',
                                              'speed' =>
                                                'Kecepatan dan ketelitian',
                                              _ => 'Verbal',
                                            }, style: _title(context, 18)),
                                          ),
                                          const SizedBox(height: 10),
                                          LayoutBuilder(
                                            builder: (context, constraints) {
                                              final games = ordered
                                                  .where(
                                                    (k) => k.testId.startsWith(
                                                      '$group.',
                                                    ),
                                                  )
                                                  .toList();
                                              final single =
                                                  constraints.maxWidth < 280 ||
                                                  scale > 17;
                                              Widget tile(
                                                int i,
                                              ) => FocusTraversalOrder(
                                                order: NumericFocusOrder(
                                                  ordered
                                                      .indexOf(games[i])
                                                      .toDouble(),
                                                ),
                                                child: _TrainingTile(
                                                  kind: games[i],
                                                  compact: prefs.compact,
                                                  horizontal:
                                                      single ||
                                                      i == games.length - 1,
                                                  onTap: () {
                                                    if (prefs.haptics)
                                                      unawaited(
                                                        HapticFeedback.lightImpact(),
                                                      );
                                                    widget.onOpen(games[i]);
                                                  },
                                                ),
                                              );
                                              return Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                spacing: 12,
                                                children: [
                                                  for (
                                                    var i = 0;
                                                    i < games.length;
                                                    i += single ? 1 : 2
                                                  )
                                                    if (single ||
                                                        i + 1 == games.length)
                                                      tile(i)
                                                    else
                                                      IntrinsicHeight(
                                                        child: Row(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .stretch,
                                                          spacing: 12,
                                                          children: [
                                                            Expanded(
                                                              child: tile(i),
                                                            ),
                                                            Expanded(
                                                              child: tile(
                                                                i + 1,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                ],
                                              );
                                            },
                                          ),
                                          const SizedBox(height: 20),
                                        ],
                                      ] else ...[
                                        Text(
                                          s.homeProfile,
                                          style: _title(context, 26),
                                        ),
                                        const SizedBox(height: 12),
                                        FilledButton.icon(
                                          onPressed: () => _edit(true),
                                          icon: const Icon(Icons.edit_outlined),
                                          label: Text(s.editProfile),
                                        ),
                                        const SizedBox(height: 16),
                                        _ProfileProgress(
                                          key: ValueKey(widget.revision),
                                          store: widget.store,
                                        ),
                                        if (kIsWeb) ...[
                                          const SizedBox(height: 12),
                                          HireDrillGlass(
                                            child: ListTile(
                                              leading: const Icon(
                                                Icons.favorite_border_rounded,
                                              ),
                                              title: const Text(
                                                'Dukung HireDrill',
                                              ),
                                              trailing: const Icon(
                                                Icons.chevron_right_rounded,
                                              ),
                                              onTap: () =>
                                                  _showSupport(context),
                                            ),
                                          ),
                                        ],
                                        const PracticeSyncPanel(),
                                        const SizedBox(height: 12),
                                        Text(
                                          PracticeSyncScope.of(
                                                    context,
                                                  )?.notifier ==
                                                  null
                                              ? s.localOnly
                                              : 'Nama dan pengaturan profil tersimpan di perangkat ini.',
                                          style: _body(context, 13),
                                        ),
                                        const SizedBox(height: 18),
                                        HireDrillGlass(
                                          child: Padding(
                                            padding: const EdgeInsets.all(20),
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              spacing: 16,
                                              children: [
                                                for (final (label, value) in [
                                                  (
                                                    s.homeTarget,
                                                    switch (prefs.goal) {
                                                      RecruitmentGoal
                                                          .privateSector =>
                                                        s.onboardPrivate,
                                                      RecruitmentGoal.bumn =>
                                                        s.onboardBumn,
                                                      RecruitmentGoal.cpns =>
                                                        s.onboardCpns,
                                                      RecruitmentGoal.general =>
                                                        s.onboardGeneral,
                                                      null => s.homeUnset,
                                                    },
                                                  ),
                                                  (
                                                    s.homeMinutes,
                                                    prefs.dailyMinutes == null
                                                        ? s.homeUnset
                                                        : s.onboardDuration(
                                                            prefs.dailyMinutes!,
                                                          ),
                                                  ),
                                                  (
                                                    s.homeTopics,
                                                    topics.isEmpty
                                                        ? s.homeUnset
                                                        : topics
                                                              .map(
                                                                (k) =>
                                                                    practiceTitle(
                                                                      s,
                                                                      k,
                                                                    ),
                                                              )
                                                              .join(', '),
                                                  ),
                                                ])
                                                  Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    spacing: 4,
                                                    children: [
                                                      Text(
                                                        label,
                                                        style: _body(
                                                          context,
                                                          13,
                                                        ),
                                                      ),
                                                      Text(
                                                        value,
                                                        style: _title(
                                                          context,
                                                          17,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                  ),
                  Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 300),
                        child: HireDrillGlass(
                          radius: 999,
                          floating: true,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: AnimatedAlign(
                                    duration:
                                        MediaQuery.disableAnimationsOf(context)
                                        ? Duration.zero
                                        : const Duration(milliseconds: 360),
                                    curve: Curves.easeOutBack,
                                    alignment: Alignment(_tab - 1.0, 0),
                                    child: FractionallySizedBox(
                                      widthFactor: 1 / 3,
                                      heightFactor: 1,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: const Color(0x26ffffff),
                                          ),
                                          gradient: const LinearGradient(
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                            colors: [
                                              Color(0x22619aff),
                                              Color(0x24619aff),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Row(
                                  children: [
                                    for (final (i, label, icon) in [
                                      (
                                        0,
                                        s.homePractice,
                                        Icons.grid_view_rounded,
                                      ),
                                      (1, s.homeHistory, Icons.history_rounded),
                                      (
                                        2,
                                        s.homeProfile,
                                        Icons.person_outline_rounded,
                                      ),
                                    ])
                                      Expanded(
                                        child: Semantics(
                                          selected: _tab == i,
                                          button: true,
                                          label: label,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            onTap: () => _select(i),
                                            child: ExcludeSemantics(
                                              child: Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 6,
                                                    ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  spacing: 3,
                                                  children: [
                                                    Icon(
                                                      icon,
                                                      size: 20,
                                                      color: _tab == i
                                                          ? Theme.of(context)
                                                                .colorScheme
                                                                .primary
                                                          : Theme.of(context)
                                                                .colorScheme
                                                                .onSurface,
                                                    ),
                                                    if (scale <= 20)
                                                      FittedBox(
                                                        fit: BoxFit.scaleDown,
                                                        child: Text(
                                                          label,
                                                          style: _body(
                                                            context,
                                                            11,
                                                            color: _tab == i
                                                                ? Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .primary
                                                                : Theme.of(
                                                                        context,
                                                                      )
                                                                      .colorScheme
                                                                      .onSurface,
                                                            bold: true,
                                                          ),
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TrainingTile extends StatefulWidget {
  const _TrainingTile({
    required this.kind,
    required this.compact,
    required this.horizontal,
    required this.onTap,
  });
  final PracticeKind kind;
  final bool compact, horizontal;
  final VoidCallback onTap;
  @override
  State<_TrainingTile> createState() => _TrainingTileState();
}

class _TrainingTileState extends State<_TrainingTile> {
  bool pressed = false;
  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    final icon = Icon(
      switch (widget.kind) {
        PracticeKind.numbers => Icons.tag,
        PracticeKind.arithmetic => Icons.calculate_outlined,
        PracticeKind.letters => Icons.text_fields,
        PracticeKind.rotation => Icons.rotate_right_rounded,
        PracticeKind.characters => Icons.manage_search_rounded,
        PracticeKind.rapid => Icons.calculate_outlined,
        PracticeKind.words => Icons.menu_book_outlined,
        PracticeKind.missing => Icons.more_horiz,
        PracticeKind.compare => Icons.compare_arrows,
        PracticeKind.percent => Icons.percent,
        PracticeKind.ratio => Icons.balance,
        PracticeKind.fraction => Icons.pie_chart_outline,
        PracticeKind.intruder => Icons.filter_alt_outlined,
        PracticeKind.syllogism => Icons.account_tree_outlined,
        PracticeKind.deduction => Icons.sort,
        PracticeKind.shapes => Icons.category_outlined,
        PracticeKind.analogy => Icons.transform,
        PracticeKind.odd => Icons.find_in_page_outlined,
        PracticeKind.mirror => Icons.flip,
        PracticeKind.clerical => Icons.fact_check_outlined,
      },
      color: _accent(context, widget.kind),
      size: 29,
    );
    final label = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 5,
      children: [
        Text(practiceTitle(s, widget.kind), style: _title(context, 17)),
        if (!widget.compact)
          Text(_description(s, widget.kind), style: _body(context, 13)),
      ],
    );
    final arrow = Icon(
      Icons.arrow_forward_ios_rounded,
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      size: 15,
    );
    return AnimatedScale(
      scale: pressed ? .975 : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 120),
      child: HireDrillGlass(
        radius: 21,
        child: InkWell(
          onHighlightChanged: (value) => setState(() => pressed = value),
          onTap: () {
            widget.onTap();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: widget.horizontal
                ? Row(
                    spacing: 12,
                    children: [
                      icon,
                      Expanded(child: label),
                      arrow,
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 18,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [icon, arrow],
                      ),
                      label,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _Streak extends StatefulWidget {
  const _Streak({super.key, required this.store});
  final PracticeStore store;
  @override
  State<_Streak> createState() => _StreakState();
}

class _StreakState extends State<_Streak> {
  late Future<Set<DateTime>> days = _readDays();
  // UTC midnight keys represent local calendar dates, independent of DST.
  DateTime _day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
  Future<Set<DateTime>> _readDays() async {
    final result = <DateTime>{};
    int? before;
    while (mounted) {
      final page = await widget.store.history(before: before);
      for (final e in page) {
        if (e.status == SessionStatus.completed)
          result.add(_day(e.date.toLocal()));
      }
      if (page.length < 30) break;
      before = page.last.id;
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    return HireDrillGlass(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FutureBuilder<Set<DateTime>>(
          future: days,
          builder: (context, state) {
            if (state.hasError)
              return TextButton(
                onPressed: () => setState(() => days = _readDays()),
                child: Text(s.retry),
              );
            if (!state.hasData)
              return const SizedBox(
                height: 130,
                child: Center(child: CircularProgressIndicator()),
              );
            final dates = state.requireData;
            final today = _day(DateTime.now());
            DateTime ago(int n) => today.subtract(Duration(days: n));
            final start = dates.contains(today) ? 0 : 1;
            var count = 0;
            while (dates.contains(ago(start + count))) {
              count++;
            }
            final locale = MaterialLocalizations.of(context);
            Widget day(int n) {
              final date = ago(n);
              final done = dates.contains(date);
              return Expanded(
                child: Semantics(
                  label: locale.formatFullDate(date),
                  value: done ? s.homeDone : s.homeMissing,
                  child: ExcludeSemantics(
                    child: Column(
                      spacing: 6,
                      children: [
                        Text(
                          locale.narrowWeekdays[date.weekday % 7],
                          style: _body(
                            context,
                            12,
                            color: n == 0
                                ? Theme.of(context).colorScheme.primary
                                : Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        Container(
                          width: 29,
                          height: 29,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: done
                                ? Theme.of(context).colorScheme.primary
                                : const Color(0x10ffffff),
                            border: Border.all(
                              color: n == 0
                                  ? Theme.of(context).colorScheme.primary
                                  : const Color(0x18ffffff),
                            ),
                          ),
                          child: done
                              ? Icon(
                                  Icons.check_rounded,
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onPrimary,
                                  size: 18,
                                )
                              : FittedBox(
                                  child: Text(
                                    date.day.toString(),
                                    style: _body(
                                      context,
                                      12,
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xffef4444),
                      size: 23,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        s.homeStreak,
                        style: _body(
                          context,
                          14,
                          color: Theme.of(context).colorScheme.onSurface,
                          bold: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  children: [
                    Text(s.homeDays(count), style: _title(context, 34)),
                    Text(s.homeWeek, style: _body(context, 12)),
                  ],
                ),
                const SizedBox(height: 15),
                Row(children: [for (int n = 6; n >= 0; n--) day(n)]),
              ],
            );
          },
        ),
      ),
    );
  }
}

Future<void> _showSupport(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: const Text('Dukung HireDrill'),
    content: const Text(
      'Kalau HireDrill membantu latihanmu, kamu bisa mendukung pengembangan soal baru lewat Trakteer. Semua latihan tetap gratis.',
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
      FilledButton.icon(
        icon: const Icon(Icons.open_in_new_rounded),
        label: const Text('Buka Trakteer'),
        onPressed: () async {
          final opened = await launchUrl(
            Uri.parse('https://trakteer.id/haradoni/support'),
            webOnlyWindowName: '_blank',
          );
          if (context.mounted && !opened) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Trakteer belum bisa dibuka. Coba lagi.'),
              ),
            );
          }
        },
      ),
    ],
  ),
);
