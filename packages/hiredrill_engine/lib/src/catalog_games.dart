part of 'practice.dart';

final class CatalogQuestion implements PracticeQuestion {
  CatalogQuestion(
    this.kind,
    this.prompt,
    List<String> labels,
    List<int> choices,
    this.answer,
    this.reason,
  ) : labels = List.unmodifiable(labels),
      choices = List.unmodifiable(choices);
  final PracticeKind kind;
  final String prompt, reason;
  final List<String> labels;
  @override
  final List<int> choices;
  @override
  final int answer;
  @override
  String get fingerprint => '${kind.testId}:$prompt';
  @override
  Map<String, Object> toJson() => {
    'family': kind.name,
    'prompt': prompt,
    'labels': labels,
    'choices': choices,
    'answer': answer,
    'reason': reason,
  };
}

PracticeSession<CatalogQuestion> generateCatalogGame(
  PracticeKind kind,
  int seed,
  int level,
  List<String> recent,
) {
  if (kind == PracticeKind.rapid) {
    RangeError.checkValueInInterval(seed, 1, 2147483646);
    final tier = Difficulty.forLevel(level).tier;
    final random = SeededRandom.derive('rapid/1/$level/$seed');
    final digits = List.generate(practiceLength + 1, (_) => random.below(10));
    return PracticeSession._(kind, seed, level, [
      for (var row = 0; row < practiceLength; row++)
        _columnPair(digits, row, tier),
    ]);
  }
  return _generateSession(kind, seed, level, recent, [
    kind,
  ], (_, key) => catalogExample(kind, SeededRandom.derive(key), level));
}

CatalogQuestion _columnPair(List<int> digits, int row, int tier) {
  final start = (row - tier ~/ 2).clamp(0, digits.length - 2);
  final end = (row + 2 + tier ~/ 2).clamp(0, digits.length);
  final column = [
    for (var i = start; i < end; i++)
      '${i == row || i == row + 1 ? "→" : "  "}   ${digits[i]}',
  ].join('\n');
  final sum = digits[row] + digits[row + 1];
  return CatalogQuestion(
    PracticeKind.rapid,
    'Pasangan ${row + 1} · Jumlahkan digit bertanda panah. Pilih angka satuannya.\n$column',
    List.generate(10, (i) => '$i'),
    List.generate(10, (i) => i),
    sum % 10,
    '${digits[row]} + ${digits[row + 1]} = $sum.',
  );
}

