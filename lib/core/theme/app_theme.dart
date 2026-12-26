import 'dart:ui' show FontFeature;

import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class AvatarPalette {
  const AvatarPalette({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;
}

class AppColors {
  AppColors._();

  static const Color surface = Color(0xFFFBF9F9);
  static const Color onSurface = Color(0xFF1B1B1C);
  static const Color onSurfaceVariant = Color(0xFF474748);

  static const Color secondaryContainerSolid = Color(0xFFE4E2E3);
  static final Color secondaryContainer =
      const Color(0xFFE4E2E3).withValues(alpha: 0.52);
  static const Color onSecondaryContainer = Color(0xFF1B1B1C);

  static const Color primary = Color(0xFF5D5F5F);
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color primaryContainer = Color(0xFFE2E2E2);
  static const Color onPrimaryContainer = Color(0xFF1A1C1C);

  static const Color surfaceContainerHighest = Color(0xFFE5E2E2);
  static const Color outline = Color(0xFF777778);
  static const Color outlineVariant = Color(0xFFC7C6C7);

  static const Color error = Color(0xFFBA1A1A);
  static const Color onError = Color(0xFFFFFFFF);
  static const Color errorContainer = Color(0xFFFFDAD6);
  static const Color onErrorContainer = Color(0xFF410002);

  static final Color navBg = const Color(0xFFFBF9F9).withValues(alpha: 0.68);
  static const Color darkCapsule = Color(0xFF1B1B1C);
  static const Color darkCapsuleText = Color(0xFFFBF9F9);

  static const Color receiptMuted = Color(0xFF5D5F5F);
  static const Color receiptCardBg = Color(0xFFF2F0F1);
  static const Color receiptElevatedBg = Color(0xFFE8E6E7);
  static const Color receiptChipBg = Color(0xFFE8E6E7);
  static const Color receiptDivider = Color(0xFFE2E0E1);
  static const Color receiptDividerStrong = Color(0xFFD0CECF);

  static const List<AvatarPalette> avatarPalettes = <AvatarPalette>[
    AvatarPalette(
      background: Color(0xFFE3EAEB),
      foreground: Color(0xFF264653),
    ),
    AvatarPalette(
      background: Color(0xFFEAE4E9),
      foreground: Color(0xFF4A3B47),
    ),
    AvatarPalette(
      background: Color(0xFFE6ECE4),
      foreground: Color(0xFF2F482B),
    ),
    AvatarPalette(
      background: Color(0xFFEFE6DD),
      foreground: Color(0xFF5C4028),
    ),
    AvatarPalette(
      background: Color(0xFFE2E8F0),
      foreground: Color(0xFF2B3A4A),
    ),
    AvatarPalette(
      background: Color(0xFFF2E4E4),
      foreground: Color(0xFF5E2B2B),
    ),
  ];

  static AvatarPalette avatarPaletteForName(String name) {
    final target = name.trim().isEmpty ? 'ع' : name.trim();
    int hash = 0;
    for (final codeUnit in target.codeUnits) {
      hash = (codeUnit + ((hash << 5) - hash)) & 0xFFFFFFFF;
    }
    final index = hash.toSigned(32).abs() % avatarPalettes.length;
    return avatarPalettes[index];
  }
}

class AppTextStyles {
  AppTextStyles._();

  static TextStyle num({
    double size = 14,
    FontWeight weight = FontWeight.w700,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.outfit(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      fontFeatures: const <FontFeature>[
        FontFeature.tabularFigures(),
      ],
    );
  }

  static TextStyle ar({
    double size = 14,
    FontWeight weight = FontWeight.w600,
    Color? color,
    double? height,
  }) {
    return GoogleFonts.cairo(
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }
}

class AppTheme {
  AppTheme._();

  static const ColorScheme lightColorScheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: AppColors.primaryContainer,
    onPrimaryContainer: AppColors.onPrimaryContainer,
    secondary: AppColors.primary,
    onSecondary: AppColors.onPrimary,
    secondaryContainer: AppColors.secondaryContainerSolid,
    onSecondaryContainer: AppColors.onSecondaryContainer,
    error: AppColors.error,
    onError: AppColors.onError,
    errorContainer: AppColors.errorContainer,
    onErrorContainer: AppColors.onErrorContainer,
    surface: AppColors.surface,
    onSurface: AppColors.onSurface,
    onSurfaceVariant: AppColors.onSurfaceVariant,
    surfaceContainerHighest: AppColors.surfaceContainerHighest,
    outline: AppColors.outline,
    outlineVariant: AppColors.outlineVariant,
  );

  static ThemeData light() {
    final baseTextTheme = GoogleFonts.cairoTextTheme(
      ThemeData.light().textTheme,
    ).apply(
      bodyColor: AppColors.onSurface,
      displayColor: AppColors.onSurface,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: lightColorScheme,
      scaffoldBackgroundColor: AppColors.surface,
      textTheme: baseTextTheme,
      iconTheme: const IconThemeData(
        color: AppColors.onSurfaceVariant,
        size: 24,
        weight: 500,
        grade: 0,
        opticalSize: 24,
        fill: 0,
      ),
      dividerTheme: DividerThemeData(
        color: AppColors.outlineVariant.withValues(alpha: 0.45),
        thickness: 1,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        hintStyle: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.onSurfaceVariant.withValues(alpha: 0.65),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.outlineVariant,
            width: 1.5,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.outlineVariant,
            width: 1.5,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.primary,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.5,
          ),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
    );
  }
}
