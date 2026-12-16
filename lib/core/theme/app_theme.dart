import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';

abstract final class AppTypography {
  static const heading = TextStyle(
    fontFamily: 'ArchivoBlack',
    color: AppColors.ink,
    fontSize: 36,
    height: 1.15,
    letterSpacing: -1.5,
  );

  static const wordmark = TextStyle(
    fontFamily: 'ArchivoBlack',
    fontStyle: FontStyle.italic,
    fontSize: 56,
    height: 1.2,
    letterSpacing: -2.3,
    color: AppColors.ink,
  );

  static const button = TextStyle(
    fontFamily: 'ArchivoBlack',
    fontSize: 22,
    height: 1.2,
    letterSpacing: -0.6,
    color: AppColors.ink,
  );

  static const body = TextStyle(
    fontFamily: 'DMSans',
    fontSize: 18,
    height: 1.4,
    fontWeight: FontWeight.w600,
    color: AppColors.ink,
  );
}

abstract final class AppTheme {
  static const contentOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: AppColors.ivory,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    fontFamily: 'DMSans',
    scaffoldBackgroundColor: AppColors.ivory,
    colorScheme: const ColorScheme.light(
      primary: AppColors.lime,
      onPrimary: AppColors.ink,
      secondary: AppColors.warning,
      onSecondary: AppColors.ink,
      surface: AppColors.ivory,
      onSurface: AppColors.ink,
    ),
    textTheme: const TextTheme(
      headlineLarge: AppTypography.heading,
      bodyLarge: AppTypography.body,
      bodyMedium: AppTypography.body,
      labelLarge: AppTypography.button,
    ),
    iconTheme: const IconThemeData(color: AppColors.ink, size: 28),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: AppTypography.body.copyWith(
        color: AppColors.white,
        fontSize: 15,
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
