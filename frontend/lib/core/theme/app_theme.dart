import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// نظام الألوان لتطبيق أبو السلفة
class AppColors {
  // الأزرق الملكي - اللون الرئيسي
  static const Color royalBlue = Color(0xFF1A237E);
  static const Color royalBlueLight = Color(0xFF3949AB);
  static const Color royalBlueLighter = Color(0xFF5C6BC0);

  // الأخضر - لون النجاح والمال
  static const Color emeraldGreen = Color(0xFF1B5E20);
  static const Color emeraldGreenLight = Color(0xFF2E7D32);
  static const Color emeraldGreenLighter = Color(0xFF43A047);

  // ألوان إضافية
  static const Color goldAccent = Color(0xFFFFD700);
  static const Color warmWhite = Color(0xFFF8F9FF);
  static const Color surfaceColor = Color(0xFFEEF0FF);

  // ألوان الحالة
  static const Color success = Color(0xFF43A047);
  static const Color warning = Color(0xFFFFA000);
  static const Color error = Color(0xFFD32F2F);
  static const Color pending = Color(0xFF757575);

  // التدرج الرئيسي (أزرق ملكي)
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [royalBlue, royalBlueLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // التدرج الخضراوي
  static const LinearGradient greenGradient = LinearGradient(
    colors: [emeraldGreen, emeraldGreenLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // تدرج الخلفية
  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [Color(0xFF0D1340), Color(0xFF1A237E), Color(0xFF283593)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

/// ثيم التطبيق الكامل
class AppTheme {
  static ThemeData get darkTheme {
    final base = ThemeData.dark();

    return base.copyWith(
      useMaterial3: true,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.royalBlueLight,
        primaryContainer: AppColors.royalBlue,
        secondary: AppColors.emeraldGreenLight,
        secondaryContainer: AppColors.emeraldGreen,
        surface: Color(0xFF1A1E3A),
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onSurface: Colors.white,
        error: AppColors.error,
      ),

      // الخلفية
      scaffoldBackgroundColor: const Color(0xFF0D1340),

      // شريط التطبيق
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),

      // النصوص - خط Cairo العربي
      textTheme: GoogleFonts.cairoTextTheme(base.textTheme).copyWith(
        displayLarge: GoogleFonts.cairo(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        displayMedium: GoogleFonts.cairo(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        headlineLarge: GoogleFonts.cairo(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
        headlineMedium: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        titleLarge: GoogleFonts.cairo(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        bodyLarge: GoogleFonts.cairo(
          fontSize: 16,
          color: Colors.white,
        ),
        bodyMedium: GoogleFonts.cairo(
          fontSize: 14,
          color: Colors.white70,
        ),
      ),

      // الأزرار
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.royalBlueLight,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
          elevation: 4,
        ),
      ),

      // حقول الإدخال
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF1E254A),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.royalBlueLight, width: 2),
        ),
        labelStyle: GoogleFonts.cairo(color: Colors.white60),
        hintStyle: GoogleFonts.cairo(color: Colors.white38),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),

      // البطاقات
      cardTheme: CardThemeData(
        color: const Color(0xFF1E254A),
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      ),

      // شريط التنقل السفلي
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: const Color(0xFF0D1340),
        selectedItemColor: AppColors.royalBlueLight,
        unselectedItemColor: Colors.white38,
        selectedLabelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        unselectedLabelStyle: GoogleFonts.cairo(),
        type: BottomNavigationBarType.fixed,
        elevation: 20,
      ),

      // Chip
      chipTheme: ChipThemeData(
        backgroundColor: const Color(0xFF1E254A),
        selectedColor: AppColors.royalBlueLight,
        labelStyle: GoogleFonts.cairo(color: Colors.white),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      // Divider
      dividerTheme: const DividerThemeData(
        color: Color(0xFF2A3560),
        thickness: 1,
      ),
    );
  }
}
