import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:bff_app/core/theme/app_colors.dart';

/// BFF text styles (Poppins), same as the Figma style guide.
class AppText {
  AppText._();

  static TextStyle _poppins(double size, FontWeight weight, double lineHeight, {Color color = AppColors.textPrimary}) {
    return GoogleFonts.poppins(fontSize: size, fontWeight: weight, height: lineHeight / size, color: color);
  }

  static TextStyle get h1 => _poppins(24, FontWeight.w600, 32);
  static TextStyle get h2 => _poppins(20, FontWeight.w600, 28);
  static TextStyle get h3 => _poppins(18, FontWeight.w600, 26);
  static TextStyle get body => _poppins(14, FontWeight.w400, 20);
  static TextStyle get bodyMedium => _poppins(14, FontWeight.w500, 20);
  static TextStyle get button => _poppins(14, FontWeight.w600, 20);
  static TextStyle get price => _poppins(16, FontWeight.w600, 22, color: AppColors.secondary);
  static TextStyle get caption => _poppins(12, FontWeight.w400, 16, color: AppColors.textMuted);
}
