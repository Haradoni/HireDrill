import 'dart:convert';

import 'random.dart';
import 'sequence.dart';

part 'arithmetic.dart';
part 'letters.dart';
part 'rotation.dart';
part 'characters.dart';
part 'session_snapshot.dart';
part 'catalog_games.dart';

const sequenceVersion = 1;
const sequenceTestId = 'num.sequence';
const profileVersion = 1;
const scoringVersion = 1;
const practiceLength = 10;
const lastLevel = 25;
const recentLimit = 100;

final class Difficulty {
  const Difficulty._(
    this.tier,
    this.families,
    this.length,
    this.maxStep,
    this.allowNegative,
    this.allowInterior,
  );

  static const _profiles = [
    Difficulty._(1, [SequenceFamily.arithmetic], 5, 5, false, false),
    Difficulty._(
      2,
      [SequenceFamily.arithmetic, SequenceFamily.geometric],
      5,
      8,
      false,
      true,
    ),
    Difficulty._(3, SequenceFamily.values, 5, 12, false, true),
    Difficulty._(4, SequenceFamily.values, 6, 16, true, true),
    Difficulty._(5, SequenceFamily.values, 7, 22, true, true),
  ];

  factory Difficulty.forLevel(int level) {
    RangeError.checkValueInInterval(level, 1, lastLevel);
    return _profiles[(level - 1) ~/ 5];
  }

  final int tier;
  final List<SequenceFamily> families;
  final int length;
  final int maxStep;
  final bool allowNegative;
  final bool allowInterior;
}

enum PracticeKind {
  numbers(sequenceTestId, sequenceVersion),
  arithmetic('num.arithmetic', 1),
  letters('log.letters', 1),
  rotation('fig.rotation', 1),
  characters('speed.characters', 1),
  missing('num.missing', 1, 'Angka hilang'),
  compare('num.compare', 1, 'Bandingkan angka'),
  percent('num.percent', 1, 'Persentase'),
  ratio('num.ratio', 1, 'Rasio dan proporsi'),
  fraction('num.fraction', 1, 'Pecahan'),
  intruder('num.intruder', 1, 'Angka penyusup'),
  syllogism('log.syllogism', 1, 'Silogisme'),
  deduction('log.deduction', 1, 'Logika deduktif'),
  shapes('fig.sequence', 1, 'Deret bentuk'),
  analogy('fig.analogy', 1, 'Analogi bentuk'),
  odd('fig.odd', 1, 'Bentuk berbeda'),
  mirror('fig.mirror', 1, 'Bayangan cermin'),
  rapid('speed.addition', 1, 'Tes Koran'),
  clerical('speed.clerical', 1, 'Pencocokan kode'),
  words('verbal.similar', 1, 'Kata serupa');

  const PracticeKind(this.testId, this.version, [this.title = '']);
  final String title;
  final String testId;
  final int version;
}

PracticeSession<PracticeQuestion> generateSession(
  PracticeKind kind, {
  required int seed,
  required int level,
  List<String> recent = const [],
}) => switch (kind) {
  PracticeKind.numbers => generatePractice(
    seed: seed,
    level: level,
    recent: recent,
  ),
  PracticeKind.arithmetic => generateArithmetic(
    seed: seed,
    level: level,
    recent: recent,
  ),
  PracticeKind.letters => generateLetters(
    seed: seed,
    level: level,
    recent: recent,
  ),
  PracticeKind.rotation => generateRotation(
    seed: seed,
    level: level,
    recent: recent,
  ),
  PracticeKind.characters => generateCharacters(
    seed: seed,
    level: level,
    recent: recent,
  ),
  _ => generateCatalogGame(kind, seed, level, recent),
};

enum PracticeMode { untimed, timed }

const timedPracticeDuration = Duration(minutes: 2);

final class PracticeDeadline {
  PracticeDeadline(this._now, Duration limit) : _end = _now() + limit;

  final Duration Function() _now;
  final Duration _end;

  Duration get remaining {
    final left = _end - _now();
    return left.isNegative ? Duration.zero : left;
  }

  bool get expired => remaining == Duration.zero;
}

sealed class PracticeQuestion {
  List<int> get choices;
  int get answer;
  String get fingerprint;
  Map<String, Object> toJson();
}

final class SequenceQuestion implements PracticeQuestion {
  SequenceQuestion._(
    this.family,
    List<int?> terms,
    List<int> choices,
    this.answer,
    this.ruleValue,
  ) : terms = List.unmodifiable(terms),
      choices = List.unmodifiable(choices);

  final SequenceFamily family;
  final List<int?> terms;
  final List<int> choices;
  final int answer;
  // Common difference, integer ratio or second difference.
  final int ruleValue;

  // A visible prompt may appear only once, even across rule families.
  String get fingerprint =>
      '$sequenceTestId:${terms.map((v) => v ?? '?').join(',')}';

  Map<String, Object> toJson() => {
    'family': family.name,
    'terms': terms,
    'choices': choices,
    'answer': answer,
    'ruleValue': ruleValue,
  };
}

final class GenerationExhausted implements Exception {
  const GenerationExhausted(this.ordinal);
  final int ordinal;
}

PracticeSession<SequenceQuestion> generatePractice({
  required int seed,
  required int level,
  List<String> recent = const [],
}) {
  final profile = Difficulty.forLevel(level);
  return _generateSession(
    PracticeKind.numbers,
    seed,
    level,
    recent,
    profile.families,
    (family, key) => _candidate(profile, family, key),
  );
}

