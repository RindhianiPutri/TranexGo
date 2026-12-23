
import 'package:flutter/material.dart';

// ==========================================================
// TRANEXGO - MINIMALIST DESIGN SYSTEM
// ==========================================================

class AppColors {
  AppColors._();

  // ========================================================
  // PRIMARY COLORS
  // ========================================================

  static const navy = Color(0xFF16324F);
  static const navyDark = Color(0xFF10243A);

  static const blue = navy;
  static const blueDark = navyDark;

  static const sky = Color(0xFF3973A8);

  // ========================================================
  // BACKGROUND & SURFACE
  // ========================================================

  static const background = Color(0xFFF7F8FA);
  static const surface = Color(0xFFFFFFFF);

  static const blueSoft = Color(0xFFF0F4F8);
  static const bluePale = background;

  static const white = Color(0xFFFFFFFF);

  static const surfaceMuted = Color(0xFFF2F4F7);

  // ========================================================
  // TEXT COLORS
  // ========================================================

  static const ink = Color(0xFF1E293B);
  static const muted = Color(0xFF64748B);
  static const textLight = Color(0xFF94A3B8);

  // ========================================================
  // BORDER & DIVIDER
  // ========================================================

  static const border = Color(0xFFE2E6EC);
  static const divider = Color(0xFFE9EDF2);

  // ========================================================
  // STATUS COLORS
  // ========================================================

  static const success = Color(0xFF23845B);
  static const successSoft = Color(0xFFEDF7F1);

  static const warning = Color(0xFFB88725);
  static const warningSoft = Color(0xFFFFF8E8);

  static const error = Color(0xFFC64545);
  static const errorSoft = Color(0xFFFDF0F0);

  static const info = Color(0xFF3973A8);
  static const infoSoft = Color(0xFFEDF3F9);

  static const mint = successSoft;

  // ========================================================
  // ALIAS WARNA LAMA
  // Jangan dihapus agar file lama tetap kompatibel.
  // ========================================================

  static const lavender = navy;
  static const lavenderDark = navyDark;
  static const lavenderSoft = blueSoft;
  static const lavenderPale = bluePale;
  static const lilac = sky;
}

// ==========================================================
// STANDAR UKURAN DAN SPACING
// ==========================================================

class AppSizes {
  AppSizes._();

  // Spacing
  static const double spaceXS = 4;
  static const double spaceS = 8;
  static const double spaceM = 12;
  static const double spaceL = 16;
  static const double spaceXL = 24;
  static const double spaceXXL = 32;

  // Border radius
  static const double radiusSmall = 6;
  static const double radiusMedium = 10;
  static const double radiusLarge = 12;
  static const double radiusXL = 16;

  // Ukuran font
  static const double fontCaption = 11;
  static const double fontSmall = 12;
  static const double fontBody = 14;
  static const double fontCardTitle = 15;
  static const double fontSection = 17;
  static const double fontTitle = 20;
  static const double fontHeading = 24;

  // Ukuran komponen
  static const double buttonHeight = 46;
  static const double inputHeight = 48;

  static const double iconSmall = 16;
  static const double iconMedium = 20;
  static const double iconLarge = 24;

  static const double cardPadding = 16;
  static const double pagePadding = 20;

  static const double maxContentWidth = 680;
  static const double maxFormWidth = 480;
  static const double maxAdminWidth = 1280;

  static const double borderWidth = 1;
}

// ==========================================================
// DEKORASI KOMPONEN
// ==========================================================

class AppDecorations {
  AppDecorations._();

