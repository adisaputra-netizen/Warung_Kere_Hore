import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

/// Konfigurasi Design System terpusat aplikasi Warung Kere Hore:
/// "Playful Street Food: Modern Affordable Culinary Finder".
class AppTheme {
  const AppTheme._();

  /// Oranye — tombol aksi utama, AppBar/header.
  static const Color primaryColor = Color(0xFFF5A623);

  /// Merah — aksen penting, notifikasi peringatan, badge Non-Halal.
  static const Color secondaryColor = Color(0xFFE94B35);

  /// Hijau Tua — badge Halal & indikator saldo aman.
  static const Color accentColor = Color(0xFF276749);

  /// Krem — background utama seluruh screen.
  static const Color backgroundColor = Color(0xFFFFF4DF);

  /// Putih — warna dasar seluruh Card dan field input.
  static const Color cardColor = Color(0xFFFFFFFF);

  /// Cokelat Gelap — warna dasar seluruh teks utama.
  static const Color textPrimaryColor = Color(0xFF332B24);

  /// Radius sudut standar komponen UI (Card, Button, Input).
  static const double defaultRadius = 16.0;

  /// Tema terang utama aplikasi yang wajib dipakai oleh seluruh 15 screen.
  static ThemeData get lightTheme {
    final baseTextTheme = GoogleFonts.poppinsTextTheme().apply(
      bodyColor: textPrimaryColor,
      displayColor: textPrimaryColor,
    );

    final textTheme = baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      displayMedium: baseTextTheme.displayMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      displaySmall: baseTextTheme.displaySmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      headlineLarge: baseTextTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      headlineMedium: baseTextTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      headlineSmall: baseTextTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      titleLarge: baseTextTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      titleMedium: baseTextTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      titleSmall: baseTextTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w600,
        color: textPrimaryColor,
      ),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(
        fontWeight: FontWeight.w400,
        color: textPrimaryColor,
      ),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(
        fontWeight: FontWeight.w400,
        color: textPrimaryColor,
      ),
      bodySmall: baseTextTheme.bodySmall?.copyWith(
        fontWeight: FontWeight.w400,
        color: textPrimaryColor,
      ),
      labelLarge: baseTextTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
        color: textPrimaryColor,
      ),
      labelMedium: baseTextTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w400,
        color: textPrimaryColor,
      ),
      labelSmall: baseTextTheme.labelSmall?.copyWith(
        fontWeight: FontWeight.w400,
        color: textPrimaryColor,
      ),
    );

    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryColor,
      brightness: Brightness.light,
    ).copyWith(
      primary: primaryColor,
      onPrimary: cardColor,
      secondary: secondaryColor,
      onSecondary: cardColor,
      tertiary: accentColor,
      onTertiary: cardColor,
      error: secondaryColor,
      onError: cardColor,
      surface: cardColor,
      onSurface: textPrimaryColor,
    );

    final defaultBorderRadius = BorderRadius.circular(defaultRadius);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      primaryColor: primaryColor,
      scaffoldBackgroundColor: backgroundColor,
      cardColor: cardColor,
      textTheme: textTheme,
      iconTheme: const IconThemeData(color: textPrimaryColor),
      appBarTheme: AppBarTheme(
        backgroundColor: primaryColor,
        foregroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: cardColor),
        actionsIconTheme: const IconThemeData(color: cardColor),
        titleTextStyle: GoogleFonts.poppins(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: cardColor,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: defaultBorderRadius,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryColor,
          foregroundColor: cardColor,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: defaultBorderRadius,
          ),
          textStyle: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primaryColor,
        foregroundColor: cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: defaultBorderRadius,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: cardColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        hintStyle: GoogleFonts.poppins(
          color: textPrimaryColor.withValues(alpha: 0.55),
          fontWeight: FontWeight.w400,
        ),
        labelStyle: GoogleFonts.poppins(
          color: textPrimaryColor,
          fontWeight: FontWeight.w500,
        ),
        errorStyle: GoogleFonts.poppins(
          color: secondaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
        border: OutlineInputBorder(
          borderRadius: defaultBorderRadius,
          borderSide: BorderSide(
            color: textPrimaryColor.withValues(alpha: 0.15),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: defaultBorderRadius,
          borderSide: BorderSide(
            color: textPrimaryColor.withValues(alpha: 0.15),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: defaultBorderRadius,
          borderSide: const BorderSide(
            color: primaryColor,
            width: 2,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: defaultBorderRadius,
          borderSide: const BorderSide(
            color: secondaryColor,
            width: 1.5,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: defaultBorderRadius,
          borderSide: const BorderSide(
            color: secondaryColor,
            width: 2,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: textPrimaryColor,
        contentTextStyle: GoogleFonts.poppins(
          color: cardColor,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: defaultBorderRadius,
        ),
      ),
    );
  }
}