PracticeSession<Q> _generateSession<F extends Enum, Q extends PracticeQuestion>(
  PracticeKind kind,
  int seed,
  int level,
  List<String> recent,
  List<F> families,
  Q? Function(F family, String key) candidate,
) {
  RangeError.checkValueInInterval(seed, 1, 2147483646);
  final prefix = '${kind.testId}/${kind.version}/$profileVersion/$level/$seed';
  final schedule = SeededRandom.derive('$prefix/schedule');
  final history = recent.reversed.take(recentLimit).toSet();
  final used = <String>{};
  final questions = <Q>[];
  final bag = <F>[];
  F? previous;
  for (var slot = 0; slot < practiceLength; slot++) {
    if (bag.isEmpty) {
      bag.addAll(families);
      schedule.shuffle(bag);
      if (bag.length > 1 && bag.last == previous) {
        final other = bag.removeAt(0);
        bag.add(other);
      }
    }
    final family = bag.removeLast();
    Q? accepted;
    for (var retry = 0; retry < 32; retry++) {
      final question = candidate(family, '$prefix/$slot/$retry/${family.name}');
      if (question == null ||
          used.contains(question.fingerprint) ||
          (retry < 24 && history.contains(question.fingerprint))) {
        continue;
      }
      accepted = question;
      break;
    }
    if (accepted == null) throw GenerationExhausted(slot + 1);
    used.add(accepted.fingerprint);
    questions.add(accepted);
    previous = family;
  }
  return PracticeSession._(kind, seed, level, questions);
}

SequenceQuestion? _candidate(
  Difficulty profile,
  SequenceFamily family,
  String key,
) {
  final random = SeededRandom.derive('$key/parameters');
  final step = 1 + random.below(profile.maxStep);
  final geometricStart = profile.length == 7 ? 8 : 16;
  final start = family == SequenceFamily.geometric
      ? 1 + random.below(geometricStart)
      : 1 + random.below(profile.tier * 15);
  final sign = profile.allowNegative && random.below(3) == 0 ? -1 : 1;
  final rule = switch (family) {
    SequenceFamily.arithmetic => sign * step,
    SequenceFamily.geometric => 2 + random.below(profile.tier >= 4 ? 2 : 1),
    SequenceFamily.increasing => sign * (1 + random.below(profile.tier + 1)),
  };
  final terms = <int?>[];
  var multiple = sign * start;
  for (var i = 0; i < profile.length; i++) {
    terms.add(switch (family) {
      SequenceFamily.arithmetic => start + i * rule,
      SequenceFamily.geometric => multiple,
      SequenceFamily.increasing =>
        start + i * sign * step + i * (i - 1) ~/ 2 * rule,
    });
    multiple *= family == SequenceFamily.geometric ? rule : 1;
  }
  final gap = profile.allowInterior && random.below(2) == 0
      ? 1 + random.below(terms.length - 2)
      : terms.length - 1;
  final answer = terms[gap]!;
  final preceding = terms[gap - 1]!;
  terms[gap] = null;
  final distractors =
      <int>{
            preceding + step,
            preceding - step,
            answer + rule,
            answer - rule,
            answer + 1,
            answer - 1,
            answer + 2,
            answer + 3,
          }
          .where(
            (value) => value != answer && (profile.allowNegative || value > 0),
          )
          .toList();
  SeededRandom.derive('$key/distractors').shuffle(distractors);
  final choices = [answer, ...distractors.take(3)];
  if (!validSequence(terms, choices, answer, family, rule)) return null;
  SeededRandom.derive('$key/options').shuffle(choices);
  return SequenceQuestion._(family, terms, choices, answer, rule);
}

final class PracticeSession<Q extends PracticeQuestion> {
  PracticeSession._(this.kind, this.seed, this.level, List<Q> questions)
    : questions = List.unmodifiable(questions);

  final PracticeKind kind;
  final int seed;
  final int level;
  final List<Q> questions;
  final _responses = <int?>[];

  static PracticeSession<PracticeQuestion> restore(
    String snapshot,
    List<int?> responses,
  ) => _restoreSession(snapshot, responses);

  int get position => _responses.length;
  bool get completed => position == questions.length;
  List<int?> get responses => List.unmodifiable(_responses);

  bool submit(int ordinal, int? choiceIndex) {
    if (completed || ordinal != position) return false;
    if (choiceIndex != null) {
      RangeError.checkValidIndex(choiceIndex, questions[ordinal].choices);
    }
    _responses.add(choiceIndex);
    return true;
  }

  String get canonicalSnapshot => jsonEncode({
    'testId': kind.testId,
    'seed': seed,
    'level': level,
    'generatorVersion': kind.version,
    'profileVersion': profileVersion,
    'scoringVersion': scoringVersion,
    'items': questions.map((item) => item.toJson()).toList(),
  });

  PracticeScore get score {
    if (!completed) throw StateError('Practice is still running.');
    var correct = 0;
    var skipped = 0;
    for (var i = 0; i < questions.length; i++) {
      final response = _responses[i];
      if (response == null) {
        skipped++;
      } else if (questions[i].choices[response] == questions[i].answer) {
        correct++;
      }
    }
    return PracticeScore._(correct, skipped, questions.length);
  }
}

final class PracticeScore {
  const PracticeScore._(this.correct, this.skipped, this.total);
  final int correct;
  final int skipped;
  final int total;
  int get incorrect => total - correct - skipped;
  bool get passed => correct * 5 >= total * 4;
}
