import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart'
    show OutlinedButton, Theme, TextField;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:hiredrill/app/hire_drill_app.dart';
import 'package:hiredrill/data/onboarding_preferences.dart';
import 'package:hiredrill_engine/hiredrill_engine.dart';

import 'support/memory_practice_store.dart';

class _Preferences implements OnboardingStore {
  OnboardingPreferences? value;
  bool failWrites = false;

  @override
  Future<OnboardingPreferences?> readOnboarding() async => value;

  @override
  Future<void> saveOnboarding(OnboardingPreferences preferences) async {
    if (failWrites) throw Exception('Test write failure');
    value = preferences;
  }
}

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
  Future<void> press(WidgetTester tester, String label) async {
    final target = find.text(label).first;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('survey choices keep their bounds on mouse hover', (
    tester,
  ) async {
    await tester.pumpWidget(
      HireDrillApp(store: MemoryPracticeStore(), onboarding: _Preferences()),
    );
    await tester.pumpAndSettle();
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await press(tester, 'Lanjut');
    for (final label in ['BUMN', 'Deret angka', '20 menit']) {
      final choice = find.widgetWithText(OutlinedButton, label);
      await tester.ensureVisible(choice);
      await tester.pumpAndSettle();
      final before = tester.getRect(choice);
      await mouse.moveTo(before.center);
      await tester.pumpAndSettle();
      expect(tester.getRect(choice), before, reason: label);
      await press(tester, label);
      await press(tester, 'Lanjut');
    }
  });

  testWidgets('survey saves multiple topics and starts at the catalog once', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 620);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final preferences = _Preferences();
    final practice = MemoryPracticeStore();
    Future<void> launch(int run) async {
      await tester.pumpWidget(
        HireDrillApp(
          key: ValueKey(run),
          store: practice,
          onboarding: preferences,
        ),
      );
      await tester.pumpAndSettle();
    }

    await launch(1);
    expect(find.text('Pilih latihan'), findsNothing);
    await press(tester, 'Lanjut');
    await press(tester, 'BUMN');
    await press(tester, 'Lanjut');
    await press(tester, 'Deret huruf');
    await press(tester, 'Rotasi gambar');
    await press(tester, 'Kembali');
    await press(tester, 'Lanjut');
    await press(tester, 'Lanjut');
    await press(tester, '20 menit');
    await press(tester, 'Lanjut');
    await tester.enterText(find.byType(TextField), 'Ayu');
    await press(tester, 'Mulai Latihan');
    expect(find.text('Pilih latihan'), findsOneWidget);
    expect(preferences.value?.name, 'Ayu');
    expect(preferences.value?.goal, RecruitmentGoal.bumn);
    expect(preferences.value?.topics, {
      PracticeKind.letters,
      PracticeKind.rotation,
    });
    expect(preferences.value?.dailyMinutes, 20);
    await launch(2);
    expect(find.text('Pilih latihan'), findsOneWidget);
    expect(find.text('Lewati'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('skip persists completion and write failure stays recoverable', (
    tester,
  ) async {
    final preferences = _Preferences()..failWrites = true;
    await tester.pumpWidget(
      HireDrillApp(store: MemoryPracticeStore(), onboarding: preferences),
    );
    await tester.pumpAndSettle();
    await press(tester, 'Lewati');
    expect(find.text('Pilih latihan'), findsNothing);
    expect(preferences.value, isNull);
    preferences.failWrites = false;
    await press(tester, 'Lewati');
    expect(find.text('Pilih latihan'), findsOneWidget);
    expect(preferences.value?.topics, isEmpty);
  });
  testWidgets('profile and display settings survive restart', (tester) async {
    final prefs = _Preferences()..value = OnboardingPreferences();
    Future<void> mount(int id) async {
      await tester.pumpWidget(
        HireDrillApp(
          key: ValueKey(id),
          store: MemoryPracticeStore(),
          onboarding: prefs,
        ),
      );
      await tester.pumpAndSettle();
    }

    await mount(1);
    await press(tester, 'Profil');
    await press(tester, 'Edit profil');
    await tester.enterText(find.byType(EditableText), 'Rani');
    await press(tester, 'CPNS');
    await press(tester, '30 menit');
    await press(tester, 'Simpan perubahan');
    expect(find.text('Hello, Rani'), findsOneWidget);
    final settings = find.byTooltip('Pengaturan tampilan');
    await tester.ensureVisible(settings);
    await tester.tap(settings);
    await tester.pumpAndSettle();
    await press(tester, 'Terang');
    await press(tester, 'Tampilkan streak');
    await press(tester, 'Pengingat latihan');
    await press(tester, 'Ingatkan di beranda');
    await press(tester, 'Simpan perubahan');
    await mount(2);
    expect(
      Theme.of(tester.element(find.text('Pilih latihan'))).brightness,
      Brightness.light,
    );
    expect(prefs.value!.reminder, isTrue);
    expect(find.text('Hello, Rani'), findsOneWidget);
    expect(find.text('Streak harian'), findsNothing);
    expect(prefs.value!.goal, RecruitmentGoal.cpns);
    expect(prefs.value!.dailyMinutes, 30);
  });
}
