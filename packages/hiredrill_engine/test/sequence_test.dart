import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:test/test.dart';

void main() {
  test('generator version 1 has a stable PRNG vector', () {
    final random = SeededRandom(1);
    expect(List.generate(5, (_) => random.next()), [
      48271,
      182605794,
      1291394886,
      1914720637,
      2078669041,
    ]);
  });

  test('seed, level and rolling history reproduce the full item snapshot', () {
    final first = generatePractice(seed: 41, level: 15);
    final repeat = generatePractice(seed: 41, level: 15);
    expect(first.canonicalSnapshot, repeat.canonicalSnapshot);
    final recent = first.questions.map((item) => item.fingerprint).toSet();
    final replay = generatePractice(
      seed: 42,
      level: 15,
      recent: recent.toList(),
    );
    expect(
      replay.questions
          .map((item) => item.fingerprint)
          .toSet()
          .intersection(recent),
      isEmpty,
    );
  });

  test(
    'profiles generate validated, diverse sessions over 1000 seeds each',
    () {
      for (final level in [1, 6, 11, 16, 21]) {
        final profile = Difficulty.forLevel(level);
        final positions = List.filled(4, 0);
        for (var seed = 1; seed <= 1000; seed++) {
          final items = generatePractice(seed: seed, level: level).questions;
          expect(items.length, practiceLength);
          expect(
            items.map((item) => item.fingerprint).toSet().length,
            items.length,
          );
          expect(
            items.map((item) => item.family).toSet(),
            profile.families.toSet(),
          );
          for (var i = 0; i < items.length; i++) {
            final item = items[i];
            expect(
              validSequence(
                item.terms,
                item.choices,
                item.answer,
                item.family,
                item.ruleValue,
              ),
              isTrue,
              reason: 'level $level, seed $seed, item $i',
            );
            expect(item.terms.length, profile.length);
            if (!profile.allowNegative) {
              expect([
                ...item.terms.whereType<int>(),
                ...item.choices,
              ], everyElement(greaterThan(0)));
            }
            if (!profile.allowInterior) expect(item.terms.last, isNull);
            if (i > 0 && profile.families.length > 1) {
              expect(item.family, isNot(items[i - 1].family));
            }
            positions[item.choices.indexOf(item.answer)]++;
          }
          if (profile.families.length >= 3) {
            for (final family in profile.families) {
              expect(
                items.where((item) => item.family == family).length,
                lessThanOrEqualTo(4),
              );
            }
          }
        }
        expect(positions, everyElement(inInclusiveRange(2000, 3000)));
      }
    },
  );

  test(
    'only one submission per question counts, skip lowers the total score',
    () {
      final session = generatePractice(seed: 83, level: 1);
      expect(() => session.score, throwsStateError);
      for (var i = 0; i < practiceLength; i++) {
        final item = session.questions[i];
        final correct = item.choices.indexOf(item.answer);
        final choice = i < 8 ? correct : (i == 8 ? (correct + 1) % 4 : null);
        expect(session.submit(i, choice), isTrue);
        expect(session.submit(i, correct), isFalse);
      }
      expect(session.completed, isTrue);
      expect(session.score.correct, 8);
      expect(session.score.incorrect, 1);
      expect(session.score.skipped, 1);
      expect(session.score.total, 10);
      expect(session.score.passed, isTrue);
    },
  );

  test('sequence oracle checks worked examples and ambiguous choices', () {
    expect(
      validSequence(
        [2, 5, 9, 14, 20, null],
        [25, 26, 27, 28],
        27,
        SequenceFamily.increasing,
        1,
      ),
      isTrue,
    );
    expect(
      validSequence(
        [3, 9, null, 81, 243],
        [18, 24, 27, 30],
        27,
        SequenceFamily.geometric,
        3,
      ),
      isTrue,
    );
    expect(
      validSequence(
        [2, 4, null, 8, 10],
        [5, 6, 7, 9],
        6,
        SequenceFamily.arithmetic,
        2,
      ),
      isTrue,
    );
    expect(
      validSequence(
        [1, 2, 4, null],
        [7, 8, 9, 10],
        8,
        SequenceFamily.geometric,
        2,
      ),
      isFalse,
    );
    expect(
      validSequence(
        [2, 4, 6, null],
        [7, 8, 8, 9],
        8,
        SequenceFamily.arithmetic,
        2,
      ),
      isFalse,
    );
    expect(
      validSequence(
        [2, 4, 6, null],
        [7, 8, 9, 10],
        9,
        SequenceFamily.arithmetic,
        2,
      ),
      isFalse,
    );
    expect(
      validSequence(
        [3, 6, 9, null],
        [11, 12, 13, 14],
        12,
        SequenceFamily.arithmetic,
        4,
      ),
      isFalse,
    );
  });
}
