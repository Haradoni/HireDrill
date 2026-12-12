enum SequenceFamily { arithmetic, geometric, increasing }

const _limit = 10000;

/// Checks every offered value against the full supported rule grammar.
/// The grammar is limited to nonzero constant differences, positive integer
/// ratios >= 2, and nonzero constant second differences.
bool validSequence(
  List<int?> terms,
  List<int> choices,
  int answer,
  SequenceFamily family,
  int ruleValue,
) {
  if (terms.length < 4 ||
      terms.length > 7 ||
      terms.where((term) => term == null).length != 1 ||
      terms.any((term) => term != null && term.abs() > _limit) ||
      choices.length != 4 ||
      choices.toSet().length != 4 ||
      !choices.contains(answer) ||
      choices.any((choice) => choice.abs() > _limit)) {
    return false;
  }
  for (final choice in choices) {
    final restored = [for (final term in terms) term ?? choice];
    final matches = _matchingFamilies(restored);
    if (choice == answer ? matches[family] != ruleValue : matches.isNotEmpty) {
      return false;
    }
  }
  return true;
}

Map<SequenceFamily, int> _matchingFamilies(List<int> terms) {
  final differences = [
    for (var i = 1; i < terms.length; i++) terms[i] - terms[i - 1],
  ];
  final step = differences.first;
  final acceleration = differences[1] - step;
  final ratio = terms.first == 0 ? 0 : terms[1] ~/ terms.first;
  return {
    if (step != 0 && differences.every((difference) => difference == step))
      SequenceFamily.arithmetic: step,
    if (ratio >= 2 &&
        Iterable<int>.generate(
          terms.length - 1,
        ).every((i) => terms[i + 1] == terms[i] * ratio))
      SequenceFamily.geometric: ratio,
    if (acceleration != 0 &&
        Iterable<int>.generate(
          differences.length - 1,
        ).every((i) => differences[i + 1] - differences[i] == acceleration))
      SequenceFamily.increasing: acceleration,
  };
}