CatalogQuestion catalogExample(
  PracticeKind kind,
  SeededRandom random,
  int level,
) {
  final tier = Difficulty.forLevel(level).tier;
  final a = 2 + random.below(8 * tier), b = 2 + random.below(5 * tier);
  CatalogQuestion options(String prompt, List<String> labels, String reason) {
    final choices = List.generate(labels.length, (i) => i);
    random.shuffle(choices);
    return CatalogQuestion(kind, prompt, labels, choices, 0, reason);
  }

  CatalogQuestion number(String prompt, int value, String reason) =>
      options(prompt, [
        for (final n in [value, value + 1, value - 1, value + 2]) '$n',
      ], reason);
  const arrows = ['↑', '→', '↓', '←'];
  final direction = random.below(4);
  final steps = 1 + random.below(3);
  final letters = List.generate(
    5,
    (i) => String.fromCharCode(65 + random.below(26)),
  );
  final code = letters.join();
  switch (kind) {
    case PracticeKind.missing:
      return number(
        '$a, ${a + b}, ?, ${a + 3 * b}',
        a + 2 * b,
        'Setiap langkah bertambah $b.',
      );
    case PracticeKind.compare:
      final change = random.below(3) - 1;
      final right = a * b + change;
      final correct = change == 0
          ? '='
          : change > 0
          ? '<'
          : '>';
      return options('$a × $b   ?   $right', [
        correct,
        ...['<', '=', '>'].where((s) => s != correct),
      ], 'Hasil perkalian adalah ${a * b}.');
    case PracticeKind.percent:
      final percent = b * 5;
      return number(
        '$percent% dari ${a * 20}',
        a * b,
        'Kalikan ${a * 20} dengan $percent lalu bagi 100.',
      );
    case PracticeKind.ratio:
      return number(
        'Rasio merah dan biru adalah $a : $b. Jika ada ${a * steps} merah, berapa biru?',
        b * steps,
        'Kedua bagian dikalikan $steps.',
      );
    case PracticeKind.fraction:
      final den = a + b + 1;
      return options('$a/$den + $b/$den', [
        for (final n in [a + b, a + b - 1, a + b + 1, a + b + 2]) '$n/$den',
      ], 'Penyebut sama. Jumlahkan pembilangnya.');
    case PracticeKind.intruder:
      final values = [a * b, (a + 1) * b, (a + 2) * b, (a + 3) * b + 1];
      final shown = values.toList();
      random.shuffle(shown);
      return options('Mana yang bukan kelipatan $b?\n${shown.join('   ')}', [
        for (final n in values.reversed) '$n',
      ], '${values.last} bersisa 1 saat dibagi $b.');
    case PracticeKind.syllogism:
      final groups = [
        'anggota tim biru',
        'anggota tim emas',
        'pelukis',
        'perenang',
        'relawan',
        'pelari',
        'penulis',
        'pemandu',
      ];
      random.shuffle(groups);
      final [x, y, z, ...] = groups;
      final disjoint = random.below(2) == 0;
      final first = 'Semua $x termasuk $y.';
      final second = disjoint
          ? 'Tidak ada $y yang termasuk $z.'
          : 'Semua $y termasuk $z.';
      return options('$first $second Apa yang pasti benar?', [
        disjoint ? 'Tidak ada $x yang termasuk $z.' : 'Semua $x termasuk $z.',
        'Semua $z termasuk $x.',
        'Setiap $y termasuk $x.',
        'Ada $z yang termasuk $x.',
      ], 'Ikuti hubungan dari "$x" melalui "$y" ke "$z".');
    case PracticeKind.deduction:
      final names = [
        'Ayu',
        'Bima',
        'Citra',
        'Dani',
        'Eka',
        'Fina',
        'Gita',
        'Hadi',
      ];
      random.shuffle(names);
      final chain = names.take(3 + tier ~/ 2).toList();
      final clues = [
        for (var i = 1; i < chain.length; i++)
          random.below(2) == 0
              ? '${chain[i - 1]} sebelum ${chain[i]}.'
              : '${chain[i]} setelah ${chain[i - 1]}.',
      ];
      random.shuffle(clues);
      final first = random.below(2) == 0;
      return options(
        '${clues.join(" ")} Siapa paling ${first ? "awal" : "akhir"}?',
        first ? chain : chain.reversed.toList(),
        'Urutannya ${chain.join(" → ")}.',
      );
    case PracticeKind.shapes:
    case PracticeKind.analogy:
    case PracticeKind.mirror:
      final forward = random.below(2) == 0 ? 1 : -1;
      final start = arrows[direction];
      final base = random.below(4);
      final count = 3 + random.below(4);
      final reflected = kind == PracticeKind.mirror;
      final vertical = random.below(2) == 0;
      final before = List.generate(count, (_) => random.below(4));
      final target = reflected
          ? before.map((v) => arrows[(vertical ? -v : 2 - v) % 4]).join(' ')
          : kind == PracticeKind.shapes
          ? arrows[(direction + count * forward) % 4]
          : arrows[(base + steps) % 4];
      final prompt = reflected
          ? 'Cerminkan tiap panah pada sumbu ${vertical ? "vertikal" : "horizontal"}.\n${before.map((v) => arrows[v]).join(' ')}'
          : kind == PracticeKind.shapes
          ? 'Lanjutkan rotasi satu langkah.\n${List.generate(count, (i) => arrows[(direction + i * forward) % 4]).join('   ')}   ?'
          : '$start menjadi ${arrows[(direction + steps) % 4]}. Dengan rotasi yang sama, ${arrows[base]} menjadi apa?';
      return options(
        prompt,
        [
          target,
          for (final offset in [1, 2, 3])
            target
                .split(' ')
                .map((s) => arrows[(arrows.indexOf(s) + offset) % 4])
                .join(' '),
        ],
        reflected
            ? 'Balik arah tegak lurus sumbu cermin.'
            : 'Terapkan rotasi yang sama pada panah berikutnya.',
      );
    case PracticeKind.odd:
      final figures = ['●', '■', '▲', '◆'];
      random.shuffle(figures);
      final copies = 2 + random.below(4);
      final rows = [for (final f in figures) List.filled(copies, f).join()];
      rows[0] = rows[0].substring(1) + figures[1];
      final shown = rows.toList();
      random.shuffle(shown);
      return options(
        'Kelompok mana yang berisi dua bentuk berbeda?\n${shown.join('    ')}',
        rows,
        'Tiga kelompok lain mengulang satu bentuk.',
      );
    case PracticeKind.rapid:
      return _columnPair(List.generate(11, (_) => random.below(10)), 0, tier);
    case PracticeKind.clerical:
      final pos = random.below(5);
      final changed = [...letters];
      changed[pos] = String.fromCharCode(
        65 + (letters[pos].codeUnitAt(0) - 65 + 1) % 26,
      );
      return number(
        '$code\n${changed.join()}\nPada posisi berapa kode berbeda?',
        pos + 1,
        '${letters[pos]} berubah menjadi ${changed[pos]}.',
      );
    case PracticeKind.words:
      const pairs = {
        'cepat': 'lekas',
        'pandai': 'cerdas',
        'sukar': 'sulit',
        'senang': 'gembira',
        'indah': 'elok',
        'hemat': 'irit',
        'letih': 'lelah',
        'tenang': 'tenteram',
        'luas': 'lapang',
        'usang': 'lawas',
        'cermat': 'teliti',
        'singkat': 'pendek',
        'kekal': 'abadi',
        'sepi': 'sunyi',
        'giat': 'rajin',
        'dusta': 'bohong',
        'tepat': 'akurat',
        'ganjil': 'aneh',
        'rampung': 'selesai',
        'lapar': 'keroncongan',
      };
      final keys = pairs.keys.toList();
      random.shuffle(keys);
      final word = keys.first;
      return options('Pilih kata yang paling dekat maknanya dengan “$word”.', [
        for (final k in keys.take(4)) pairs[k]!,
      ], 'Dalam pilihan ini, “${pairs[word]}” paling dekat dengan “$word”.');
    default:
      throw ArgumentError.value(kind);
  }
}
