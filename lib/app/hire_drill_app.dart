import 'hire_drill_surfaces.dart';
import 'hire_drill_type.dart';
import 'package:material_ui/material_ui.dart';

import '../data/onboarding_preferences.dart';
import '../features/onboarding/onboarding.dart';
import '../features/practice/practice_catalog.dart';
import '../data/practice_store.dart';
import '../l10n/app_strings.dart';

class HireDrillApp extends StatefulWidget {
  const HireDrillApp({
    super.key,
    required this.store,
    this.monotonicNow,
    this.onboarding,
  });

  final PracticeStore store;
  final Duration Function()? monotonicNow;
  final OnboardingStore? onboarding;

  @override
  State<HireDrillApp> createState() => _AppState();
}

class _AppState extends State<HireDrillApp> {
  bool light = false;
  ThemeData _theme(Brightness brightness) {
    const charcoal = Color(0xff090a0c);
    const ivory = Color(0xfff4f6fa);
    const lime = Color(0xff85baff);
    final dark = brightness == Brightness.dark;
    final colors = ColorScheme.fromSeed(seedColor: lime, brightness: brightness)
        .copyWith(
          surface: dark ? charcoal : ivory,
          onSurface: dark ? ivory : charcoal,
          primary: dark ? lime : const Color(0xff1557b5),
          onPrimary: dark ? charcoal : ivory,
          surfaceContainerHighest: dark
              ? const Color(0xff303237)
              : const Color(0xffdee4ee),
          onSurfaceVariant: dark
              ? const Color(0xffbac4d4)
              : const Color(0xff455065),
        );
    final type = ThemeData(
      brightness: brightness,
    ).textTheme.apply(fontFamily: HireDrillType.body().fontFamily);
    TextStyle title(double size) =>
        HireDrillType.heading(fontSize: size, color: colors.onSurface);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SurfaceTokens.actionRadius),
    );
    return ThemeData(
      splashFactory: NoSplash.splashFactory,
      textTheme: type.copyWith(
        headlineMedium: title(27),
        headlineSmall: title(23),
        titleLarge: title(20),
        displaySmall: title(34).copyWith(color: colors.primary),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        scrolledUnderElevation: 0,
        titleTextStyle: title(19),
        centerTitle: true,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colors.primary,
        linearMinHeight: 6,
        borderRadius: BorderRadius.circular(8),
      ),
      colorScheme: colors,
      scaffoldBackgroundColor: colors.surface,
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: shape,
          textStyle: HireDrillType.button,
          minimumSize: const Size(48, 52),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape,
          textStyle: HireDrillType.button,
          backgroundColor: dark ? const Color(0x0fffffff) : Colors.white,
          side: BorderSide(color: colors.onSurface.withValues(alpha: .19)),
          foregroundColor: colors.onSurface,
          minimumSize: const Size(48, 52),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape,
          textStyle: HireDrillType.button,
          minimumSize: const Size(48, 48),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'HireDrill',
    localizationsDelegates: const [
      AppStrings.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppStrings.supportedLocales,
    themeMode: light ? ThemeMode.light : ThemeMode.dark,
    builder: (_, child) => NotificationListener<AppearanceChanged>(
      onNotification: (n) {
        if (light != n.light) setState(() => light = n.light);
        return true;
      },
      child: child!,
    ),
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: widget.onboarding == null
        ? PracticeCatalog(
            store: widget.store,
            monotonicNow: widget.monotonicNow,
          )
        : OnboardingGate(
            store: widget.onboarding!,
            theme: _theme(Brightness.dark),
            catalog: (preferences) => PracticeCatalog(
              store: widget.store,
              monotonicNow: widget.monotonicNow,
              preferences: preferences,
              settingsStore: widget.onboarding,
            ),
          ),
  );
}
