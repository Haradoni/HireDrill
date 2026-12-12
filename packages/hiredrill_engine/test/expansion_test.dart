import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:test/test.dart';

void main() {
  test('arithmetic profiles produce 5000 diverse and valid sessions', () {
    for (final (level, coverage) in [
      (1, 2),
      (6, 4),
      (11, 5),
      (16, 7),
      (21, 7),
    ]) {
      for (var seed = 1; seed <= 1000; seed++) {
        final session = generateArithmetic(seed: seed, level: level);
        _verifyDiversity(session.questions, (item) => item.family, coverage);
        for (final item in session.questions) {
          expect(
            validArithmetic(
              item.expression,
              item.choices,
              item.answer,
              target: item.target,
            ),
            isTrue,
          );
        }
      }
    }
  });

  test('letter profiles produce 5000 diverse and valid sessions', () {
    for (final (level, coverage) in [
      (1, 2),
      (6, 3),
      (11, 4),
      (16, 5),
      (21, 5),
    ]) {
      for (var seed = 1; seed <= 1000; seed++) {
        final session = generateLetters(seed: seed, level: level);
        _verifyDiversity(session.questions, (item) => item.family, coverage);
        for (final item in session.questions) {
          expect(item.wrap, level >= 11);
          expect(
            validLetters(
              item.terms,
              item.choices,
              item.answer,
              item.family,
              item.rule,
              wrap: item.wrap,
            ),
            isTrue,
          );
        }
      }
    }
  });

  test(
    'snapshots include ordered choices and recent history steers replay',
    () {
      for (final generate in [
        (int seed, List<String> recent) =>
            generateArithmetic(seed: seed, level: 21, recent: recent),
        (int seed, List<String> recent) =>
            generateLetters(seed: seed, level: 21, recent: recent),
      ]) {
        final first = generate(432, []);
        final recent = first.questions.map((item) => item.fingerprint).toList();
        expect(first.canonicalSnapshot, generate(432, []).canonicalSnapshot);
        final replay = generate(433, recent);
        expect(
          replay.canonicalSnapshot,
          generate(433, recent).canonicalSnapshot,
        );
        expect(
          replay.questions
              .map((item) => item.fingerprint)
              .toSet()
              .intersection(recent.toSet()),
          isEmpty,
        );
      }
    },
  );

  test('arithmetic oracle respects grouping and exact division', () {
    const multiply = Operation.times;
    const add = Operation.plus;
    const divide = Operation.divide;
    const product = Binary(multiply, Operand(3), Operand(4));
    expect(
      validArithmetic(const Binary(add, Operand(2), product), [
        14,
        20,
        12,
        24,
      ], 14),
      isTrue,
    );
    expect(
      validArithmetic(
        const Binary(multiply, Binary(add, Operand(2), Operand(3)), Operand(4)),
        [14, 20, 12, 24],
        20,
      ),
      isTrue,
    );
    expect(
      validArithmetic(
        const Binary(divide, Operand(8), Operand(null)),
        [0, 2, 3, 4],
        4,
        target: 2,
      ),
      isTrue,
    );
    expect(
      validArithmetic(const Binary(divide, Operand(7), Operand(2)), [
        2,
        3,
        4,
        5,
      ], 3),
      isFalse,
    );
    expect(
      validArithmetic(
        const Binary(multiply, Operand(0), Operand(null)),
        [1, 2, 3, 4],
        1,
        target: 0,
      ),
      isFalse,
    );
  });

  test('letter oracle checks direction, wrap policy and competing rules', () {
    expect(
      validLetters(
        [2, 0, 24, 22, null],
        [18, 19, 20, 21],
        20,
        LetterFamily.backward,
        [-2],
        wrap: true,
      ),
      isTrue,
    );
    expect(
      validLetters(
        [0, 1, 3, 6, 10, null],
        [13, 14, 15, 16],
        15,
        LetterFamily.increasing,
        [1, 1],
        wrap: false,
      ),
      isTrue,
    );
    expect(
      validLetters(
        [0, 22, 2, 19, 4, 16, null],
        [5, 6, 7, 8],
        6,
        LetterFamily.interleaved,
        [2, -3],
        wrap: false,
      ),
      isTrue,
    );
    expect(
      validLetters([0, 2, 4, 6, null], [7, 8, 9, 10], 8, LetterFamily.forward, [
        2,
      ], wrap: false),
      isTrue,
    );
    expect(
      validLetters(
        [23, 25, 1, 3, null],
        [4, 5, 6, 7],
        5,
        LetterFamily.forward,
        [2],
        wrap: true,
      ),
      isTrue,
    );
    expect(
      validLetters(
        [23, 25, 1, 3, null],
        [4, 5, 6, 7],
        5,
        LetterFamily.forward,
        [2],
        wrap: false,
      ),
      isFalse,
    );
    expect(
      validLetters(
        [5, 7, 6, 8, 7, null],
        [6, 8, 9, 10],
        9,
        LetterFamily.alternating,
        [2, -1],
        wrap: false,
      ),
      isTrue,
    );
    expect(
      validLetters(
        [0, 1, 3, 6, null],
        [6, 9, 10, 11],
        10,
        LetterFamily.increasing,
        [1, 1],
        wrap: false,
      ),
      isFalse,
    );
  });
}

void _verifyDiversity<Q extends PracticeQuestion>(
  List<Q> items,
  Enum Function(Q item) familyOf,
  int coverage,
) {
  expect(items.length, practiceLength);
  expect(
    items.map((item) => item.fingerprint).toSet(),
    hasLength(practiceLength),
  );
  expect(items.map(familyOf).toSet(), hasLength(coverage));
  for (var i = 1; i < items.length; i++) {
    expect(familyOf(items[i]), isNot(familyOf(items[i - 1])));
  }
}
