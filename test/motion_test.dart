import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hiredrill/app/hire_drill_motion.dart';
import 'package:hiredrill/app/hire_drill_app.dart';
import 'support/memory_practice_store.dart';
import 'package:google_fonts/google_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await GoogleFonts.pendingFonts([
      GoogleFonts.inter(),
      GoogleFonts.inter(fontWeight: FontWeight.w700),
      GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
    ]);
  });
  testWidgets(
    'press recovery can be interrupted and reduced motion stays still',
    (tester) async {
      int taps = 0;
      Future<void> mount(bool reduced) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Center(
            child: Tactile(
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
                child: const SizedBox.square(dimension: 60),
              ),
            ),
          ),
        ),
      );
      double scale() => tester
          .widget<ScaleTransition>(find.byType(ScaleTransition))
          .scale
          .value;
      await mount(false);
      final gesture = await tester.startGesture(
        tester.getCenter(find.byType(Tactile)),
      );
      await tester.pump();
      await tester.pump(Motion.press);
      expect(scale(), closeTo(.97, .001));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.byType(Tactile));
      expect(taps, 2);
      await tester.pumpAndSettle();
      expect(scale(), closeTo(1, .001));
      await mount(true);
      await tester.tap(find.byType(Tactile));
      expect(scale(), 1);
      expect(taps, 3);
    },
  );
  testWidgets(
    'reversing a step keeps its position and transfers input immediately',
    (tester) async {
      var tapped = -1;
      Future<void> show(int index, {bool reduced = false}) => tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SideBySide(
              fill: true,
              index: index,
              child: GestureDetector(
                key: ValueKey('step$index'),
                behavior: HitTestBehavior.opaque,
                onTap: () => tapped = index,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ),
      );
      final first = find.byKey(const ValueKey('step0'));
      await show(0);
      await show(1);
      await tester.pump(const Duration(milliseconds: 50));
      final x = tester.getTopLeft(first).dx;
      expect(x, lessThan(0));
      await tester.tapAt(const Offset(100, 100));
      expect(tapped, 1);
      await show(0);
      expect(tester.getTopLeft(first).dx, closeTo(x, .01));
      await tester.tapAt(const Offset(100, 100));
      expect(tapped, 0);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('step1')), findsNothing);
      await show(1, reduced: true);
      expect(first, findsNothing);
      expect(tester.getTopLeft(find.byKey(const ValueKey('step1'))).dx, 0);
    },
  );
  for (final width in [360.0, 1280.0]) {
    testWidgets(
      'rapid tab selection settles on the last destination at $width',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(width, 800);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(HireDrillApp(store: MemoryPracticeStore()));
        await tester.pumpAndSettle();
        for (final label in ['Riwayat', 'Profil', 'Riwayat']) {
          await tester.tap(find.text(label).last);
          await tester.pump(const Duration(milliseconds: 45));
        }
        await tester.pumpAndSettle();
        expect(find.text('Riwayat latihan'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