  // Kartu putih standar.
  static BoxDecoration get card {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusLarge,
      ),
      border: Border.all(
        color: AppColors.border,
        width: 1,
      ),
    );
  }

  // Kartu informasi.
  static BoxDecoration get softCard {
    return BoxDecoration(
      color: AppColors.blueSoft,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusLarge,
      ),
    );
  }

  // Kartu navy.
  static BoxDecoration get primaryCard {
    return BoxDecoration(
      color: AppColors.navy,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusLarge,
      ),
    );
  }

  // Kartu dengan bayangan yang sangat halus.
  static BoxDecoration get elevatedCard {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusLarge,
      ),
      border: Border.all(
        color: AppColors.border,
      ),
      boxShadow: [
        BoxShadow(
          color: AppColors.navy.withValues(
            alpha: 0.025,
          ),
          blurRadius: 12,
          offset: const Offset(0, 3),
        ),
      ],
    );
  }

  // Status berhasil.
  static BoxDecoration get successCard {
    return BoxDecoration(
      color: AppColors.successSoft,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusMedium,
      ),
    );
  }

  // Status menunggu.
  static BoxDecoration get warningCard {
    return BoxDecoration(
      color: AppColors.warningSoft,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusMedium,
      ),
    );
  }

  // Status gagal.
  static BoxDecoration get errorCard {
    return BoxDecoration(
      color: AppColors.errorSoft,
      borderRadius: BorderRadius.circular(
        AppSizes.radiusMedium,
      ),
    );
  }
}

