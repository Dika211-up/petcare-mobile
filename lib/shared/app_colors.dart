import 'package:flutter/material.dart';

class AppColors {
  // ─── Primary Brand ───
  static const Color primaryPurple = Color(0xFF0A714E);
  static const Color primaryLight = Color(0xFFE6FFF2);
  static const Color primaryDark = Color(0xFF07543A);
  static const Color primaryUltraLight = Color(0xFFF0FDF4);

  // ─── Accent Colors ───
  static const Color emeraldGreen = Color(0xFFFFF3C2);
  static const Color softGreen = Color(0xFFFFFAEC);
  static const Color orangeAccent = Color(0xFFFF9F43);
  static const Color softOrange = Color(0xFFFFD8A8);
  static const Color coralRed = Color(0xFFFF6B6B);
  static const Color skyBlue = Color(0xFF54A0FF);
  static const Color softBlue = Color(0xFFD6E4FF);

  // ─── Text ───
  static const Color textPrimary = Color(0xFF121318);
  static const Color textSecondary = Color(0xFF555555);
  static const Color textMuted = Color(0xFF888888);
  static const Color textOnPrimary = Colors.white;

  // ─── Surfaces ───
  static const Color surfaceWhite = Color(0xFFFDFDFD);
  static const Color backgroundLight = Color(0xFFF4F1FA);
  static const Color backgroundDark = Color(0xFF1A1A2E);
  static const Color cardBg = Colors.white;
  static const Color cardBgAlt = Color(0xFFF8F6FC);
  static const Color divider = Color(0xFFE5E7EB);

  // ─── Semantic ───
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // ─── Gradients ───
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryPurple, primaryPurple],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF7B51AE), Color(0xFF9B72CF), Color(0xFFBE98E8)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient softGradient = LinearGradient(
    colors: [Color(0xFFF8F6FC), Color(0xFFEDE7F6)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF7B51AE), Color(0xFF54A0FF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient greenGradient = LinearGradient(
    colors: [Color(0xFF2ECC71), Color(0xFF81E6B8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [Color(0xFFFF9F43), Color(0xFFFFD8A8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient warmGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFFF9F43)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // ─── Shadows ───
  static List<BoxShadow> get softShadow => [
    BoxShadow(
      color: primaryPurple.withValues(alpha: 0.08),
      offset: const Offset(0, 4),
      blurRadius: 16,
      spreadRadius: 0,
    ),
  ];

  static List<BoxShadow> get elevatedShadow => [
    BoxShadow(
      color: primaryPurple.withValues(alpha: 0.15),
      offset: const Offset(0, 8),
      blurRadius: 24,
      spreadRadius: -4,
    ),
  ];

  static List<BoxShadow> get cardShadow => [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.06),
      offset: const Offset(0, 2),
      blurRadius: 12,
      spreadRadius: 0,
    ),
  ];
}
