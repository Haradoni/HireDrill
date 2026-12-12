import 'package:hiredrill_engine/hiredrill_engine.dart';
import 'package:test/test.dart';

void main() {
  test(
    'expanded catalog produces distinct reproducible exercises at every difficulty',
    () {
      for (final kind in PracticeKind.values.where((k) => k.title.isNotEmpty)) {
        for (final level in [1, 9, 17, 25]) {
          for (var seed = 1; seed <= 30; seed++) {
            final session = generateSession(kind, seed: seed, level: level);
            expect(
              session.questions.map((q) => q.fingerprint).toSet(),
              hasLength(10),
            );
            expect(
              generateSession(kind, seed: seed, level: level).canonicalSnapshot,
              session.canonicalSnapshot,
            );
            for (final q in session.questions.cast<CatalogQuestion>()) {
              expect(q.labels.toSet(), hasLength(q.choices.length));
              expect(q.choices, contains(q.answer));
              if (kind != PracticeKind.rapid && kind != PracticeKind.words) {
                expect(q.labels[q.answer], solveCatalogPrompt(q));
              }
              if (kind == PracticeKind.rapid) {
                final digits = RegExp(
                  r'→\s+(\d)',
                ).allMatches(q.prompt).map((m) => int.parse(m[1]!)).toList();
                expect(digits, hasLength(2));
                expect(
                  int.parse(q.labels[q.answer]),
                  (digits.first + digits.last) % 10,
                );
              }
            }
          }
        }
      }
    },
  );
}

String solveCatalogPrompt(CatalogQuestion question) {
  final prompt = question.prompt;
  final numbers = RegExp(
    r'\d+',
  ).allMatches(prompt).map((m) => int.parse(m[0]!)).toList();
  const compass = '↑→↓←';
  final arrows = RegExp(
    '[↑→↓←]',
  ).allMatches(prompt).map((m) => compass.indexOf(m[0]!)).toList();
  switch (question.kind) {
    case PracticeKind.missing:
      return ((numbers[1] + numbers[2]) ~/ 2).toString();
    case PracticeKind.compare:
      return ['<', '=', '>'][1 +
          (numbers[0] * numbers[1]).compareTo(numbers[2])];
    case PracticeKind.percent:
      return (numbers.first * numbers.last ~/ 100).toString();
    case PracticeKind.ratio:
      return (numbers[2] * numbers[1] ~/ numbers[0]).toString();
    case PracticeKind.fraction:
      return question.labels.singleWhere((label) {
        final parts = label.split('/').map(int.parse).toList();
        return parts.first * numbers[1] * numbers[3] ==
            parts.last * (numbers[0] * numbers[3] + numbers[2] * numbers[1]);
      });
    case PracticeKind.intruder:
      return numbers
          .skip(1)
          .singleWhere((n) => n % numbers.first != 0)
          .toString();
    case PracticeKind.syllogism:
      final clauses = prompt.split('. ');
      final subject = clauses.first.substring(6).split(' termasuk ').first;
      final target = clauses[1].split(' termasuk ').last;
      return clauses[1].startsWith('Semua')
          ? 'Semua $subject termasuk $target.'
          : 'Tidak ada $subject yang termasuk $target.';
    case PracticeKind.deduction:
      final excluded = <String>{};
      final earliest = prompt.endsWith('awal?');
      for (final clue
          in prompt.split('. ').takeWhile((s) => !s.startsWith('Siapa'))) {
        final [a, relation, b] = clue.split(' ');
        excluded.add((relation == 'sebelum') == earliest ? b : a);
      }
      return question.labels.singleWhere((name) => !excluded.contains(name));
    case PracticeKind.shapes:
      return compass[(2 * arrows.last - arrows[arrows.length - 2]) % 4];
    case PracticeKind.analogy:
      return compass[(arrows[2] + arrows[1] - arrows[0]) % 4];
    case PracticeKind.mirror:
      final reflected = prompt.contains('vertikal') ? '↑←↓→' : '↓→↑←';
      return arrows.map((a) => reflected[a]).join(' ');
    case PracticeKind.odd:
      return question.labels.singleWhere((s) => s.runes.toSet().length > 1);
    case PracticeKind.clerical:
      final lines = prompt.split('\n');
      return (1 +
              List.generate(
                lines.first.length,
                (i) => i,
              ).singleWhere((i) => lines[0][i] != lines[1][i]))
          .toString();
    default:
      throw ArgumentError.value(question.kind);
  }
}
