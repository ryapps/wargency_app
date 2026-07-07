import 'package:flutter/material.dart';
import 'package:wargency_app/core/theme/colors.dart';
import 'app_text_theme.dart';

class AppTheme {
  AppTheme._();

  static ThemeData light = ThemeData(
    useMaterial3: true,
    textTheme: AppTextTheme.textTheme,
    scaffoldBackgroundColor: AppColors.background,
    colorSchemeSeed: AppColors.primary

  );
}