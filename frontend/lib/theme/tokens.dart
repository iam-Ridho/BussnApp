import 'package:material_ui/material_ui.dart';

/// Token warna BussnApp berdasarkan 8 gambar acuan di docs/reeferensi/
/// (tetap setia 100% pada palet krem + emas + amber + tinta acuan)
/// dan telah diverifikasi kontras teks minimal 4,5:1 (WCAG AA).
abstract final class BussnColors {
  // Latar & Permukaan
  static const Color bg = Color(0xFFFFFDF7);
  static const Color bgWarm = Color(0xFFF7F3EA);
  static const Color bgGradientTop = Color(0xFFFFE093);
  static const Color bgGradientMid = Color(0xFFF7EDD6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceCard = Color(0xFFF7F3EA);
  static const Color surfaceNav = Color(0xFFF1E7D1);
  static const Color surfaceInput = Color(0xFFF3E8CD);
  static const Color surfaceSubtle = Color(0xFFEFE4C9);
  static const Color track = Color(0xFFE6DEC8);
  static const Color border = Color(0xFFE4D8BE);
  static const Color borderStrong = Color(0xFFCBBBA0);
  static const Color hairline = Color(0xFFECE3CE);
  static const Color glowWarm = Color(0xFFFFE9B0);

  // Merek & Aksen Utama (serta turunan keycap/sorotan dari keluarga warna yang sama)
  static const Color primary = Color(0xFFF5C242);
  static const Color primaryPressed = Color(0xFFF0B429);
  static const Color primaryHighlight = Color(0xFFFAD565);
  static const Color primaryLip = Color(0xFFD9A227);
  static const Color primarySoft = Color(0xFFFFE093);
  static const Color pastelLip = Color(0xFFEFCB63);
  static const Color creamLip = Color(0xFFE2D5B8);
  static const Color amberCard = Color(0xFFFFAF2A);
  static const Color amberCardAccent = Color(0xFFFFC256);
  static const Color amberCardLight = Color(0xFFFFCA73);
  static const Color amberLip = Color(0xFFE3931C);
  static const Color brandLeafGreen = Color(0xFF5FC95D);
  static const Color darkAction = Color(0xFF1F2430);

  // Teks (semua >= 4,5:1 pada pasangan latarnya)
  static const Color textPrimary = Color(0xFF1F2430);
  static const Color textMuted = Color(0xFF565B66);
  static const Color textAccentLink = Color(0xFF9A5B00);
  static const Color textOnDark = Color(0xFFFFFFFF);

  // Semantik Skor (0-39 Merah, 40-59 Oranye, 60-79 Kuning, 80-100 Hijau)
  static const Color scoreRed = Color(0xFFD64545);
  static const Color scoreRedBg = Color(0xFFFEE2E2);
  static const Color scoreRedText = Color(0xFFB91C1C);

  static const Color scoreOrange = Color(0xFFEE8A2B);
  static const Color scoreOrangeBg = Color(0xFFFFEDD5);
  static const Color scoreOrangeText = Color(0xFFC2410C);

  static const Color scoreYellow = Color(0xFFF5C242);
  static const Color scoreYellowBg = Color(0xFFFEF3C7);
  static const Color scoreYellowText = Color(0xFF92400E);

  static const Color scoreGreen = Color(0xFF1F7A1D);
  static const Color scoreGreenBg = Color(0xFFDCFCE7);
  static const Color scoreGreenText = Color(0xFF166534);

  // Penanda OCR Ragu, Nonaktif, dan Skeleton
  static const Color yellowFieldBg = Color(0xFFFFF3C4);
  static const Color yellowFieldBorder = Color(0xFFF0B429);
  static const Color yellowFieldText = Color(0xFF92400E);
  static const Color neutralDisabled = Color(0xFFE6E0D3);
  static const Color skeletonBase = Color(0xFFE3D8BF);
  static const Color skeletonHighlight = Color(0xFFF3ECDC);
}

/// Gradasi satu keluarga warna (krem, emas, amber) tanpa warna baru di luar acuan.
abstract final class BussnGradients {
  static const LinearGradient goldFace = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFF9CF5C), BussnColors.primary],
  );

  static const LinearGradient goldPressed = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BussnColors.primary, BussnColors.primaryPressed],
  );

  static const LinearGradient pageWarm = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BussnColors.bg, Color(0xFFF9F2E2)],
  );

  static const LinearGradient aiGlow = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [BussnColors.bg, Color(0xFFFDF3D8), Color(0xFFFFE7A6)],
    stops: [0.0, 0.55, 1.0],
  );

  static const LinearGradient amberFace = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFB83D), BussnColors.amberCard],
  );
}

