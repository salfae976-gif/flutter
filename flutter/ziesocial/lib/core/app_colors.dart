import 'package:flutter/material.dart';

/// Palet warna Ziesocial Dark Mode + Purple Accent (sesuai referensi PDF):
/// - Canvas Hitam Pekat:         #09090C
/// - Sidebar / AppBar:           #111015
/// - Kartu / Input / Panel:      #141319
/// - Elevated / Dialog / Pill:   #1B1A23
/// - Hairline Border:            #262432
/// - Purple Accent Utama:        #7C5CFA
/// - Purple Bright (Links/Ring): #9F7AEA / #A78BFA
/// - Soft Purple Tint (Active):  #23193A
/// - Danger Red (Keluar/Hapus):  #EF4444
/// - Teks Utama Off-White:       #F4F4F7
/// - Teks Sekunder:              #8E8D9B
/// - Teks Redup / Placeholder:   #666575
class AppColors {
  AppColors._();

  // Token Inti Dark Mode + Purple
  static const Color bgDark = Color(0xFF09090C);
  static const Color sidebarBg = Color(0xFF111015);
  static const Color cardDark = Color(0xFF141319);
  static const Color elevatedDark = Color(0xFF1B1A23);
  static const Color borderSubtle = Color(0xFF262432);
  static const Color borderPurple = Color(0xFF6D4AFF);

  static const Color purple = Color(0xFF7C5CFA);
  static const Color purpleDeep = Color(0xFF6342E8);
  static const Color purpleLight = Color(0xFFA78BFA);
  static const Color purpleTint = Color(0xFF23193A);
  static const Color avatarBg = Color(0xFF251B3A);
  static const Color avatarText = Color(0xFFA78BFA);

  static const Color offWhite = Color(0xFFF4F4F7);
  static const Color mutedText = Color(0xFF8E8D9B);
  static const Color subtleText = Color(0xFF666575);

  // Alias kompatibel agar seluruh layar & widget otomatis seragam Dark Purple
  static const Color sereneBlue = purple;
  static const Color sereneBlueDeep = purpleDeep;
  static const Color softSky = purpleLight;
  static const Color powderBg = bgDark;
  static const Color softTint = purpleTint;
  static const Color mistBorder = borderSubtle;
  static const Color deepSlate = offWhite;

  static const Color obsidianBg = bgDark;
  static const Color carbonSurface = cardDark;
  static const Color elevatedSurface = elevatedDark;
  static const Color borderDark = borderSubtle;

  static const Color racingRed = purple;
  static const Color racingRedDeep = purpleDeep;
  static const Color racingAmber = purpleLight;
  static const Color titanium = mutedText;
  static const Color electricCyan = purpleLight;

  static const Color noirViolet = purple;
  static const Color noirIndigo = purpleDeep;
  static const Color noirGold = purpleLight;
  static const Color noirGoldSoft = purpleLight;
  static const Color noirCyan = purpleLight;

  static const Color deepNavy = offWhite;
  static const Color oceanBlue = purple;
  static const Color cyanBlue = purpleLight;
  static const Color lightAqua = Color(0xFF3E3B52);
  static const Color iceBlue = elevatedDark;

  static const Color pineDark = offWhite;
  static const Color forestGreen = purple;
  static const Color alpineMoss = purpleLight;
  static const Color mistySage = borderSubtle;
  static const Color alpineFog = elevatedDark;
  static const Color sunriseGold = purpleLight;
  static const Color mountainStone = mutedText;
  static const Color snowPeak = cardDark;

  // Background & Surfaces
  static const Color background = bgDark;
  static const Color surface = cardDark;
  static const Color cardBg = cardDark;
  static const Color darkSurface = sidebarBg;

  // Text Colors
  static const Color textPrimary = offWhite;
  static const Color textSecondary = mutedText;
  static const Color textLight = subtleText;
  static const Color textWhite = Colors.white;

  // Status
  static const Color heartRed = Color(0xFFEF4444);
  static const Color dangerBorder = Color(0xFF4C2228);
  static const Color onlineGreen = Color(0xFF22C55E);
  static const Color warningOrange = Color(0xFFF59E0B);

  // Gradasi Purple Ziesocial
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6D4AFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient goldGradient = LinearGradient(
    colors: [purple, purpleLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient obsidianCardGradient = LinearGradient(
    colors: [cardDark, Color(0xFF16151D)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient curugSkyGradient = LinearGradient(
    colors: [Color(0xFF3B2667), Color(0xFF6D4AFF)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient oceanSkyGradient = curugSkyGradient;
  static const LinearGradient mountainSkyGradient = curugSkyGradient;

  static const LinearGradient navBarGradient = LinearGradient(
    colors: [sidebarBg, sidebarBg],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient storyGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6342E8)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient aquaIceGradient = LinearGradient(
    colors: [purpleTint, cardDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [bgDark, sidebarBg],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient buttonGradient = LinearGradient(
    colors: [Color(0xFF8B5CF6), Color(0xFF6D4AFF)],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  static const LinearGradient darkGradient = LinearGradient(
    colors: [Color(0xFF111015), Color(0xFF1D1B26)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static const LinearGradient shortsOverlay = LinearGradient(
    colors: [
      Colors.transparent,
      Colors.black38,
      Color(0xE609090C),
    ],
    stops: [0.42, 0.72, 1.0],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.35),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> glowShadow = [
    BoxShadow(
      color: purple.withValues(alpha: 0.25),
      blurRadius: 14,
      offset: const Offset(0, 4),
    ),
  ];

  static List<BoxShadow> goldGlowShadow = glowShadow;
}
