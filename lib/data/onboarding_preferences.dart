import 'dart:convert';

import 'package:hiredrill_engine/hiredrill_engine.dart';

enum RecruitmentGoal { privateSector, bumn, cpns, general }

class OnboardingPreferences {
  OnboardingPreferences({
    this.light = false,
    this.reminder = false,
    this.smart = true,
    this.minute = 1020,
    this.name = 'Doni',
    this.compact = false,
    this.haptics = true,
    this.showStreak = true,
    this.goal,
    Set<PracticeKind> topics = const {},
    this.dailyMinutes,
  }) : topics = Set.unmodifiable(topics);

  final bool light, reminder, smart;
  final int minute;
  final String name;
  final bool compact, haptics, showStreak;
  final RecruitmentGoal? goal;
  final Set<PracticeKind> topics;
  final int? dailyMinutes;

  String encode() => jsonEncode({
    'light': light,
    'reminder': reminder,
    'smart': smart,
    'minute': minute,
    'name': name,
    'compact': compact,
    'haptics': haptics,
    'showStreak': showStreak,
    'goal': goal?.name,
    'topics': [
      for (final kind in PracticeKind.values)
        if (topics.contains(kind)) kind.testId,
    ],
    'dailyMinutes': dailyMinutes,
  });

  factory OnboardingPreferences.decode(String stored) {
    final data = jsonDecode(stored) as Map<String, dynamic>;
    final topicIds = (data['topics'] as List).cast<String>().toSet();
    return OnboardingPreferences(
      light: data['light'] == true,
      reminder: data['reminder'] == true,
      smart: data['smart'] != false,
      minute: ((data['minute'] as int?) ?? 1020).clamp(0, 1439),
      name: data['name'] as String? ?? 'Doni',
      compact: data['compact'] == true,
      haptics: data['haptics'] != false,
      showStreak: data['showStreak'] != false,
      goal: RecruitmentGoal.values.asNameMap()[data['goal']],
      topics: PracticeKind.values
          .where((kind) => topicIds.contains(kind.testId))
          .toSet(),
      dailyMinutes: data['dailyMinutes'] as int?,
    );
  }
}

abstract interface class OnboardingStore {
  Future<OnboardingPreferences?> readOnboarding();
  Future<void> saveOnboarding(OnboardingPreferences preferences);
}
