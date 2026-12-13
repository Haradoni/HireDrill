import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

abstract final class HireDrillType {
  static TextStyle body({
    double? fontSize,
    double? height,
    Color? color,
    FontWeight fontWeight = FontWeight.w400,
  }) => GoogleFonts.inter(
    fontSize: fontSize,
    height: height,
    color: color,
    fontWeight: fontWeight,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle heading({
    required double fontSize,
    double? height,
    Color? color,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: fontSize,
    height: height,
    color: color,
    fontWeight: FontWeight.w800,
    letterSpacing: -fontSize * .028,
  ).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

  static TextStyle get button =>
      body(fontSize: 16, fontWeight: FontWeight.w700);
}
