import 'package:flutter/material.dart';

/// Design system: "Accessible & Ethical" (from the ui-ux-pro-max skill) —
/// high-contrast navy text, one blue primary, calm neutral surfaces,
/// 48 px touch targets and clear focus states. Font: IBM Plex Sans Arabic.
class AppColors {
  static const brand = Color(0xFF0369A1); // primary blue (sky-700)
  static const navy = Color(0xFF0F172A); // headings / foreground
  static const lost = Color(0xFFC2410C); // orange-700: 5.2:1 on white
  static const found = Color(0xFF0F766E); // teal-700: 5.5:1 on white
  static const background = Color(0xFFF8FAFC);
  static const border = Color(0xFFE2E8F0);
  static const muted = Color(0xFF475569);

  // Dark-mode counterparts (lighter tints keep 4.5:1 on dark surfaces).
  static const lostDark = Color(0xFFFB923C);
  static const foundDark = Color(0xFF2DD4BF);
}

const fontFamily = 'IBMPlexSansArabic';

/// Lost / found colour for the current brightness.
Color typeColor(BuildContext context, bool lost) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return lost ? (dark ? AppColors.lostDark : AppColors.lost) : (dark ? AppColors.foundDark : AppColors.found);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final base = ColorScheme.fromSeed(seedColor: AppColors.brand, brightness: brightness);
  final scheme = dark
      ? base.copyWith(
          primary: const Color(0xFF38BDF8),
          onPrimary: AppColors.navy,
          surface: const Color(0xFF0B1220),
          onSurface: const Color(0xFFF1F5F9),
          surfaceContainerLowest: const Color(0xFF0B1220),
          surfaceContainerLow: const Color(0xFF111A2E),
          surfaceContainer: const Color(0xFF142036),
          surfaceContainerHigh: const Color(0xFF1B2740),
          surfaceContainerHighest: const Color(0xFF22304C),
          outline: const Color(0xFF64748B),
          outlineVariant: const Color(0xFF334155),
          onSurfaceVariant: const Color(0xFF94A3B8),
        )
      : base.copyWith(
          primary: AppColors.brand,
          onPrimary: Colors.white,
          primaryContainer: const Color(0xFFE0F2FE),
          onPrimaryContainer: const Color(0xFF0C4A6E),
          secondaryContainer: const Color(0xFFEFF6FF),
          onSecondaryContainer: AppColors.navy,
          tertiaryContainer: const Color(0xFFFFF7ED),
          onTertiaryContainer: const Color(0xFF7C2D12),
          tertiary: AppColors.lost,
          surface: Colors.white,
          onSurface: AppColors.navy,
          surfaceContainerLowest: Colors.white,
          surfaceContainerLow: AppColors.background,
          surfaceContainer: const Color(0xFFF1F5F9),
          surfaceContainerHigh: const Color(0xFFEDF1F6),
          surfaceContainerHighest: const Color(0xFFE8ECF1),
          outline: const Color(0xFF94A3B8),
          outlineVariant: AppColors.border,
          onSurfaceVariant: AppColors.muted,
          error: const Color(0xFFDC2626),
        );

  final radius = BorderRadius.circular(12);
  final textTheme = (dark ? Typography.material2021().white : Typography.material2021().black)
      .apply(fontFamily: fontFamily, bodyColor: scheme.onSurface, displayColor: scheme.onSurface)
      .copyWith(
        headlineSmall: TextStyle(fontFamily: fontFamily, fontSize: 22, height: 1.35, fontWeight: FontWeight.w700, color: scheme.onSurface),
        titleLarge: TextStyle(fontFamily: fontFamily, fontSize: 20, height: 1.35, fontWeight: FontWeight.w700, color: scheme.onSurface),
        titleMedium: TextStyle(fontFamily: fontFamily, fontSize: 16, height: 1.4, fontWeight: FontWeight.w600, color: scheme.onSurface),
        bodyLarge: TextStyle(fontFamily: fontFamily, fontSize: 16, height: 1.55, color: scheme.onSurface),
        bodyMedium: TextStyle(fontFamily: fontFamily, fontSize: 14.5, height: 1.55, color: scheme.onSurface),
        bodySmall: TextStyle(fontFamily: fontFamily, fontSize: 13, height: 1.5, color: scheme.onSurfaceVariant),
        labelLarge: const TextStyle(fontFamily: fontFamily, fontSize: 15, fontWeight: FontWeight.w600),
      );

  const buttonSize = Size(64, 48);
  final buttonShape = RoundedRectangleBorder(borderRadius: radius);

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: fontFamily,
    textTheme: textTheme,
    scaffoldBackgroundColor: dark ? scheme.surface : AppColors.background,
    visualDensity: VisualDensity.standard,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? scheme.surface : AppColors.background,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
    ),
    cardTheme: CardThemeData(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      color: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: scheme.outlineVariant)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outline)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.outlineVariant)),
      focusedBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.primary, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error)),
      focusedErrorBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: scheme.error, width: 2)),
      labelStyle: TextStyle(color: scheme.onSurfaceVariant),
      hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.8)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(minimumSize: buttonSize, shape: buttonShape, textStyle: textTheme.labelLarge),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: buttonShape,
        side: BorderSide(color: scheme.outline),
        foregroundColor: scheme.onSurface,
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(minimumSize: const Size(48, 48), shape: buttonShape, textStyle: textTheme.labelLarge),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      extendedTextStyle: textTheme.labelLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      indicatorColor: scheme.primaryContainer,
      elevation: 0,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontFamily: fontFamily,
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? scheme.primary : scheme.onSurfaceVariant),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      side: BorderSide(color: scheme.outlineVariant),
      backgroundColor: scheme.surfaceContainerLowest,
      labelStyle: TextStyle(fontFamily: fontFamily, fontSize: 13, color: scheme.onSurface),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: scheme.primaryContainer,
        selectedForegroundColor: dark ? scheme.onSurface : const Color(0xFF0C4A6E),
        side: BorderSide(color: scheme.outlineVariant),
        textStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w600),
      ),
    ),
    searchBarTheme: SearchBarThemeData(
      elevation: const WidgetStatePropertyAll(0),
      backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerLowest),
      side: WidgetStatePropertyAll(BorderSide(color: scheme.outlineVariant)),
      shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: radius)),
      constraints: const BoxConstraints(minHeight: 52),
      hintStyle: WidgetStatePropertyAll(TextStyle(fontFamily: fontFamily, color: scheme.onSurfaceVariant)),
    ),
    listTileTheme: ListTileThemeData(
      minTileHeight: 56,
      iconColor: scheme.onSurfaceVariant,
      titleTextStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
      subtitleTextStyle: textTheme.bodySmall,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: textTheme.titleLarge,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: radius),
      contentTextStyle: const TextStyle(fontFamily: fontFamily, fontSize: 14.5, color: Colors.white),
    ),
    tabBarTheme: TabBarThemeData(
      labelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w700),
      unselectedLabelStyle: const TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: scheme.outlineVariant,
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant, space: 1),
    badgeTheme: BadgeThemeData(backgroundColor: scheme.error, textStyle: const TextStyle(fontFamily: fontFamily, fontSize: 11)),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
  );
}

