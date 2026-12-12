part of 'practice_catalog.dart';

Route<T> _glassRoute<T>({required WidgetBuilder builder}) =>
    PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 310),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, _, _) => builder(context),
      transitionsBuilder: (context, animation, _, child) {
        if (MediaQuery.disableAnimationsOf(context)) return child;
        final t = animation.drive(CurveTween(curve: Curves.easeOutCubic));
        return FadeTransition(
          opacity: t,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(.08, 0),
              end: Offset.zero,
            ).animate(t),
            child: child,
          ),
        );
      },
    );

class _Reveal extends StatelessWidget {
  const _Reveal({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 270),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (_, t, content) => Transform.translate(
        offset: Offset(0, 12 * (1 - t)),
        child: Transform.scale(scale: .98 + .02 * t, child: content),
      ),
    );
  }
}

class _Panel extends StatelessWidget {
  const _Panel({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => HireDrillGlass(
    child: Padding(padding: const EdgeInsets.all(20), child: child),
  );
}

class _Editor extends StatefulWidget {
  const _Editor({
    required this.initial,
    required this.profile,
    required this.store,
  });
  final OnboardingPreferences initial;
  final bool profile;
  final OnboardingStore? store;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final name = TextEditingController(text: widget.initial.name);
  late final topics = {...widget.initial.topics};
  late RecruitmentGoal? goal = widget.initial.goal;
  late int? minutes = widget.initial.dailyMinutes;
  late bool compact = widget.initial.compact,
      haptics = widget.initial.haptics,
      streak = widget.initial.showStreak;
  late bool light = widget.initial.light,
      reminder = widget.initial.reminder,
      smart = widget.initial.smart;
  late int minute = widget.initial.minute;
  TimeOfDay get time => TimeOfDay(hour: minute ~/ 60, minute: minute % 60);
  bool saving = false, failed = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving || name.text.trim().isEmpty) return;
    setState(() {
      saving = true;
      failed = false;
    });
    final next = OnboardingPreferences(
      light: light,
      reminder: reminder,
      smart: smart,
      minute: minute,
      name: name.text.trim(),
      topics: topics,
      goal: goal,
      dailyMinutes: minutes,
      compact: compact,
      haptics: haptics,
      showStreak: streak,
    );
    try {
      await widget.store?.saveOnboarding(next);
      if (mounted) Navigator.pop(context, next);
    } catch (_) {
      if (mounted)
        setState(() {
          saving = false;
          failed = true;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context)!;
    Widget toggle(String label, bool value, ValueChanged<bool> change) =>
        SwitchListTile(
          title: Text(label),
          value: value,
          onChanged: (v) => setState(() => change(v)),
        );
    return PopScope(
      canPop: !saving,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.profile ? s.editProfile : s.homeSettings),
          automaticallyImplyLeading: !saving,
        ),
        body: AbsorbPointer(
          absorbing: saving,
          child: _Page(
            children: [
              if (!widget.profile) ...[
                _Heading(s.appearance, compact: true),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(s.darkMode),
                      icon: const Icon(Icons.dark_mode_outlined),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(s.lightMode),
                      icon: const Icon(Icons.light_mode_outlined),
                    ),
                  ],
                  selected: {light},
                  onSelectionChanged: (v) => setState(() => light = v.single),
                ),
                const SizedBox(height: 16),
              ],
              if (widget.profile) ...[
                TextField(
                  controller: name,
                  maxLength: 30,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: s.displayName,
                    filled: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
                _Heading(s.homeTarget, compact: true),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final g in RecruitmentGoal.values)
                      ChoiceChip(
                        label: Text(switch (g) {
                          RecruitmentGoal.privateSector => s.onboardPrivate,
                          RecruitmentGoal.bumn => s.onboardBumn,
                          RecruitmentGoal.cpns => s.onboardCpns,
                          RecruitmentGoal.general => s.onboardGeneral,
                        }),
                        selected: goal == g,
                        onSelected: (v) => setState(() => goal = v ? g : null),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _Heading(s.homeTopics, compact: true),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final k in PracticeKind.values)
                      FilterChip(
                        label: Text(practiceTitle(s, k)),
                        selected: topics.contains(k),
                        onSelected: (v) => setState(() {
                          if (v) {
                            topics.add(k);
                          } else {
                            topics.remove(k);
                          }
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 22),
                _Heading(s.homeMinutes, compact: true),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final m in [10, 20, 30])
                      ChoiceChip(
                        label: Text(s.onboardDuration(m)),
                        selected: minutes == m,
                        onSelected: (v) =>
                            setState(() => minutes = v ? m : null),
                      ),
                  ],
                ),
              ] else ...[
                HireDrillGlass(
                  child: Column(
                    children: [
                      toggle(s.compactCards, compact, (v) => compact = v),
                      toggle(s.showStreak, streak, (v) => streak = v),
                      toggle(s.touchFeedback, haptics, (v) => haptics = v),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                HireDrillGlass(
                  child: Column(
                    children: [
                      ExpansionTile(
                        leading: const Icon(Icons.person_outline),
                        title: Text(s.accountPrefs),
                        children: [
                          ListTile(
                            title: Text(name.text),
                            subtitle: Text(s.editProfile),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () async {
                              final edited = await Navigator.of(context)
                                  .push<OnboardingPreferences>(
                                    _glassRoute(
                                      builder: (_) => _Editor(
                                        profile: true,
                                        store: null,
                                        initial: OnboardingPreferences(
                                          name: name.text,
                                          goal: goal,
                                          topics: topics,
                                          dailyMinutes: minutes,
                                        ),
                                      ),
                                    ),
                                  );
                              if (mounted && edited != null)
                                setState(() {
                                  name.text = edited.name;
                                  goal = edited.goal;
                                  minutes = edited.dailyMinutes;
                                  topics
                                    ..clear()
                                    ..addAll(edited.topics);
                                });
                            },
                          ),
                        ],
                      ),
                      ExpansionTile(
                        leading: const Icon(Icons.notifications_outlined),
                        title: Text(s.reminders),
                        children: [
                          toggle(
                            s.dailyReminder,
                            reminder,
                            (v) => reminder = v,
                          ),
                          ListTile(
                            title: Text(s.reminderTime),
                            trailing: Text(time.format(context)),
                            onTap: () async {
                              final picked = await showTimePicker(
                                context: context,
                                initialTime: time,
                              );
                              if (mounted && picked != null)
                                setState(
                                  () =>
                                      minute = picked.hour * 60 + picked.minute,
                                );
                            },
                          ),
                          if (reminder)
                            toggle(s.smartReminder, smart, (v) => smart = v),
                          if (calendarAvailable)
                            ListTile(
                              title: Text(s.calendar),
                              subtitle: Text(s.calendarInfo),
                              onTap: () =>
                                  downloadCalendar(minute, minutes ?? 10),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _Heading(s.support, compact: true),
                HireDrillGlass(
                  child: Column(
                    children: [
                      ExpansionTile(
                        title: Text(s.help),
                        children: [ListTile(title: Text(s.unlockRule))],
                      ),
                      ExpansionTile(
                        title: Text(s.privacy),
                        children: [
                          ListTile(
                            title: Text(
                              PracticeSyncScope.of(context) == null
                                  ? s.localOnly
                                  : 'Nama dan pengaturan disimpan di perangkat ini. Jika masuk, hasil latihan dan jawaban disinkronkan ke akun.',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() {
                    light = false;
                    compact = false;
                    streak = true;
                    haptics = true;
                    reminder = false;
                    smart = true;
                    minute = 1020;
                  }),
                  child: Text(s.resetPrefs),
                ),
              ],
              const SizedBox(height: 24),
              if (failed)
                Semantics(liveRegion: true, child: Text(s.storageError)),
              FilledButton(
                onPressed: saving || name.text.trim().isEmpty ? null : save,
                child: Text(saving ? s.onboardSaving : s.saveChanges),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Reminder extends StatefulWidget {
  const _Reminder({super.key, required this.store, required this.prefs});
  final PracticeStore store;
  final OnboardingPreferences prefs;
  @override
  State<_Reminder> createState() => _ReminderState();
}

class _ReminderState extends State<_Reminder> {
  Timer? timer;
  bool visible = false;
  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      now.year,
      now.month,
      now.day,
      widget.prefs.minute ~/ 60,
      widget.prefs.minute % 60,
    );
    final next = now.isBefore(due)
        ? due
        : DateTime(now.year, now.month, now.day + 1);
    timer = Timer(next.difference(now), _refresh);
    var show = !now.isBefore(due);
    if (show && widget.prefs.smart) {
      try {
        int? before;
        while (mounted) {
          final entries = await widget.store.history(before: before);
          if (entries.any(
            (e) =>
                e.status == SessionStatus.completed && !e.date.isBefore(today),
          )) {
            show = false;
            break;
          }
          if (entries.length < 30 || entries.last.date.isBefore(today)) break;
          before = entries.last.id;
        }
      } catch (_) {
        show = false;
      }
    }
    if (mounted && show != visible) setState(() => visible = show);
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => visible
      ? Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: HireDrillGlass(
            child: ListTile(
              leading: const Icon(Icons.notifications_active_outlined),
              title: Text(AppStrings.of(context)!.remindNow),
            ),
          ),
        )
      : const SizedBox.shrink();
}
