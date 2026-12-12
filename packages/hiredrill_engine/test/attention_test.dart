import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:test/test.dart';

void main() {
  test(
    'new exercises reproduce snapshots and validate 1000 seeds per tier',
    () {
      for (final level in [1, 6, 11, 16, 21]) {
        for (var seed = 1; seed <= 1000; seed++) {
          final rotations = generateRotation(seed: seed, level: level);
          final characters = generateCharacters(seed: seed, level: level);
          expect(
            rotations.questions.map((item) => item.fingerprint).toSet(),
            hasLength(10),
          );
          expect(
            characters.questions.map((item) => item.fingerprint).toSet(),
            hasLength(10),
          );
          for (final item in rotations.questions) {
            expect(
              validRotation(item.shape, item.turns, item.choices, item.answer),
              isTrue,
            );
          }
          for (final item in characters.questions) {
            expect(switch (item.family) {
              CharacterFamily.missing => validMissingCharacters(
                item.reference,
                item.sample,
                item.choices,
                item.answer,
              ),
              CharacterFamily.count => validCharacterCount(
                item.sample,
                item.reference,
                item.choices,
                item.answer,
              ),
            }, isTrue);
          }
        }
        final first = generateRotation(seed: 720, level: level);
        expect(
          generateRotation(seed: 720, level: level).canonicalSnapshot,
          first.canonicalSnapshot,
        );
        final recent = first.questions.map((item) => item.fingerprint).toList();
        expect(
          generateRotation(seed: 721, level: level, recent: recent).questions
              .map((item) => item.fingerprint)
              .toSet()
              .intersection(recent.toSet()),
          isEmpty,
        );
        expect(
          generateCharacters(seed: 720, level: level).canonicalSnapshot,
          generateCharacters(seed: 720, level: level).canonicalSnapshot,
        );
      }
    },
  );
  test(
    'clockwise rotation follows the grid and rejects symmetric distractors',
    () {
      const shape = (1 << 6) | (1 << 7) | (1 << 12);
      const clockwise = (1 << 8) | (1 << 13) | (1 << 12);
      const halfTurn = (1 << 18) | (1 << 17) | (1 << 12);
      const counter = (1 << 16) | (1 << 11) | (1 << 12);
      expect(
        validRotation(
          shape,
          [1],
          [shape, clockwise, halfTurn, counter],
          clockwise,
        ),
        isTrue,
      );
      expect(
        validRotation(
          shape,
          [1],
          [shape, clockwise, halfTurn, counter],
          counter,
        ),
        isFalse,
      );
      expect(
        validRotation(
          1 << 12,
          [1],
          [shape, clockwise, halfTurn, 1 << 12],
          1 << 12,
        ),
        isFalse,
      );
    },
  );

  test('character checking rejects duplicates and counts every occurrence', () {
    expect(
      validMissingCharacters('BHKMR', 'RKBH', [66, 72, 75, 77], 77),
      isTrue,
    );
    expect(
      validMissingCharacters('BHKMR', 'RKBK', [66, 72, 75, 77], 77),
      isFalse,
    );
    expect(validCharacterCount('RBKRHMR', 'R', [1, 2, 3, 4], 3), isTrue);
    expect(validCharacterCount('RBKRHMR', 'R', [1, 2, 3, 4], 2), isFalse);
  });
}
