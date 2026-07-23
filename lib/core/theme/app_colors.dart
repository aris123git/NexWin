import 'package:flutter/material.dart';

/// Palette « Sahel Night » — premium, ancrée Afrique de l'Ouest.
class AppColors {
  AppColors._();

  static const night = Color(0xFF071018);
  static const deep = Color(0xFF0C1C28);
  static const surface = Color(0xFF132A38);
  static const surfaceElevated = Color(0xFF1A3748);
  static const border = Color(0xFF2A4A5C);

  static const gold = Color(0xFFF0C419);
  static const goldSoft = Color(0xFFFFE08A);
  static const goldDark = Color(0xFFB8890A);

  static const sunset = Color(0xFFE85D04);
  static const sunsetSoft = Color(0xFFFF8A4C);

  static const emerald = Color(0xFF1B7A5A);
  static const emeraldSoft = Color(0xFF3DDBA0);

  static const textPrimary = Color(0xFFF5F7FA);
  static const textSecondary = Color(0xFFA8B8C4);
  static const textMuted = Color(0xFF6B8290);

  static const danger = Color(0xFFE63946);
  static const winGlow = Color(0xFFFFD60A);

  static const scratchOverlay = Color(0xFF8A9EAB);
  static const scratchOverlayDark = Color(0xFF5C7382);

  static const gradientNight = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF071018), Color(0xFF0F2A36), Color(0xFF0A1A14)],
  );

  static const gradientGold = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFE08A), Color(0xFFF0C419), Color(0xFFB8890A)],
  );

  static const gradientTicket = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1A3748), Color(0xFF0F2A36), Color(0xFF163028)],
  );

  static const gradientSunset = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFE85D04), Color(0xFFB8890A)],
  );
}
