part of 'practice.dart';

const _alphabet = 'ABCDEFGHKLMNPRSTUVWXY';

enum CharacterFamily { missing, count }

bool validMissingCharacters(
  String reference,
  String sample,
  List<int> choices,
  int answer,
) {
  final expected = reference.codeUnits.toSet();
  final observed = sample.codeUnits.toSet();
  if (expected.length != reference.length ||
      observed.length != sample.length ||
      !expected.containsAll(observed) ||
      !choices.every(expected.contains) ||
      !expected.every(_alphabet.codeUnits.contains) ||
      choices.length != 4 ||
      choices.toSet().length != 4) {
    return false;
  }
  final missing = expected.difference(observed);
  return missing.length == 1 &&
      missing.single == answer &&
      choices.contains(answer);
}

bool validCharacterCount(
  String sample,
  String target,
  List<int> choices,
  int answer,
) {
  if (sample.isEmpty ||
      target.length != 1 ||
      !_alphabet.contains(target) ||
      !sample.codeUnits.every(_alphabet.codeUnits.contains) ||
      choices.length != 4 ||
      choices.toSet().length != 4 ||
      !choices.contains(answer) ||
      choices.any((choice) => choice < 0 || choice > sample.length)) {
    return false;
  }
  return sample.codeUnits
          .where((value) => value == target.codeUnitAt(0))
          .length ==
      answer;
}

final class CharacterQuestion implements PracticeQuestion {
  CharacterQuestion._(
    this.family,
    this.reference,
    this.sample,
    List<int> choices,
    this.answer,
  ) : choices = List.unmodifiable(choices);

  final CharacterFamily family;
  // For count questions, the reference is the single target glyph.
  final String reference;
  final String sample;
  @override
  final List<int> choices;
  @override
  final int answer;

  @override
  String get fingerprint {
    final key = family == CharacterFamily.missing
        ? '${(reference.split('')..sort()).join()}:${String.fromCharCode(answer)}'
        : '$reference:$sample';
    return '${PracticeKind.characters.testId}:${family.name}:$key';
  }

  @override
  Map<String, Object> toJson() => {
    'family': family.name,
    'reference': reference,
    'sample': sample,
    'choices': choices,
    'answer': answer,
  };
}

PracticeSession<CharacterQuestion> generateCharacters({
  required int seed,
  required int level,
  List<String> recent = const [],
}) {
  final tier = Difficulty.forLevel(level).tier;
  return _generateSession(
    PracticeKind.characters,
    seed,
    level,
    recent,
    tier == 1 ? [CharacterFamily.missing] : CharacterFamily.values,
    (family, key) => _characterCandidate(tier, family, key),
  );
}

CharacterQuestion? _characterCandidate(
  int tier,
  CharacterFamily family,
  String key,
) {
  final random = SeededRandom.derive('$key/parameters');
  final glyphs = _alphabet.codeUnits.toList();
  random.shuffle(glyphs);
  final target = glyphs.first;
  final int answer;
  final String reference;
  final String sample;
  final List<int> choices;
  if (family == CharacterFamily.missing) {
    final full = glyphs.take(4 + tier).toList();
    final shown = full.skip(1).toList();
    random.shuffle(shown);
    answer = target;
    choices = [target, ...glyphs.skip(1).take(3)];
    random.shuffle(full);
    reference = String.fromCharCodes(full);
    sample = String.fromCharCodes(shown);
    if (!validMissingCharacters(reference, sample, choices, answer))
      return null;
  } else {
    answer = 1 + random.below(tier + 2);
    final length = 6 + tier * 3;
    final stream = [
      ...List.filled(answer, target),
      for (var i = answer; i < length; i++)
        glyphs[1 + random.below(glyphs.length - 1)],
    ];
    random.shuffle(stream);
    reference = String.fromCharCode(target);
    sample = String.fromCharCodes(stream);
    choices = [answer - 1, answer, answer + 1, answer + 2];
    if (!validCharacterCount(sample, reference, choices, answer)) return null;
  }
  SeededRandom.derive('$key/options').shuffle(choices);
  return CharacterQuestion._(family, reference, sample, choices, answer);
}
