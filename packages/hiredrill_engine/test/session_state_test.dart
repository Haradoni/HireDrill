import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:test/test.dart';

void main() {
  test('deadline rejects input at the boundary even without a tick', () {
    var now = const Duration(seconds: 10);
    final deadline = PracticeDeadline(() => now, const Duration(seconds: 120));
    now += const Duration(milliseconds: 119999);
    expect(deadline.remaining, const Duration(milliseconds: 1));
    expect(deadline.expired, isFalse);
    now += const Duration(milliseconds: 1);
    expect(deadline.expired, isTrue);
    now += const Duration(hours: 1);
    expect(deadline.remaining, Duration.zero);
  });

  test(
    'restoration preserves each generator’s snapshot and accepted answers',
    () {
      for (final kind in PracticeKind.values) {
        final first = generateSession(kind, seed: 733, level: 21);
        first.submit(0, 2);
        first.submit(1, null);
        final restored = PracticeSession.restore(
          first.canonicalSnapshot,
          first.responses,
        );
        expect(restored.canonicalSnapshot, first.canonicalSnapshot);
        expect(restored.responses, [2, null]);
        expect(restored.submit(0, 1), isFalse);
        expect(
          restored.submit(2, restored.questions[2].choices.length - 1),
          isTrue,
        );
      }
    },
  );
}
