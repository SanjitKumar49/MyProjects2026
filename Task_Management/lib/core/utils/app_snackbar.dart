import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AppSnackbar {
  AppSnackbar._();

  static void success(String title, [String? message]) => _show(
    title,
    message,
    backgroundColor: const Color(0xFF1B5E20),
    icon: Icons.check_circle_outline_rounded,
  );

  static void error(String title, [String? message]) => _show(
    title,
    message,
    backgroundColor: const Color(0xFFB3261E),
    icon: Icons.error_outline_rounded,
  );

  static void info(String title, [String? message]) => _show(
    title,
    message,
    backgroundColor: const Color(0xFF3D5AFE),
    icon: Icons.info_outline_rounded,
  );

  static void _show(
    String title,
    String? message, {
    required Color backgroundColor,
    required IconData icon,
  }) {
    Get.snackbar(
      title,
      message ?? '',
      snackPosition: SnackPosition.BOTTOM,
      backgroundColor: backgroundColor,
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      icon: Icon(icon, color: Colors.white),
      shouldIconPulse: false,
    );
  }
}