const statusLabels = {
  'pending': 'Pending review',
  'approved': 'Published',
  'rejected': 'Rejected',
  'matched': 'Matched',
  'returned': 'Returned',
  'closed': 'Closed',
  'suggested': 'Suggested',
  'confirmed': 'Confirmed',
  'dismissed': 'Dismissed',
  'cancelled': 'Cancelled',
};

/// Status colours with >= 4.5:1 text contrast: -700 shades on light surfaces,
/// -300/-400 shades on dark surfaces.
Color statusColor(String s, {bool dark = false}) => switch (s) {
      'pending' || 'suggested' => dark ? const Color(0xFFFBBF24) : const Color(0xFFB45309), // amber
      'approved' || 'confirmed' => dark ? const Color(0xFF4ADE80) : const Color(0xFF15803D), // green
      'rejected' => dark ? const Color(0xFFF87171) : const Color(0xFFB91C1C), // red
      'matched' => dark ? const Color(0xFFC4B5FD) : const Color(0xFF6D28D9), // violet
      'returned' => dark ? const Color(0xFF7DD3FC) : const Color(0xFF0369A1), // sky
      _ => dark ? const Color(0xFFCBD5E1) : const Color(0xFF475569), // slate
    };

IconData statusIcon(String s) => switch (s) {
      'pending' || 'suggested' => Icons.schedule,
      'approved' || 'confirmed' => Icons.check_circle_outline,
      'rejected' => Icons.block,
      'matched' => Icons.link,
      'returned' => Icons.volunteer_activism_outlined,
      _ => Icons.remove_circle_outline,
    };
