import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);

    final headingFont = GoogleFonts.outfit;
    final bodyFont = GoogleFonts.inter;

    final colorScheme = ColorScheme(
      brightness: Brightness.light,
      primary: AppColors.courtGreen,
      onPrimary: AppColors.shuttleWhite,
      primaryContainer: AppColors.courtGreenLight,
      onPrimaryContainer: AppColors.shuttleWhite,
      secondary: AppColors.shuttleAmber,
      onSecondary: AppColors.courtInk,
      secondaryContainer: AppColors.lineLime,
      onSecondaryContainer: AppColors.courtGreen,
      tertiary: AppColors.lineLimeBright,
      onTertiary: AppColors.courtGreen,
      error: AppColors.error,
      onError: Colors.white,
      surface: AppColors.shuttleWhite,
      onSurface: AppColors.courtInk,
      surfaceContainerHighest: AppColors.courtChalk,
      outline: AppColors.courtLine,
      outlineVariant: AppColors.courtChalk,
      shadow: Colors.black,
      scrim: Colors.black54,
      inverseSurface: AppColors.courtGreenDark,
      onInverseSurface: AppColors.shuttleWhite,
      inversePrimary: AppColors.lineLime,
    );

    final textTheme = TextTheme(
      displayLarge: headingFont(fontWeight: FontWeight.w700, fontSize: 40, letterSpacing: -0.5, color: AppColors.courtGreen),
      displayMedium: headingFont(fontWeight: FontWeight.w700, fontSize: 32, letterSpacing: -0.5, color: AppColors.courtGreen),
      displaySmall: headingFont(fontWeight: FontWeight.w700, fontSize: 26, letterSpacing: -0.5, color: AppColors.courtGreen),
      headlineLarge: headingFont(fontWeight: FontWeight.w700, fontSize: 24, letterSpacing: -0.5, color: AppColors.courtGreen),
      headlineMedium: headingFont(fontWeight: FontWeight.w700, fontSize: 22, letterSpacing: -0.5, color: AppColors.courtGreen),
      headlineSmall: headingFont(fontWeight: FontWeight.w600, fontSize: 18, letterSpacing: -0.5, color: AppColors.courtGreen),
      titleLarge: headingFont(fontWeight: FontWeight.w600, fontSize: 18, letterSpacing: -0.3, color: AppColors.courtInk),
      titleMedium: headingFont(fontWeight: FontWeight.w600, fontSize: 16, color: AppColors.courtInk),
      titleSmall: headingFont(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.courtInk),
      bodyLarge: bodyFont(fontWeight: FontWeight.w400, fontSize: 16, color: AppColors.courtInk),
      bodyMedium: bodyFont(fontWeight: FontWeight.w400, fontSize: 14, color: AppColors.courtInk),
      bodySmall: bodyFont(fontWeight: FontWeight.w400, fontSize: 12, color: AppColors.courtShadow),
      labelLarge: bodyFont(fontWeight: FontWeight.w600, fontSize: 14, color: AppColors.courtInk),
      labelMedium: bodyFont(fontWeight: FontWeight.w500, fontSize: 13, color: AppColors.courtInk),
      labelSmall: bodyFont(fontWeight: FontWeight.w500, fontSize: 11, color: AppColors.courtShadow, letterSpacing: 0.5),
    );

    return base.copyWith(
      colorScheme: colorScheme,
      scaffoldBackgroundColor: AppColors.shuttleWhite,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.shuttleWhite,
        foregroundColor: AppColors.courtGreen,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        iconTheme: const IconThemeData(color: AppColors.courtGreen),
        titleTextStyle: headingFont(fontWeight: FontWeight.w700, fontSize: 20, color: AppColors.courtGreen, letterSpacing: -0.3),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.courtLine, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.courtChalk,
        hintStyle: bodyFont(color: AppColors.courtShadow, fontSize: 14),
        labelStyle: bodyFont(color: AppColors.courtShadow, fontSize: 13, fontWeight: FontWeight.w500),
        floatingLabelStyle: bodyFont(color: AppColors.courtGreen, fontSize: 13, fontWeight: FontWeight.w500),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: Colors.transparent),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.courtGreen, width: 2),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        ),
        errorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 2),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        ),
        focusedErrorBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: AppColors.error, width: 2),
          borderRadius: BorderRadius.only(topLeft: Radius.circular(8), topRight: Radius.circular(8)),
        ),
        errorStyle: bodyFont(color: AppColors.error, fontSize: 12, fontWeight: FontWeight.w500),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.courtInk,
        contentTextStyle: bodyFont(color: AppColors.shuttleWhite, fontSize: 14, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.courtLine,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.courtGreen, size: 22),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.courtGreen;
          return Colors.white;
        }),
        checkColor: WidgetStateProperty.all(AppColors.shuttleWhite),
        side: const BorderSide(color: AppColors.courtLine, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return AppColors.courtLine;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return AppColors.courtGreen;
          return AppColors.courtChalk;
        }),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.courtChalk,
        selectedColor: AppColors.courtGreen,
        labelStyle: bodyFont(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.courtInk),
        secondaryLabelStyle: bodyFont(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.shuttleWhite),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.courtGreen,
        linearTrackColor: AppColors.courtChalk,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.shuttleWhite,
        elevation: 8,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titleTextStyle: headingFont(fontWeight: FontWeight.w700, fontSize: 20, color: AppColors.courtGreen, letterSpacing: -0.3),
        contentTextStyle: bodyFont(fontSize: 14, color: AppColors.courtInk),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.shuttleWhite,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.iOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.windows: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.macOS: _FadeSlidePageTransitionsBuilder(),
          TargetPlatform.linux: _FadeSlidePageTransitionsBuilder(),
        },
      ),
    );
  }
}

class _FadeSlidePageTransitionsBuilder extends PageTransitionsBuilder {
  const _FadeSlidePageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.025),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}
