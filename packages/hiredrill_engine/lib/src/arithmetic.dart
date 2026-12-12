part of 'practice.dart';

enum Operation {
  plus('+', 1),
  minus('−', 1),
  times('×', 2),
  divide('÷', 2);

  const Operation(this.symbol, this.precedence);
  final String symbol;
  final int precedence;
}

enum ArithmeticFamily {
  addition,
  subtraction,
  multiplication,
  division,
  precedence,
  brackets,
  missing,
}

sealed class Expression {
  const Expression();
  List<String> tokens({int? fill});
  Object toJson();
}

final class Operand extends Expression {
  const Operand(this.value);
  final int? value;

  @override
  List<String> tokens({int? fill}) => [(value ?? fill)?.toString() ?? '?'];

  @override
  Object toJson() => [value];
}

final class Binary extends Expression {
  const Binary(this.operation, this.left, this.right);
  final Operation operation;
  final Expression left;
  final Expression right;

  @override
  List<String> tokens({int? fill}) => [
    ..._childTokens(left, fill, operation.precedence),
    operation.symbol,
    ..._childTokens(right, fill, operation.precedence + 1),
  ];

  static List<String> _childTokens(
    Expression expression,
    int? fill,
    int threshold,
  ) {
    final tokens = expression.tokens(fill: fill);
    if (expression is Binary && expression.operation.precedence < threshold) {
      return ['(', ...tokens, ')'];
    }
    return tokens;
  }

  @override
  Object toJson() => [operation.name, left.toJson(), right.toJson()];
}

const _arithmeticLimit = 10000;

bool _bounded(int value) =>
    -_arithmeticLimit <= value && value <= _arithmeticLimit;

int _holes(Expression expression) => switch (expression) {
  Operand(:final value) => value == null ? 1 : 0,
  Binary(:final left, :final right) => _holes(left) + _holes(right),
};

int? _evaluate(Expression expression, int fill) {
  if (expression case Operand(:final value)) {
    final actual = value ?? fill;
    return _bounded(actual) ? actual : null;
  }
  final Binary(:operation, :left, :right) = expression as Binary;
  final a = _evaluate(left, fill);
  final b = _evaluate(right, fill);
  if (a == null || b == null) return null;
  final answer = switch (operation) {
    Operation.plus => a + b,
    Operation.minus => a - b,
    Operation.times => a * b,
    Operation.divide => b != 0 && a % b == 0 ? a ~/ b : null,
  };
  return answer != null && _bounded(answer) ? answer : null;
}

/// Evaluates the expression tree and checks each offered substitution.
bool validArithmetic(
  Expression expression,
  List<int> choices,
  int answer, {
  int? target,
}) {
  if (choices.length != 4 ||
      choices.toSet().length != 4 ||
      !choices.contains(answer) ||
      !choices.every(_bounded) ||
      _holes(expression) != (target == null ? 0 : 1)) {
    return false;
  }
  if (target == null) return _evaluate(expression, 0) == answer;
  if (!_bounded(target)) return false;
  return choices.every(
    (choice) => (_evaluate(expression, choice) == target) == (choice == answer),
  );
}

final class ArithmeticQuestion implements PracticeQuestion {
  ArithmeticQuestion._(
    this.family,
    this.expression,
    this.target,
    this.answer,
    List<int> choices,
  ) : choices = List.unmodifiable(choices);

  final ArithmeticFamily family;
  final Expression expression;
  final int? target;
  @override
  final int answer;
  @override
  final List<int> choices;

  List<String> get prompt => [
    ...expression.tokens(),
    '=',
    target?.toString() ?? '?',
  ];

  List<String> get solution => [
    ...expression.tokens(fill: answer),
    '=',
    (target ?? answer).toString(),
  ];

  @override
  String get fingerprint =>
      '${PracticeKind.arithmetic.testId}:${prompt.join()}';

  @override
  Map<String, Object> toJson() => {
    'family': family.name,
    'expression': expression.toJson(),
    if (target != null) 'target': target!,
    'answer': answer,
    'choices': choices,
  };
}

PracticeSession<ArithmeticQuestion> generateArithmetic({
  required int seed,
  required int level,
  List<String> recent = const [],
}) {
  final tier = Difficulty.forLevel(level).tier;
  const families = ArithmeticFamily.values;
  return _generateSession(
    PracticeKind.arithmetic,
    seed,
    level,
    recent,
    families.take(switch (tier) {
      1 => 2,
      2 => 4,
      3 => 5,
      _ => 7,
    }).toList(),
    (family, key) => _arithmeticCandidate(tier, family, key),
  );
}

ArithmeticQuestion? _arithmeticCandidate(
  int tier,
  ArithmeticFamily family,
  String key,
) {
  final random = SeededRandom.derive('$key/parameters');
  final a = 2 + random.below(tier * 8);
  final b = 2 + random.below(tier * 4);
  final c = 2 + random.below(tier + 4);
  final left = Operand(a);
  final right = Operand(b);
  final third = Operand(c);
  const plus = Operation.plus;
  const minus = Operation.minus;
  const times = Operation.times;
  const divide = Operation.divide;
  final (expression, answer, target, mistake) = switch (family) {
    ArithmeticFamily.addition => (
      Binary(plus, Operand(a <= b ? a : b), Operand(a <= b ? b : a)),
      a + b,
      null,
      a - b,
    ),
    ArithmeticFamily.subtraction =>
      tier <= 2
          ? (Binary(minus, Operand(a + b), right), a, null, a + 2 * b)
          : (Binary(minus, left, right), a - b, null, a + b),
    ArithmeticFamily.multiplication => (
      Binary(times, Operand(a <= b ? a : b), Operand(a <= b ? b : a)),
      a * b,
      null,
      a + b,
    ),
    ArithmeticFamily.division => (
      Binary(divide, Operand(a * b), right),
      a,
      null,
      a * b - b,
    ),
    ArithmeticFamily.precedence => (
      Binary(plus, left, Binary(times, right, third)),
      a + b * c,
      null,
      (a + b) * c,
    ),
    ArithmeticFamily.brackets => (
      Binary(times, Binary(minus, left, right), third),
      (a - b) * c,
      null,
      a - b * c,
    ),
    ArithmeticFamily.missing =>
      random.below(2) == 0
          ? (Binary(plus, const Operand(null), right), a, a + b, a + 2 * b)
          : (Binary(divide, Operand(a * b), const Operand(null)), b, a, a * b),
  };
  final wrong =
      <int>{
            mistake,
            answer - 1,
            answer + 1,
            answer + 2,
            answer - 2,
            answer + 3,
            answer + c,
            answer - c,
          }
          .where(
            (value) =>
                value != answer &&
                _bounded(value) &&
                ((tier > 2 && target == null) || value >= 0),
          )
          .toList();
  SeededRandom.derive('$key/distractors').shuffle(wrong);
  final choices = [answer, ...wrong.take(3)];
  if (!validArithmetic(expression, choices, answer, target: target))
    return null;
  SeededRandom.derive('$key/options').shuffle(choices);
  return ArithmeticQuestion._(family, expression, target, answer, choices);
}
