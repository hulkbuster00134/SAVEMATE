import 'package:material_ui/material_ui.dart';

/// High-contrast, senior-friendly color palette for the Balance Checker app.
abstract final class AppColors {
  static const Color background = Color(0xFFF5F7FA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF374151);

  // Main Balance card (deep navy with crisp white contrast)
  static const Color mainBalanceBackground = Color(0xFF0F2942);
  static const Color mainBalanceText = Color(0xFFFFFFFF);
  static const Color mainBalanceSubtext = Color(0xFFDCE8F5);
  static const Color mainBalanceButtonBg = Color(0xFFFFFFFF);
  static const Color mainBalanceButtonFg = Color(0xFF0F2942);

  // Credit / positive semantic colors (high-contrast green)
  static const Color creditBackground = Color(0xFFE8F5E9);
  static const Color creditBorder = Color(0xFF1B5E20);
  static const Color creditLabel = Color(0xFF14532D);
  static const Color creditAmount = Color(0xFF052E16);
  static const Color creditButtonBg = Color(0xFF15652C);
  static const Color creditButtonFg = Color(0xFFFFFFFF);

  // Spend / outflow semantic colors (high-contrast red/amber)
  static const Color spendBackground = Color(0xFFFFF3ED);
  static const Color spendBorder = Color(0xFFB45309);
  static const Color spendLabel = Color(0xFF9A3412);
  static const Color spendAmount = Color(0xFF7C2D12);
  static const Color spendButtonBg = Color(0xFFB91C1C);
  static const Color spendButtonFg = Color(0xFFFFFFFF);

  // Daily savings card colors
  static const Color savingsPositiveBg = Color(0xFFEFF6FF);
  static const Color savingsPositiveBorder = Color(0xFF1D4ED8);
  static const Color savingsPositiveIcon = Color(0xFF1E3A8A);
  static const Color savingsWarningBg = Color(0xFFFFFBEB);
  static const Color savingsWarningBorder = Color(0xFFB45309);
  static const Color savingsWarningIcon = Color(0xFF92400E);

  static const Color divider = Color(0xFFD1D5DB);
}

/// Application Material 3 theme enforcing >= 18sp labels and 36sp+ amounts.
abstract final class AppTheme {
  static const double minLabelFontSize = 18.0;
  static const double cardAmountFontSize = 36.0;
  static const double mainAmountFontSize = 48.0;

  static ThemeData build() {
    const colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.mainBalanceBackground,
      onPrimary: AppColors.mainBalanceText,
      secondary: AppColors.creditButtonBg,
      onSecondary: AppColors.creditButtonFg,
      error: AppColors.spendButtonBg,
      onError: AppColors.spendButtonFg,
      surface: AppColors.surface,
      onSurface: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          letterSpacing: -0.3,
        ),
      ),
      textTheme: const TextTheme(
        displayMedium: TextStyle(
          fontSize: mainAmountFontSize,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          height: 1.1,
        ),
        headlineMedium: TextStyle(
          fontSize: cardAmountFontSize,
          fontWeight: FontWeight.w800,
          color: AppColors.textPrimary,
          height: 1.15,
        ),
        titleLarge: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        titleMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
          height: 1.3,
        ),
        bodyLarge: TextStyle(
          fontSize: minLabelFontSize,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
          height: 1.35,
        ),
        bodyMedium: TextStyle(
          fontSize: minLabelFontSize,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          height: 1.35,
        ),
        labelLarge: TextStyle(
          fontSize: minLabelFontSize,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.mainBalanceBackground,
        contentTextStyle: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        actionTextColor: const Color(0xFF93C5FD),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
