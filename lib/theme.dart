import 'package:flutter/material.dart';

/// 화면마다 핵심 가치 색을 하나씩 쓴다.
/// 파랑 = 간편함(근무 기록), 초록 = 정확성(예상 급여), 주황·빨강 = 권리 보호(급여 검증)
class AppColors {
  AppColors._();

  static const Color background = Color(0xFFF6F7F9);
  static const Color border = Color(0xFFE5E7EB);
  static const Color textMuted = Color(0xFF6B7280);

  static const Color blue = Color(0xFF2563EB);
  static const Color blueSoft = Color(0xFFEAF1FF);
  static const Color green = Color(0xFF15803D);
  static const Color greenSoft = Color(0xFFE7F6EC);
  static const Color orange = Color(0xFFEA580C);
  static const Color orangeSoft = Color(0xFFFFF0E6);
  static const Color red = Color(0xFFDC2626);
  static const Color redSoft = Color(0xFFFEECEC);
  static const Color graySoft = Color(0xFFF0F1F4);
}

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.blue),
    scaffoldBackgroundColor: AppColors.background,
  );
}
