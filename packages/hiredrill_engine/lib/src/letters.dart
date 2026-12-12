part of 'practice.dart';

enum LetterFamily { forward, backward, alternating, increasing, interleaved }

String displayLetter(int index) {
  RangeError.checkValueInInterval(index, 0, 25);
  return String.fromCharCode(65 + index);
}

/// Reconstructs each offered sequence and tests it against every supported
/// family. With wrap enabled, each observed step uses its signed short arc.
bool validLetters(
  List<int?> terms,
  List<int> choices,
  int answer,
  LetterFamily family,
  List<int> rule, {
  required bool wrap,
}) {
  bool isLetter(int value) => value >= 0 && value < 26;
  if (terms.length < 5 ||
      terms.length > 8 ||
      terms.where((value) => value == null).length != 1 ||
      !terms.whereType<int>().every(isLetter) ||
      choices.length != 4 ||
      choices.toSet().length != 4 ||
      !choices.every(isLetter) ||
      !choices.contains(answer)) {
    return false;
  }
  for (final choice in choices) {
    final rules = _letterRules([
      for (final term in terms) term ?? choice,
    ], wrap);
    if (choice != answer) {
      if (rules.isNotEmpty) return false;
    } else {
      final verified = rules[family];
      if (verified == null ||
          verified.length != rule.length ||
          Iterable<int>.generate(
            rule.length,
          ).any((i) => rule[i] != verified[i])) {
        return false;
      }
    }
  }
  return true;
}

Map<LetterFamily, List<int>> _letterRules(List<int> terms, bool wrap) {
  int delta(int from, int to) {
    final distance = to - from;
    return wrap ? (distance + 13) % 26 - 13 : distance;
  }

  bool boundedStep(int step) => step != 0 && step.abs() <= 6;
  final steps = [
    for (var i = 1; i < terms.length; i++) delta(terms[i - 1], terms[i]),
  ];
  final lanes = [
    for (var i = 2; i < terms.length; i++) delta(terms[i - 2], terms[i]),
  ];
  final first = steps.first;
  final second = steps[1];
  final growth = second - first;
  bool follows(List<int> values, int Function(int i) expected) =>
      Iterable<int>.generate(
        values.length,
      ).every((i) => values[i] == expected(i));

  return {
    if (boundedStep(first) && follows(steps, (_) => first))
      (first > 0 ? LetterFamily.forward : LetterFamily.backward): [first],
    if (first != second &&
        steps.every(boundedStep) &&
        follows(steps, (i) => i.isEven ? first : second))
      LetterFamily.alternating: [first, second],
    if (growth == 1 &&
        steps.every((step) => step > 0 && boundedStep(step)) &&
        follows(steps, (i) => first + i))
      LetterFamily.increasing: [first, growth],
    if (lanes[0] != lanes[1] &&
        lanes.every(boundedStep) &&
        follows(lanes, (i) => i.isEven ? lanes[0] : lanes[1]))
      LetterFamily.interleaved: [lanes[0], lanes[1]],
  };
}

final class LetterQuestion implements PracticeQuestion {
  LetterQuestion._(
    this.family,
    this.wrap,
    List<int?> terms,
    List<int> rule,
    this.answer,
    List<int> choices,
  ) : terms = List.unmodifiable(terms),
      rule = List.unmodifiable(rule),
      choices = List.unmodifiable(choices);

  final LetterFamily family;
  final bool wrap;
  final List<int?> terms;
  final List<int> rule;
  @override
  final int answer;
  @override
  final List<int> choices;

  @override
  String get fingerprint =>
      '${PracticeKind.letters.testId}:${terms.map((term) => term == null ? '?' : displayLetter(term)).join()}';

  @override
  Map<String, Object> toJson() => {
    'family': family.name,
    'wrap': wrap,
    'terms': terms,
    'rule': rule,
    'answer': answer,
    'choices': choices,
  };
}

PracticeSession<LetterQuestion> generateLetters({
  required int seed,
  required int level,
  List<String> recent = const [],
}) {
  final tier = Difficulty.forLevel(level).tier;
  return _generateSession(
    PracticeKind.letters,
    seed,
    level,
    recent,
    LetterFamily.values.take(tier < 4 ? tier + 1 : 5).toList(),
    (family, key) => _letterCandidate(tier, family, key),
  );
}

LetterQuestion? _letterCandidate(int tier, LetterFamily family, String key) {
  final random = SeededRandom.derive('$key/parameters');
  final wrap = tier >= 3;
  final length = tier >= 4 ? 7 : 6;
  final step = 1 + random.below(tier < 3 ? 4 : 6);
  final other = 1 + random.below(tier < 5 ? 3 : 6);
  final rule = switch (family) {
    LetterFamily.forward => [step],
    LetterFamily.backward => [-step],
    LetterFamily.alternating => [step, -other],
    LetterFamily.increasing => [1 + random.below(length == 7 ? 1 : 2), 1],
    LetterFamily.interleaved => [step, -other],
  };
  final offset = random.below(26);
  final secondLane = random.below(26);
  final offsets = [
    for (var i = 0; i < length; i++)
      switch (family) {
        LetterFamily.forward || LetterFamily.backward => i * rule[0],
        LetterFamily.alternating => (i + 1) ~/ 2 * rule[0] + i ~/ 2 * rule[1],
        LetterFamily.increasing => i * rule[0] + i * (i - 1) ~/ 2,
        LetterFamily.interleaved =>
          i.isEven ? i ~/ 2 * rule[0] : secondLane + i ~/ 2 * rule[1],
      },
  ];
  final minimum = offsets.reduce((a, b) => a < b ? a : b);
  final maximum = offsets.reduce((a, b) => a > b ? a : b);
  final start = wrap ? offset : -minimum + random.below(26 - maximum + minimum);
  final terms = <int?>[for (final value in offsets) (start + value) % 26];
  final gap = tier > 1 && random.below(2) == 0
      ? 1 + random.below(length - 2)
      : length - 1;
  final answer = terms[gap]!;
  terms[gap] = null;
  final wrong = [
    for (final delta in [-4, -3, -2, -1, 1, 2, 3, 4])
      if (wrap || (answer + delta >= 0 && answer + delta < 26))
        (answer + delta) % 26,
  ];
  SeededRandom.derive('$key/distractors').shuffle(wrong);
  final choices = [answer, ...wrong.take(3)];
  if (!validLetters(terms, choices, answer, family, rule, wrap: wrap))
    return null;
  SeededRandom.derive('$key/options').shuffle(choices);
  return LetterQuestion._(family, wrap, terms, rule, answer, choices);
}
