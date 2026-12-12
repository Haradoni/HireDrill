part of 'practice.dart';

PracticeSession<PracticeQuestion> _restoreSession(
  String snapshot,
  List<int?> responses,
) {
  final data = jsonDecode(snapshot) as Map<String, dynamic>;
  final kind = PracticeKind.values.firstWhere(
    (kind) => kind.testId == data['testId'],
  );
  if (data['generatorVersion'] != 1 ||
      data['profileVersion'] != 1 ||
      data['scoringVersion'] != 1) {
    throw const FormatException('Unsupported practice snapshot.');
  }
  final items = (data['items'] as List).cast<Map<String, dynamic>>();
  if (items.length != practiceLength || responses.length > items.length) {
    throw const FormatException('Incorrect practice snapshot length.');
  }
  final session = PracticeSession<PracticeQuestion>._(
    kind,
    data['seed'] as int,
    data['level'] as int,
    items.map((item) => _restoreItem(kind, item)).toList(),
  );
  for (var i = 0; i < responses.length; i++) {
    session.submit(i, responses[i]);
  }
  return session;
}

PracticeQuestion _restoreItem(PracticeKind kind, Map<String, dynamic> item) {
  final family = item['family'] as String;
  final choices = (item['choices'] as List).cast<int>();
  final answer = item['answer'] as int;
  return switch (kind) {
    PracticeKind.numbers => SequenceQuestion._(
      SequenceFamily.values.byName(family),
      (item['terms'] as List).cast<int?>(),
      choices,
      answer,
      item['ruleValue'] as int,
    ),
    PracticeKind.arithmetic => ArithmeticQuestion._(
      ArithmeticFamily.values.byName(family),
      _restoreExpression(item['expression'] as List),
      item['target'] as int?,
      answer,
      choices,
    ),
    PracticeKind.letters => LetterQuestion._(
      LetterFamily.values.byName(family),
      item['wrap'] as bool,
      (item['terms'] as List).cast<int?>(),
      (item['rule'] as List).cast<int>(),
      answer,
      choices,
    ),
    PracticeKind.rotation => RotationQuestion._(
      RotationFamily.values.byName(family),
      item['shape'] as int,
      (item['turns'] as List).cast<int>(),
      choices,
      answer,
    ),
    PracticeKind.characters => CharacterQuestion._(
      CharacterFamily.values.byName(family),
      item['reference'] as String,
      item['sample'] as String,
      choices,
      answer,
    ),
    _ => CatalogQuestion(
      kind,
      item['prompt'] as String,
      (item['labels'] as List).cast<String>(),
      choices,
      answer,
      item['reason'] as String,
    ),
  };
}

Expression _restoreExpression(List<dynamic> node) => node.length == 1
    ? Operand(node.single as int?)
    : Binary(
        Operation.values.byName(node[0] as String),
        _restoreExpression(node[1] as List),
        _restoreExpression(node[2] as List),
      );
