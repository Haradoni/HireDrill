import 'package:hiredrill_engine/hiredrill_engine.dart';

import '../../l10n/app_strings.dart';

String practiceTitle(AppStrings strings, PracticeKind kind) => switch (kind) {
  PracticeKind.numbers => strings.sequence,
  PracticeKind.arithmetic => strings.arithmetic,
  PracticeKind.letters => strings.letters,
  PracticeKind.rotation => strings.rotation,
  PracticeKind.characters => strings.characters,
  _ => kind.title,
};