/// Kategori visual skor (selalu disertai label teks & ikon, bukan warna saja).
enum ScoreTier {
  belumSiap(
    label: 'Belum Siap',
    color: BussnColors.scoreRed,
    softBg: BussnColors.scoreRedBg,
    textColor: BussnColors.scoreRedText,
    icon: Icons.error_outline_rounded,
  ),
  perluPerbaikan(
    label: 'Perlu Perbaikan',
    color: BussnColors.scoreOrange,
    softBg: BussnColors.scoreOrangeBg,
    textColor: BussnColors.scoreOrangeText,
    icon: Icons.warning_amber_rounded,
  ),
  cukupSiap(
    label: 'Cukup Siap',
    color: BussnColors.scoreYellow,
    softBg: BussnColors.scoreYellowBg,
    textColor: BussnColors.scoreYellowText,
    icon: Icons.trending_up_rounded,
  ),
  siapBerkembang(
    label: 'Siap Berkembang',
    color: BussnColors.scoreGreen,
    softBg: BussnColors.scoreGreenBg,
    textColor: BussnColors.scoreGreenText,
    icon: Icons.verified_rounded,
  );

  const ScoreTier({
    required this.label,
    required this.color,
    required this.softBg,
    required this.textColor,
    required this.icon,
  });

  final String label;
  final Color color;
  final Color softBg;
  final Color textColor;
  final IconData icon;

  /// Pemetaan tampilan warna/label sesuai rentang aturan desain 0-39 / 40-59 / 60-79 / 80-100.
  static ScoreTier fromScore(int score) {
    if (score <= 39) return ScoreTier.belumSiap;
    if (score <= 59) return ScoreTier.perluPerbaikan;
    if (score <= 79) return ScoreTier.cukupSiap;
    return ScoreTier.siapBerkembang;
  }
}

/// Spasi kelipatan 4 dp sesuai aturan desain.
abstract final class BussnSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double page = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double touchMin = 48;
}

/// Radius sudut konsisten dari gambar acuan dan aturan desain.
abstract final class BussnRadius {
  static const double chip = 10;
  static const double input = 12;
  static const double button = 12;
  static const double tile = 14;
  static const double card = 20;
  static const double chatInput = 22;
  static const double sheet = 24;
  static const double pill = 999;

  static BorderRadius get chipAll => BorderRadius.circular(chip);
  static BorderRadius get inputAll => BorderRadius.circular(input);
  static BorderRadius get buttonAll => BorderRadius.circular(button);
  static BorderRadius get tileAll => BorderRadius.circular(tile);
  static BorderRadius get cardAll => BorderRadius.circular(card);
  static BorderRadius get sheetTop =>
      const BorderRadius.vertical(top: Radius.circular(sheet));
  static BorderRadius get pillAll => BorderRadius.circular(pill);
}

/// Bayangan halus berlapis dengan karakter keycap 3D & kartu melayang lembut.
abstract final class BussnShadows {
  /// Bayangan 2-lapis khas tombol/tile keycap acuan (tepi bawah solid + ambient lembut).
  static List<BoxShadow> keycap(Color lip, {bool pressed = false}) => [
        BoxShadow(
          color: lip,
          offset: Offset(0, pressed ? 1 : 4),
          blurRadius: 0,
        ),
        BoxShadow(
          color: const Color(0x1A1F2430),
          blurRadius: 14,
          offset: Offset(0, pressed ? 3 : 8),
        ),
      ];

  /// Bayangan kartu utama lebar tanpa border kaku (201637.png & 201423.png).
  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x0F1F2430),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x141F2430),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> button = [
    BoxShadow(
      color: Color(0x1F1F2430),
      blurRadius: 8,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> tile = [
    BoxShadow(
      color: Color(0x1A1F2430),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> nav = [
    BoxShadow(
      color: Color(0x141F2430),
      blurRadius: 14,
      offset: Offset(0, -4),
    ),
  ];
}

/// Skala huruf Plus Jakarta Sans: 12 / 14 / 16 / 20 / 24 / 32 / 48 + angka tabular.
abstract final class BussnTypography {
  static const String fontFamily = 'PlusJakartaSans';

  static const List<FontFeature> tabularFeatures = [
    FontFeature.tabularFigures(),
  ];

  static const TextStyle display48 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 48,
    height: 1.12,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    color: BussnColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle h1_32 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 32,
    height: 1.18,
    fontWeight: FontWeight.w800,
    letterSpacing: -1.0,
    color: BussnColors.textPrimary,
    fontFeatures: tabularFeatures,
  );

  static const TextStyle h2_24 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 24,
    height: 1.24,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
    color: BussnColors.textPrimary,
  );

  static const TextStyle h3_20 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    height: 1.28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.3,
    color: BussnColors.textPrimary,
  );

  static const TextStyle title16 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    height: 1.38,
    fontWeight: FontWeight.w700,
    color: BussnColors.textPrimary,
  );

  static const TextStyle body14 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w400,
    color: BussnColors.textPrimary,
  );

  static const TextStyle body14Medium = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    height: 1.45,
    fontWeight: FontWeight.w600,
    color: BussnColors.textPrimary,
  );

  static const TextStyle caption12 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    height: 1.40,
    fontWeight: FontWeight.w500,
    color: BussnColors.textMuted,
  );

  static TextStyle tabular(TextStyle base) =>
      base.copyWith(fontFeatures: tabularFeatures);
}
