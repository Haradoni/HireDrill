import 'package:hiredrill_engine/hiredrill_engine.dart' show CatalogQuestion;
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hiredrill/app/hire_drill_app.dart';
import 'package:hiredrill/features/practice/rotation_figure.dart';
import 'package:material_ui/material_ui.dart' show OutlinedButton, Slider;

import 'support/memory_practice_store.dart';

Future<void> press(WidgetTester tester, String label, {Finder? control}) async {
  final target = control ?? find.text(label).first;
  await tester.ensureVisible(target);
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(binding.platformDispatcher.clearAccessibilityFeaturesTestValue);
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await GoogleFonts.pendingFonts([
      GoogleFonts.inter(),
      GoogleFonts.inter(fontWeight: FontWeight.w700),
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
    ]);
  });

  testWidgets('an app restart resumes practice and history can be cleared', (
    tester,
  ) async {
    final store = MemoryPracticeStore();
    Future<void> mount(int run) async {
      await tester.pumpWidget(HireDrillApp(key: ValueKey(run), store: store));
      await tester.pumpAndSettle();
    }

    Future<void> level() async {
      await press(tester, 'Deret angka');
    }

    await mount(1);
    await level();
    await press(tester, 'Mulai latihan');
    await press(tester, 'Lewati soal');
    await press(tester, 'Soal berikutnya');
    await mount(2);
    await level();
    await press(tester, 'Mulai latihan');
    expect(find.text('Soal 2 dari 10'), findsOneWidget);
    for (var item = 2; item <= 10; item++) {
      await press(tester, 'Lewati soal');
      await press(tester, item == 10 ? 'Lihat hasil' : 'Soal berikutnya');
    }
    expect(find.text('+25 XP'), findsOneWidget);
    await mount(3);
    await press(tester, 'Profil');
    expect(find.text('Level profil 1'), findsOneWidget);
    expect(find.text('25 XP total'), findsOneWidget);
    expect(find.text('Progres mingguan'), findsOneWidget);
    await press(tester, 'Riwayat');
    expect(find.text('Riwayat latihan'), findsOneWidget);
    expect(find.text('Rekomendasi latihan'), findsOneWidget);
    await press(tester, 'Latih lagi');
    expect(find.text('Pilih kesulitan'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await press(tester, 'Deret angka · Tingkat 1');
    expect(find.text('0 dari 10 benar'), findsOneWidget);
    await press(tester, 'Kembali ke riwayat');
    await press(tester, 'Hapus semua riwayat');
    await press(tester, 'Hapus');
    expect(
      find.text('Selesaikan latihan untuk melihat hasilnya di sini.'),
      findsOneWidget,
    );
    expect(await store.history(), isEmpty);
    await press(tester, 'Profil');
    expect(find.text('0 XP total'), findsOneWidget);
  });

  testWidgets('timed sessions hide feedback and refuse a late submission', (
    tester,
  ) async {
    final store = MemoryPracticeStore();
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    var now = Duration.zero;
    await tester.pumpWidget(
      HireDrillApp(store: store, monotonicNow: () => now),
    );
    await tester.pumpAndSettle();
    await press(tester, 'Deret angka');
    await press(tester, 'Mulai mode berwaktu');
    expect(find.text('Sisa waktu 2:00'), findsOneWidget);
    await press(tester, 'Lewati soal');
    expect(find.text('Soal 2 dari 10'), findsOneWidget);
    expect(find.text('Dilewati'), findsNothing);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    now = const Duration(seconds: 45);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(find.text('Sisa waktu 1:15'), findsOneWidget);

    // Advance the clock without running the periodic tick before tapping.
    now = const Duration(minutes: 2);
    await press(tester, 'Lewati soal');
    expect(
      find.text(
        'Waktu habis. Soal yang belum dijawab dihitung sebagai dilewati.',
      ),
      findsOneWidget,
    );
    expect(find.text('0 kurang tepat · 10 dilewati'), findsOneWidget);
    expect((await store.history()).single.mode.name, 'timed');
  });

  for (final module in ['Rotasi gambar', 'Pencarian karakter']) {
    testWidgets('$module checks an answer and completes review and replay', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 620);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
      await tester.pumpAndSettle();
      await press(tester, module);
      await press(tester, 'Mulai latihan');
      if (module == 'Rotasi gambar') {
        final figures = tester.widgetList<RotationFigure>(
          find.byType(RotationFigure),
        );
        final original = figures.first.mask;
        final answer = [
          for (var i = 0; i < 25; i++)
            if (original & (1 << i) != 0) 1 << (i % 5 * 5 + 4 - i ~/ 5),
        ].reduce((a, b) => a | b);
        final choice = figures
            .skip(1)
            .toList()
            .indexWhere((figure) => figure.mask == answer);
        expect(choice, greaterThanOrEqualTo(0));
        await press(tester, 'Pilihan ${choice + 1}');
      } else {
        final strips = tester
            .widgetList<Semantics>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is Semantics &&
                    RegExp(
                      r'^[A-Z](, [A-Z]){3,4}$',
                    ).hasMatch(widget.properties.label ?? ''),
              ),
            )
            .toList();
        final original = strips.first.properties.label!.split(', ').toSet();
        final shown = strips.last.properties.label!.split(', ').toSet();
        final answer = original.difference(shown).single;
        await press(
          tester,
          answer,
          control: find.widgetWithText(OutlinedButton, answer),
        );
      }
      await press(tester, 'Periksa jawaban');
      expect(find.text('Benar'), findsOneWidget);
      await press(tester, 'Soal berikutnya');
      for (var i = 1; i < 10; i++) {
        await press(tester, 'Lewati soal');
        await press(tester, i == 9 ? 'Lihat hasil' : 'Soal berikutnya');
      }
      expect(find.text('1 dari 10 benar'), findsOneWidget);
      await press(tester, 'Soal 1 dari 10');
      expect(find.textContaining('Jawaban benar'), findsOneWidget);
      await press(tester, 'Ulangi tingkat');
      expect(find.text('Soal 1 dari 10'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  for (final (module, missingLabel) in [
    ('Aritmetika', 'angka yang hilang'),
    ('Deret huruf', 'huruf yang hilang'),
  ]) {
    testWidgets('$module submits, explains, reviews and replays', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 680);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
      await tester.pumpAndSettle();
      await press(tester, module);
      await press(tester, 'Mulai latihan');
      String readPrompt() => tester
          .widget<Semantics>(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Semantics &&
                  (widget.properties.label?.endsWith(missingLabel) ?? false),
            ),
          )
          .properties
          .label!;
      final first = readPrompt();
      final answer = switch (module) {
        'Aritmetika' => _arithmeticAnswer(first),
        _ => _letterAnswer(first),
      };
      await press(
        tester,
        answer,
        control: find.widgetWithText(OutlinedButton, answer),
      );
      await press(tester, 'Periksa jawaban');
      expect(find.text('Benar'), findsOneWidget);
      expect(find.text('Jawaban benar $answer'), findsOneWidget);
      await press(tester, 'Soal berikutnya');
      for (var index = 1; index < 10; index++) {
        await press(tester, 'Lewati soal');
        await press(tester, index == 9 ? 'Lihat hasil' : 'Soal berikutnya');
      }
      expect(find.text('1 dari 10 benar'), findsOneWidget);
      await press(tester, 'Soal 1 dari 10');
      expect(find.text('Jawaban Anda $answer'), findsOneWidget);
      await press(tester, 'Ulangi tingkat');
      expect(readPrompt(), isNot(first));
      expect(tester.takeException(), isNull);
    });
  }

  for (final game in ['Tes Koran', 'Kata serupa']) {
    testWidgets('$game completes through the catalog and grants XP', (
      tester,
    ) async {
      final store = MemoryPracticeStore();
      await tester.pumpWidget(HireDrillApp(store: store));
      await tester.pumpAndSettle();
      await press(tester, game);
      final rapid = game == 'Tes Koran';
      await press(tester, rapid ? 'Mulai mode berwaktu' : 'Mulai latihan');
      for (var i = 0; i < 10; i++) {
        final session = await store.read(store.entries.keys.last);
        final item = session.questions[i] as CatalogQuestion;
        final answer = item.labels[item.answer];
        final answerButton = find.widgetWithText(OutlinedButton, answer);
        await press(tester, answer, control: answerButton);
        if (!rapid) {
          await press(tester, 'Periksa jawaban');
          await press(tester, i == 9 ? 'Lihat hasil' : 'Soal berikutnya');
        }
      }
      expect(find.text('10 dari 10 benar'), findsOneWidget);
      expect(find.text('+25 XP'), findsOneWidget);
      expect((await store.history()).single.correct, 10);
    });
  }

  testWidgets('eight correct answers unlock the next level', (tester) async {
    await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
    await tester.pumpAndSettle();
    await press(tester, 'Deret angka');
    await press(tester, 'Mulai latihan');

    for (var index = 0; index < 10; index++) {
      if (index < 8) {
        final strip = tester.widget<Semantics>(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                (widget.properties.label?.endsWith(', angka yang hilang') ??
                    false),
          ),
        );
        final visible = strip.properties.label!
            .split(', ')
            .take(4)
            .map(int.parse);
        final answer = visible.last + visible.last - visible.elementAt(2);
        await press(tester, '$answer');
        await press(tester, 'Periksa jawaban');
        expect(find.text('Benar'), findsOneWidget);
      } else {
        await press(tester, 'Lewati soal');
      }
      await press(tester, index == 9 ? 'Lihat hasil' : 'Soal berikutnya');
    }

    expect(find.text('8 dari 10 benar'), findsOneWidget);
    expect(find.text('Tingkat 2 terbuka.'), findsOneWidget);
    await press(tester, 'Kembali ke tingkat');
    expect(find.text('Mulai latihan'), findsOneWidget);
  });

  testWidgets(
    'keyboard opens the first level and cancelling exit keeps the item',
    (tester) async {
      await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      await press(tester, 'Mulai latihan');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Akhiri latihan?'), findsOneWidget);
      await press(tester, 'Lanjut latihan');
      expect(find.text('Soal 1 dari 10'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await press(tester, 'Akhiri latihan');
      expect(find.text('Pilih kesulitan'), findsOneWidget);
    },
  );

  testWidgets('complete, review and replay at large text on a narrow screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
    await tester.pumpAndSettle();

    final navigationSemantics = tester.ensureSemantics();
    try {
      await press(tester, 'Profil', control: find.bySemanticsLabel('Profil'));
      expect(find.text('0 XP total'), findsOneWidget);
      await tester.ensureVisible(find.text('Progres mingguan'));
      await tester.pumpAndSettle();
      expect(find.text('Progres mingguan').hitTestable(), findsOneWidget);
      await press(tester, 'Latihan', control: find.bySemanticsLabel('Latihan'));
    } finally {
      navigationSemantics.dispose();
    }
    await press(tester, 'Deret angka');
    await press(tester, 'Mulai latihan');
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      expect(
        find.bySemanticsLabel(RegExp('angka yang hilang')),
        findsOneWidget,
      );
    } finally {
      semantics.dispose();
    }
    for (var i = 0; i < 10; i++) {
      await press(tester, 'Lewati soal');
      await press(tester, i == 9 ? 'Lihat hasil' : 'Soal berikutnya');
    }
    expect(find.text('0 dari 10 benar'), findsOneWidget);
    expect(find.text('+25 XP'), findsOneWidget);
    await press(tester, 'Soal 1 dari 10');
    expect(find.textContaining('Jawaban benar'), findsOneWidget);
    await press(tester, 'Ulangi tingkat');
    expect(find.text('Soal 1 dari 10'), findsOneWidget);
    expect(find.text('Angka mana yang melengkapi deret?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'jump ahead then fail a higher challenge without losing progress',
    (tester) async {
      final store = MemoryPracticeStore();
      await tester.pumpWidget(HireDrillApp(store: store));
      await tester.pumpAndSettle();
      await press(tester, 'Deret angka');
      for (final level in [9, 17]) {
        tester.widget<Slider>(find.byType(Slider)).onChanged!(
          level == 9 ? 1 : 2,
        );
        await tester.pumpAndSettle();
        await press(tester, 'Mulai latihan');
        final session = await store.read(store.entries.keys.last);
        for (var i = 0; i < 10; i++) {
          if (level == 9 && i < 8) {
            await press(tester, session.questions[i].answer.toString());
            await press(tester, 'Periksa jawaban');
          } else {
            await press(tester, 'Lewati soal');
          }
          await press(tester, i == 9 ? 'Lihat hasil' : 'Soal berikutnya');
        }
        await press(tester, 'Kembali ke tingkat');
        expect(find.text('Pilih kesulitan'), findsOneWidget);
        expect((await store.unlockedLevels()).values.single, 10);
      }
    },
  );
}

String _arithmeticAnswer(String prompt) {
  final [a, operation, b, ...] = prompt.split(' ');
  final first = int.parse(a);
  final second = int.parse(b);
  return (operation == 'tambah' ? first + second : first - second).toString();
}

String _letterAnswer(String prompt) {
  final visible = prompt.split(', ');
  final penultimate = visible[3].codeUnitAt(0);
  final last = visible[4].codeUnitAt(0);
  return String.fromCharCode(2 * last - penultimate);
}
