part of 'practice.dart';

const figureSide = 5;
const _figureCells = figureSide * figureSide;
const _edge = figureSide - 1;

enum RotationFamily { clockwise, halfTurn, counterclockwise, combined }

bool validRotation(int shape, List<int> turns, List<int> choices, int answer) {
  if (shape <= 0 ||
      shape >= 1 << _figureCells ||
      turns.isEmpty ||
      turns.length > 2 ||
      turns.any((turn) => !const [-1, 1, 2].contains(turn)) ||
      choices.length != 4 ||
      choices.toSet().length != 4) {
    return false;
  }
  int rotated(int quarterTurns) {
    var picture = 0;
    for (var row = 0; row < figureSide; row++) {
      for (var col = 0; col < figureSide; col++) {
        final (sourceRow, sourceCol) = switch (quarterTurns) {
          0 => (row, col),
          1 => (_edge - col, row),
          2 => (_edge - row, _edge - col),
          _ => (col, _edge - row),
        };
        if (shape & (1 << (sourceRow * figureSide + sourceCol)) != 0) {
          picture |= 1 << (row * figureSide + col);
        }
      }
    }
    return picture;
  }

  final orbit = [for (var turns = 0; turns < 4; turns++) rotated(turns)];
  final total = turns.fold(0, (sum, turn) => sum + turn) % 4;
  return orbit.toSet().length == 4 &&
      choices.every(orbit.contains) &&
      orbit[total] == answer;
}

final class RotationQuestion implements PracticeQuestion {
  RotationQuestion._(
    this.family,
    this.shape,
    List<int> turns,
    List<int> choices,
    this.answer,
  ) : turns = List.unmodifiable(turns),
      choices = List.unmodifiable(choices);

  final RotationFamily family;
  final int shape;
  final List<int> turns;
  @override
  final List<int> choices;
  @override
  final int answer;

  @override
  String get fingerprint =>
      '${PracticeKind.rotation.testId}:$shape:${turns.join(',')}';

  @override
  Map<String, Object> toJson() => {
    'family': family.name,
    'shape': shape,
    'turns': turns,
    'choices': choices,
    'answer': answer,
  };
}

PracticeSession<RotationQuestion> generateRotation({
  required int seed,
  required int level,
  List<String> recent = const [],
}) {
  final tier = Difficulty.forLevel(level).tier;
  return _generateSession(
    PracticeKind.rotation,
    seed,
    level,
    recent,
    RotationFamily.values.take(switch (tier) {
      1 => 1,
      2 => 2,
      3 => 3,
      _ => 4,
    }).toList(),
    (family, key) => _rotationCandidate(tier, family, key),
  );
}

RotationQuestion? _rotationCandidate(
  int tier,
  RotationFamily family,
  String key,
) {
  final random = SeededRandom.derive('$key/parameters');
  final cells = <(int, int)>{(2, 2)};
  final length = 3 + tier + random.below(2);
  while (cells.length < length) {
    final neighbors = <(int, int)>{
      for (final (row, col) in cells) ...[
        if (row > 0) (row - 1, col),
        if (row < _edge) (row + 1, col),
        if (col > 0) (row, col - 1),
        if (col < _edge) (row, col + 1),
      ],
    }.difference(cells).toList();
    cells.add(neighbors[random.below(neighbors.length)]);
  }
  final turns = switch (family) {
    RotationFamily.clockwise => [1],
    RotationFamily.halfTurn => [2],
    RotationFamily.counterclockwise => [-1],
    RotationFamily.combined => random.below(2) == 0 ? [2, 1] : [2, -1],
  };
  final orbit = <int>[];
  var points = cells;
  for (var i = 0; i < 4; i++) {
    orbit.add(
      points.fold(
        0,
        (mask, cell) => mask | (1 << (cell.$1 * figureSide + cell.$2)),
      ),
    );
    points = {for (final (row, col) in points) (col, _edge - row)};
  }
  final shape = orbit.first;
  final answer = orbit[turns.fold(0, (sum, turn) => sum + turn) % 4];
  if (!validRotation(shape, turns, orbit, answer)) return null;
  SeededRandom.derive('$key/options').shuffle(orbit);
  return RotationQuestion._(family, shape, turns, orbit, answer);
}
