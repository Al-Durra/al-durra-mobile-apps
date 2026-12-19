import 'package:material_ui/material_ui.dart';

/// Raw design tokens, copied from the website's `resources/css/app.css`.
/// Only the theme files read these; widgets read `colorScheme` / `context.colors`.
abstract final class ColorManager {
  // ── Light (:root) ──────────────────────────────────────────
  static const lightBackground = Color(0xFFFAFAF9);
  static const lightForeground = Color(0xFF0C0A09);
  static const lightCard = Color(0xFFFFFFFF);
  static const lightPrimary = Color(0xFF1C1917);
  static const lightPrimaryForeground = Color(0xFFFAFAF9);
  static const lightSecondary = Color(0xFFF2EFEC);
  static const lightMuted = Color(0xFFF4F2EF);
  static const lightMutedForeground = Color(0xFF6B6560);
  static const lightAccent = Color(0xFFA16207);
  static const lightAccentForeground = Color(0xFFFFFFFF);
  static const lightAccentInk = Color(0xFF7C4A03);
  static const lightAccentSoft = Color(0xFFF6EEE1);
  static const lightAccentLine = Color(0xFFE7D3AE);
  static const lightBorder = Color(0xFFE7E3DF);
  static const lightInput = Color(0xFFDED9D4);
  static const lightDestructive = Color(0xFFB42318);
  static const lightSuccess = Color(0xFF067647);
  static const lightWarning = Color(0xFFB54708);

  // ── Dark (.dark) ───────────────────────────────────────────
  static const darkBackground = Color(0xFF0C0A09);
  static const darkForeground = Color(0xFFFAFAF9);
  static const darkCard = Color(0xFF171412);
  static const darkPrimary = Color(0xFFFAFAF9);
  static const darkPrimaryForeground = Color(0xFF1C1917);
  static const darkSecondary = Color(0xFF201D1A);
  static const darkMuted = Color(0xFF201D1A);
  static const darkMutedForeground = Color(0xFFA8A29E);
  static const darkAccent = Color(0xFFD9A441);
  static const darkAccentForeground = Color(0xFF1C1917);
  static const darkAccentInk = Color(0xFFE0B25C);
  static const darkAccentSoft = Color(0xFF241C0F);
  static const darkAccentLine = Color(0xFF4A3A1E);
  static const darkBorder = Color(0xFF2A2622);
  static const darkInput = Color(0xFF35302B);
  static const darkDestructive = Color(0xFFF04438);
  // Not on the website: lifted from the same palette family for dark (technique §14.6).
  static const darkSuccess = Color(0xFF47CD89);
  static const darkWarning = Color(0xFFFDB022);

  // ── Both modes ─────────────────────────────────────────────
  static const night = Color(0xFF12100F);
  static const nightSoft = Color(0xFF1C1917);

  /// The home hero's radial gradient stops (`home.tsx`).
  static const heroGlow = Color(0xFF312A25);
  static const heroMid = Color(0xFF1A1715);

  /// Card and lift shadows tint (`rgb(28 25 23)`).
  static const shadowInk = Color(0xFF1C1917);
}