// ==========================================================
// THEME UTAMA TRANEXGO
// ==========================================================

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    // ======================================================
    // COLOR SCHEME
    // ======================================================

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.navy,
      brightness: Brightness.light,
    ).copyWith(
      primary: AppColors.navy,
      onPrimary: AppColors.white,
      primaryContainer: AppColors.blueSoft,
      onPrimaryContainer: AppColors.navy,

      secondary: AppColors.sky,
      onSecondary: AppColors.white,
      secondaryContainer: AppColors.infoSoft,
      onSecondaryContainer: AppColors.navy,

      tertiary: AppColors.success,

      surface: AppColors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,

      outline: AppColors.border,
      outlineVariant: AppColors.divider,

      error: AppColors.error,
      onError: AppColors.white,
      errorContainer: AppColors.errorSoft,

      surfaceTint: Colors.transparent,
      shadow: Colors.transparent,
    );

    // ======================================================
    // BASE THEME
    // ======================================================

    return ThemeData(
      useMaterial3: true,

      brightness: Brightness.light,
      colorScheme: scheme,

      scaffoldBackgroundColor: AppColors.background,

      canvasColor: AppColors.white,
      cardColor: AppColors.white,

      primaryColor: AppColors.navy,
      dividerColor: AppColors.divider,

      fontFamily: 'Arial',

      visualDensity: VisualDensity.standard,

      splashColor: AppColors.navy.withValues(
        alpha: 0.04,
      ),

      highlightColor: Colors.transparent,

      // ====================================================
      // TYPOGRAPHY
      // ====================================================

      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.2,
          letterSpacing: -0.8,
        ),

        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.2,
          letterSpacing: -0.6,
        ),

        displaySmall: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.25,
        ),

        headlineLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.3,
          letterSpacing: -0.5,
        ),

        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.3,
          letterSpacing: -0.3,
        ),

        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.3,
        ),

        titleLarge: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.4,
        ),

        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.4,
        ),

        titleSmall: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          height: 1.4,
        ),

        bodyLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
          height: 1.5,
        ),

        bodyMedium: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
          color: AppColors.ink,
          height: 1.5,
        ),

        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w400,
          color: AppColors.muted,
          height: 1.5,
        ),

        labelLarge: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
          letterSpacing: 0,
        ),

        labelMedium: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
          letterSpacing: 0,
        ),

        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.muted,
          letterSpacing: 0,
        ),
      ),

      // ====================================================
      // APP BAR
      // ====================================================

      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.white,

        foregroundColor: AppColors.ink,

        surfaceTintColor: Colors.transparent,

        elevation: 0,
        scrolledUnderElevation: 0,

        centerTitle: false,
        toolbarHeight: 58,

        titleSpacing: 16,

        titleTextStyle: TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Arial',
          letterSpacing: -0.3,
        ),

        iconTheme: IconThemeData(
          color: AppColors.navy,
          size: 21,
        ),
      ),

      // ====================================================
      // CARD THEME
      // ====================================================

      cardTheme: CardThemeData(
        color: AppColors.white,

        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,

        margin: EdgeInsets.zero,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusLarge,
          ),

          side: const BorderSide(
            color: AppColors.border,
            width: 1,
          ),
        ),
      ),

      // ====================================================
      // ELEVATED BUTTON
      // ====================================================

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.white,

          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,

          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,

          minimumSize: const Size(
            0,
            AppSizes.buttonHeight,
          ),

          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 12,
          ),

          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Arial',
            letterSpacing: 0,
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.radiusMedium,
            ),
          ),
        ),
      ),

      // ====================================================
      // FILLED BUTTON
      // ====================================================

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.navy,
          foregroundColor: AppColors.white,

          disabledBackgroundColor: AppColors.border,
          disabledForegroundColor: AppColors.muted,

          minimumSize: const Size(
            0,
            AppSizes.buttonHeight,
          ),

          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 12,
          ),

          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Arial',
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.radiusMedium,
            ),
          ),
        ),
      ),

      // ====================================================
      // OUTLINED BUTTON
      // ====================================================

      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.navy,
          backgroundColor: AppColors.white,

          minimumSize: const Size(
            0,
            AppSizes.buttonHeight,
          ),

          side: const BorderSide(
            color: AppColors.border,
            width: 1,
          ),

          padding: const EdgeInsets.symmetric(
            horizontal: 18,
            vertical: 12,
          ),

          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Arial',
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.radiusMedium,
            ),
          ),
        ),
      ),

      // ====================================================
      // TEXT BUTTON
      // ====================================================

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.navy,

          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),

          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFamily: 'Arial',
          ),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              AppSizes.radiusMedium,
            ),
          ),
        ),
      ),

      // ====================================================
      // TEXT FIELD & FORM
      // ====================================================

      inputDecorationTheme: InputDecorationTheme(
        filled: true,

        fillColor: AppColors.white,

        isDense: true,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 15,
        ),

        constraints: const BoxConstraints(
          minHeight: AppSizes.inputHeight,
        ),

        hintStyle: const TextStyle(
          fontSize: 13,
          color: AppColors.textLight,
          fontWeight: FontWeight.w400,
        ),

        labelStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),

        floatingLabelStyle: const TextStyle(
          color: AppColors.navy,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),

        helperStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 11,
        ),

        errorStyle: const TextStyle(
          color: AppColors.error,
          fontSize: 11,
        ),

        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,

        prefixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
        ),

        suffixIconConstraints: const BoxConstraints(
          minWidth: 44,
          minHeight: 44,
        ),

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.border,
            width: 1,
          ),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.navy,
            width: 1.4,
          ),
        ),

        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.border,
          ),
        ),

        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1,
          ),
        ),

        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusMedium,
          ),
          borderSide: const BorderSide(
            color: AppColors.error,
            width: 1.4,
          ),
        ),
      ),

      // ====================================================
      // ICON THEME
      // ====================================================

      iconTheme: const IconThemeData(
        color: AppColors.navy,
        size: AppSizes.iconMedium,
      ),

      // ====================================================
      // DIVIDER
      // ====================================================

      dividerTheme: const DividerThemeData(
        color: AppColors.divider,
        thickness: 1,
        space: 20,
      ),

      // ====================================================
      // BOTTOM NAVIGATION BAR
      // ====================================================

      bottomNavigationBarTheme:
          const BottomNavigationBarThemeData(
        backgroundColor: AppColors.white,

        elevation: 0,

        type: BottomNavigationBarType.fixed,

        selectedItemColor: AppColors.navy,
        unselectedItemColor: AppColors.muted,

        selectedIconTheme: IconThemeData(
          size: 23,
        ),

        unselectedIconTheme: IconThemeData(
          size: 21,
        ),

        selectedLabelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),

        unselectedLabelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w400,
        ),

        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),

      // ====================================================
      // MATERIAL 3 NAVIGATION BAR
      // ====================================================

      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,

        surfaceTintColor: Colors.transparent,

        elevation: 0,
        height: 64,

        indicatorColor: AppColors.blueSoft,

        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),

        iconTheme:
            WidgetStateProperty.resolveWith<IconThemeData>(
          (states) {
            final selected = states.contains(
              WidgetState.selected,
            );

            return IconThemeData(
              color: selected
                  ? AppColors.navy
                  : AppColors.muted,

              size: 22,
            );
          },
        ),

        labelTextStyle:
            WidgetStateProperty.resolveWith<TextStyle>(
          (states) {
            final selected = states.contains(
              WidgetState.selected,
            );

            return TextStyle(
              fontSize: 11,

              color: selected
                  ? AppColors.navy
                  : AppColors.muted,

              fontWeight: selected
                  ? FontWeight.w700
                  : FontWeight.w400,
            );
          },
        ),
      ),

      // ====================================================
      // CHECKBOX
      // ====================================================

      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),

        side: const BorderSide(
          color: AppColors.textLight,
          width: 1.2,
        ),

        checkColor: const WidgetStatePropertyAll(
          AppColors.white,
        ),

        fillColor:
            WidgetStateProperty.resolveWith<Color>(
          (states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.border;
            }

            if (states.contains(WidgetState.selected)) {
              return AppColors.navy;
            }

            return AppColors.white;
          },
        ),
      ),

      // ====================================================
      // RADIO BUTTON
      // ====================================================

      radioTheme: RadioThemeData(
        fillColor:
            WidgetStateProperty.resolveWith<Color>(
          (states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.border;
            }

            return states.contains(WidgetState.selected)
                ? AppColors.navy
                : AppColors.textLight;
          },
        ),
      ),

      // ====================================================
      // SWITCH
      // ====================================================

      switchTheme: SwitchThemeData(
        thumbColor:
            WidgetStateProperty.resolveWith<Color>(
          (states) {
            return AppColors.white;
          },
        ),

        trackColor:
            WidgetStateProperty.resolveWith<Color>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.navy;
            }

            return AppColors.border;
          },
        ),

        trackOutlineColor:
            const WidgetStatePropertyAll(
          Colors.transparent,
        ),
      ),

      // ====================================================
      // DIALOG
      // ====================================================

      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.white,

        surfaceTintColor: Colors.transparent,

        elevation: 0,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(
            AppSizes.radiusXL,
          ),
        ),

        titleTextStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          fontFamily: 'Arial',
        ),

        contentTextStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 13,
          height: 1.6,
          fontFamily: 'Arial',
        ),
      ),

      // ====================================================
      // BOTTOM SHEET
      // ====================================================

      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.white,
        modalBackgroundColor: AppColors.white,

        surfaceTintColor: Colors.transparent,

        elevation: 0,
        modalElevation: 0,

        showDragHandle: true,

        dragHandleColor: AppColors.border,

        dragHandleSize: Size(32, 4),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(18),
          ),
        ),
      ),

      // ====================================================
      // SNACKBAR
      // ====================================================

      snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.navyDark,

        behavior: SnackBarBehavior.floating,

        elevation: 0,

        contentTextStyle: const TextStyle(
          color: AppColors.white,
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),

        actionTextColor: AppColors.white,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),

      // ====================================================
      // CHIP / STATUS LABEL
      // ====================================================

      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surfaceMuted,

        selectedColor: AppColors.blueSoft,

        disabledColor: AppColors.border,

        elevation: 0,
        pressElevation: 0,

        side: BorderSide.none,

        padding: const EdgeInsets.symmetric(
          horizontal: 8,
          vertical: 3,
        ),

        labelPadding: const EdgeInsets.symmetric(
          horizontal: 4,
        ),

        labelStyle: const TextStyle(
          color: AppColors.navy,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),

      // ====================================================
      // TAB BAR
      // ====================================================

      tabBarTheme: const TabBarThemeData(
        labelColor: AppColors.navy,

        unselectedLabelColor: AppColors.muted,

        indicatorColor: AppColors.navy,

        dividerColor: AppColors.border,

        indicatorSize: TabBarIndicatorSize.tab,

        labelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),

        unselectedLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w400,
        ),
      ),

      // ====================================================
      // LIST TILE
      // ====================================================

      listTileTheme: ListTileThemeData(
        tileColor: AppColors.white,

        selectedTileColor: AppColors.blueSoft,

        iconColor: AppColors.muted,

        textColor: AppColors.ink,

        selectedColor: AppColors.navy,

        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 2,
        ),

        horizontalTitleGap: 12,

        minVerticalPadding: 10,

        titleTextStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),

        subtitleTextStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          height: 1.4,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),

      // ====================================================
      // DATA TABLE - DASHBOARD ADMIN
      // ====================================================

      dataTableTheme: DataTableThemeData(
        headingRowColor:
            const WidgetStatePropertyAll(
          AppColors.surfaceMuted,
        ),

        dataRowColor:
            WidgetStateProperty.resolveWith<Color?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.blueSoft;
            }

            if (states.contains(WidgetState.hovered)) {
              return AppColors.background;
            }

            return AppColors.white;
          },
        ),

        headingRowHeight: 46,

        dataRowMinHeight: 48,
        dataRowMaxHeight: 60,

        horizontalMargin: 16,
        columnSpacing: 24,

        dividerThickness: 0.8,

        headingTextStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),

        dataTextStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 12,
          fontWeight: FontWeight.w400,
        ),

        decoration: BoxDecoration(
          color: AppColors.white,

          borderRadius: BorderRadius.circular(
            AppSizes.radiusLarge,
          ),
        ),
      ),

      // ====================================================
      // DROPDOWN MENU
      // ====================================================

      dropdownMenuTheme: DropdownMenuThemeData(
        textStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
        ),

        menuStyle: MenuStyle(
          backgroundColor:
              const WidgetStatePropertyAll(
            AppColors.white,
          ),

          elevation:
              const WidgetStatePropertyAll(2),

          surfaceTintColor:
              const WidgetStatePropertyAll(
            Colors.transparent,
          ),

          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(10),

              side: const BorderSide(
                color: AppColors.border,
              ),
            ),
          ),
        ),
      ),

      // ====================================================
      // POPUP MENU
      // ====================================================

      popupMenuTheme: PopupMenuThemeData(
        color: AppColors.white,

        surfaceTintColor: Colors.transparent,

        elevation: 2,

        textStyle: const TextStyle(
          color: AppColors.ink,
          fontSize: 13,
        ),

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),

          side: const BorderSide(
            color: AppColors.border,
          ),
        ),
      ),

      // ====================================================
      // DATE PICKER
      // ====================================================

      datePickerTheme: DatePickerThemeData(
        backgroundColor: AppColors.white,

        surfaceTintColor: Colors.transparent,

        headerBackgroundColor: AppColors.white,
        headerForegroundColor: AppColors.navy,

        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),

        headerHeadlineStyle: const TextStyle(
          color: AppColors.navy,
          fontSize: 22,
          fontWeight: FontWeight.w700,
        ),

        weekdayStyle: const TextStyle(
          color: AppColors.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),

        dayStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),

        dayBackgroundColor:
            WidgetStateProperty.resolveWith<Color?>(
          (states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.navy;
            }

            return null;
          },
        ),

        dayForegroundColor:
            WidgetStateProperty.resolveWith<Color?>(
          (states) {
            if (states.contains(WidgetState.disabled)) {
              return AppColors.textLight;
            }

            if (states.contains(WidgetState.selected)) {
              return AppColors.white;
            }

            return AppColors.ink;
          },
        ),
      ),

      // ====================================================
      // LOADING
      // ====================================================

      progressIndicatorTheme:
          const ProgressIndicatorThemeData(
        color: AppColors.navy,
        linearTrackColor: AppColors.border,
        circularTrackColor: AppColors.blueSoft,
      ),

      // ====================================================
      // TOOLTIP
      // ====================================================

      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.navyDark,
          borderRadius: BorderRadius.circular(6),
        ),

        textStyle: const TextStyle(
          fontSize: 11,
          color: AppColors.white,
        ),

        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
      ),

      // ====================================================
      // TEXT SELECTION
      // ====================================================

      textSelectionTheme:
          const TextSelectionThemeData(
        cursorColor: AppColors.navy,

        selectionColor: AppColors.blueSoft,

        selectionHandleColor: AppColors.navy,
      ),

      // ====================================================
      // SCROLLBAR
      // ====================================================

      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(5),

        radius: const Radius.circular(10),

        thumbColor: WidgetStatePropertyAll(
          AppColors.muted.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}
