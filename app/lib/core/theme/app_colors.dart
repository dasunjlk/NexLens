// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

abstract class AppColors {
  // Brand & Surface Colors
  static const Color primary = Color(0xFF6750A4);
  static const Color onPrimary = Colors.white;
  static const Color secondary = Color(0xFF625B71);
  static const Color backgroundLight = Color(0xFFFEF7FF);
  static const Color backgroundDark = Color(0xFF141218);
  static const Color surfaceLight = Color(0xFFF7F2FA);
  static const Color surfaceDark = Color(0xFF2B2930);

  // 5 Recognition Domain Colors
  static const Color textDomain = Color(0xFF0061A4);       // 📝 Text
  static const Color productDomain = Color(0xFF6800E8);    // 📦 Packaged Product
  static const Color foodDomain = Color(0xFFB91C1C);       // 🍲 Prepared Food
  static const Color floraFaunaDomain = Color(0xFF15803D);  // 🌿 Flora & Fauna
  static const Color equationDomain = Color(0xFF7C3AED);    // 🔢 Equation

  // Status & Confidence Colors
  static const Color highConfidence = Color(0xFF16A34A);
  static const Color mediumConfidence = Color(0xFFD97706);
  static const Color uncertainty = Color(0xFFEA580C);
  static const Color error = Color(0xFFDC2626);
}