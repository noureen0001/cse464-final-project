import 'package:flutter/material.dart';

abstract final class AppColors {
  static const primary = Color(0xFF5267D8);
  static const primaryDark = Color(0xFF4054BD);
  static const primaryLight = Color(0xFFE9EDFF);
  static const background = Color(0xFFF7F8FC);
  static const surface = Colors.white;
  static const secondarySurface = Color(0xFFF0F2F8);
  static const text = Color(0xFF20243A);
  static const secondaryText = Color(0xFF747B91);
  static const mutedText = Color(0xFFA0A6B7);
  static const success = Color(0xFF2E9B76);
  static const warning = Color(0xFFE6A23C);
  static const error = Color(0xFFD95D68);
  static const information = Color(0xFF5285D8);
  static const border = Color(0xFFE9EBF2);
  static const divider = Color(0xFFEFF0F5);

  static Color category(String value) => switch (value.toLowerCase()) {
        'tech' => const Color(0xFFE9EDFF),
        'sports' => const Color(0xFFE4F5EC),
        'cultural' => const Color(0xFFF0EAFE),
        'academic' => const Color(0xFFFFF2D8),
        'social' => const Color(0xFFFFE9EF),
        _ => secondarySurface,
      };

  static Color categoryInk(String value) => switch (value.toLowerCase()) {
        'tech' => primaryDark,
        'sports' => success,
        'cultural' => const Color(0xFF7757C2),
        'academic' => const Color(0xFFAB7418),
        'social' => const Color(0xFFC14E70),
        _ => secondaryText,
      };

  static Color status(String value) => switch (value.toLowerCase()) {
        'active' || 'going' || 'checked in' => success,
        'waiting' => warning,
        'cancelled' || 'ended' => error,
        _ => information,
      };
}
