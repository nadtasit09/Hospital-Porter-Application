import 'package:flutter/material.dart';

import 'login_page.dart';

/// ชุดสีหลักของแอป
class AppColors {
  static const primary = Color(0xFF6541C1);
  static const background = Color(0xFFF7F7FA);
  static const surface = Colors.white;
  static const lightPurple = Color(0xFFF0EBFA);
  static const text = Color(0xFF211B30);
  static const secondaryText = Color(0xFF706A7C);
  static const border = Color(0xFFE5E1EC);
}

/// ตัวแอปและรูปแบบที่ใช้ร่วมกันทุกหน้า
class PorterApp extends StatelessWidget {
  const PorterApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.primary,
      onPrimary: Colors.white,
      primaryContainer: AppColors.lightPurple,
      onPrimaryContainer: const Color(0xFF382064),
      surface: AppColors.surface,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.secondaryText,
      outline: const Color(0xFF948B9F),
      outlineVariant: AppColors.border,
    );

    OutlineInputBorder fieldBorder(
      Color color, {
      double width = 1,
    }) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: color,
          width: width,
        ),
      );
    }

    return MaterialApp(
      title: 'ระบบเรียกพนักงานเปล',
      debugShowCheckedModeBanner: false,

      // เปิดหน้าล็อกอินทันที
      home: const LoginPage(),

      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: AppColors.background,
        visualDensity: VisualDensity.standard,
        materialTapTargetSize: MaterialTapTargetSize.padded,

        // ลำดับขนาดข้อความ
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
            fontSize: 34,
            height: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
          headlineMedium: TextStyle(
            fontSize: 28,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
          headlineSmall: TextStyle(
            fontSize: 24,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
          titleLarge: TextStyle(
            fontSize: 22,
            height: 1.4,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
          titleMedium: TextStyle(
            fontSize: 17,
            height: 1.45,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
          titleSmall: TextStyle(
            fontSize: 14,
            height: 1.45,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
          bodyLarge: TextStyle(
            fontSize: 16,
            height: 1.55,
            color: AppColors.text,
          ),
          bodyMedium: TextStyle(
            fontSize: 14,
            height: 1.55,
            color: AppColors.secondaryText,
          ),
          bodySmall: TextStyle(
            fontSize: 12,
            height: 1.5,
            color: AppColors.secondaryText,
          ),
          labelLarge: TextStyle(
            fontSize: 16,
            height: 1.4,
            fontWeight: FontWeight.w600,
          ),
        ),

        // แถบด้านบนโปร่งและไม่มีเงาหนัก
        appBarTheme: const AppBarTheme(
          toolbarHeight: 64,
          backgroundColor: AppColors.background,
          foregroundColor: AppColors.text,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),

        // ปุ่มหลัก
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFE5DFF0),
            disabledForegroundColor: const Color(0xFF72677F),
            minimumSize: const Size(64, 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            elevation: 0,
            animationDuration: const Duration(milliseconds: 180),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // ปุ่มรอง
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(64, 56),
            padding: const EdgeInsets.symmetric(
              horizontal: 24,
              vertical: 16,
            ),
            side: const BorderSide(color: AppColors.border),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(48, 48),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // ช่องกรอกเน้นขอบเฉพาะช่องที่กำลังใช้งาน
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 18,
          ),
          labelStyle: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 15,
          ),
          hintStyle: const TextStyle(
            color: AppColors.secondaryText,
            fontSize: 15,
          ),
          floatingLabelStyle: const TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
          prefixIconColor: AppColors.secondaryText,
          suffixIconColor: AppColors.secondaryText,
          border: fieldBorder(AppColors.border),
          enabledBorder: fieldBorder(AppColors.border),
          focusedBorder: fieldBorder(
            AppColors.primary,
            width: 1.8,
          ),
          disabledBorder: fieldBorder(AppColors.border),
          errorBorder: fieldBorder(colorScheme.error),
          focusedErrorBorder: fieldBorder(
            colorScheme.error,
            width: 1.8,
          ),
          errorMaxLines: 3,
          helperMaxLines: 3,
        ),

        // แท็บเป็นเส้นใต้ ไม่เพิ่มกรอบซ้อน
        tabBarTheme: const TabBarThemeData(
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.secondaryText,
          indicatorColor: AppColors.primary,
          indicatorSize: TabBarIndicatorSize.label,
          dividerColor: AppColors.border,
          labelStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          unselectedLabelStyle: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),

        dividerTheme: const DividerThemeData(
          color: AppColors.border,
          thickness: 1,
          space: 24,
        ),

        // ข้อความแจ้งผลขนาดกระชับ
        snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.text,
          elevation: 0,
          insetPadding: const EdgeInsets.all(16),
          contentTextStyle: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            height: 1.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}