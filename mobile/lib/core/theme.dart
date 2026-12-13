import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Semantic theme extension providing exact Light & Dark palette tokens.
@immutable
class AgroColors extends ThemeExtension<AgroColors> {
  final Color primary;
  final Color secondary;
  final Color background;
  final Color secondaryBackground;
  final Color surface;
  final Color secondarySurface;
  final Color elevatedCard;
  final Color selectedSurface;
  final Color softGreen;
  final Color softEmerald;
  final Color lightAccent;
  final Color primaryText;
  final Color secondaryText;
  final Color mutedText;
  final Color disabledText;
  final Color border;
  final Color divider;
  final Color accent;
  final Color success;
  final Color warningBg;
  final Color warningBorder;
  final Color warningText;
  final Color errorBg;
  final Color errorBorder;
  final Color errorText;
  final Color info;
  final Color infoBg;
  final Color infoBorder;
  final Color infoText;

  const AgroColors({
    required this.primary,
    required this.secondary,
    required this.background,
    required this.secondaryBackground,
    required this.surface,
    required this.secondarySurface,
    required this.elevatedCard,
    required this.selectedSurface,
    required this.softGreen,
    required this.softEmerald,
    required this.lightAccent,
    required this.primaryText,
    required this.secondaryText,
    required this.mutedText,
    required this.disabledText,
    required this.border,
    required this.divider,
    required this.accent,
    required this.success,
    required this.warningBg,
    required this.warningBorder,
    required this.warningText,
    required this.errorBg,
    required this.errorBorder,
    required this.errorText,
    required this.info,
    required this.infoBg,
    required this.infoBorder,
    required this.infoText,
  });

  static const light = AgroColors(
    primary: Color(0xFF4CAF50),
    secondary: Color(0xFF81C784),
    background: Color(0xFFF8FAF7),
    secondaryBackground: Color(0xFFF1F5F0),
    surface: Color(0xFFFFFFFF),
    secondarySurface: Color(0xFFE8F5E9),
    elevatedCard: Color(0xFFFFFFFF),
    selectedSurface: Color(0xFFE8F5E9),
    softGreen: Color(0xFFE8F5E9),
    softEmerald: Color(0xFF81C784),
    lightAccent: Color(0xFFC8E6C9),
    primaryText: Color(0xFF26352B),
    secondaryText: Color(0xFF718071),
    mutedText: Color(0xFF718071),
    disabledText: Color(0xFF9EABA0),
    border: Color(0xFFE5EDE5),
    divider: Color(0xFFE5EDE5),
    accent: Color(0xFFF57F17),
    success: Color(0xFF4CAF50),
    warningBg: Color(0xFFFFF8E1),
    warningBorder: Color(0xFFFFCA28),
    warningText: Color(0xFFE65100),
    errorBg: Color(0xFFFFEBEE),
    errorBorder: Color(0xFFEF9A9A),
    errorText: Color(0xFFB71C1C),
    info: Color(0xFF0277BD),
    infoBg: Color(0xFFE3F2FD),
    infoBorder: Color(0xFF90CAF9),
    infoText: Color(0xFF0D47A1),
  );

  static const dark = AgroColors(
    primary: Color(0xFF4ADE80),
    secondary: Color(0xFF2DD4BF),
    background: Color(0xFF111827),
    secondaryBackground: Color(0xFF151F30),
    surface: Color(0xFF1E293B),
    secondarySurface: Color(0xFF263449),
    elevatedCard: Color(0xFF263449),
    selectedSurface: Color(0xFF263B50),
    softGreen: Color(0xFF263B50),
    softEmerald: Color(0xFF86EFAC),
    lightAccent: Color(0xFFA7F3D0),
    primaryText: Color(0xFFF8FAFC),
    secondaryText: Color(0xFFCBD5E1),
    mutedText: Color(0xFF94A3B8),
    disabledText: Color(0xFF64748B),
    border: Color(0xFF334155),
    divider: Color(0xFF29364A),
    accent: Color(0xFFFBBF24),
    success: Color(0xFF4ADE80),
    warningBg: Color(0xFF2B2518),
    warningBorder: Color(0xFFFBBF24),
    warningText: Color(0xFFFBBF24),
    errorBg: Color(0xFF311B27),
    errorBorder: Color(0xFFFB7185),
    errorText: Color(0xFFFB7185),
    info: Color(0xFF38BDF8),
    infoBg: Color(0xFF162C3D),
    infoBorder: Color(0xFF38BDF8),
    infoText: Color(0xFF38BDF8),
  );

  @override
  AgroColors copyWith({
    Color? primary,
    Color? secondary,
    Color? background,
    Color? secondaryBackground,
    Color? surface,
    Color? secondarySurface,
    Color? elevatedCard,
    Color? selectedSurface,
    Color? softGreen,
    Color? softEmerald,
    Color? lightAccent,
    Color? primaryText,
    Color? secondaryText,
    Color? mutedText,
    Color? disabledText,
    Color? border,
    Color? divider,
    Color? accent,
    Color? success,
    Color? warningBg,
    Color? warningBorder,
    Color? warningText,
    Color? errorBg,
    Color? errorBorder,
    Color? errorText,
    Color? info,
    Color? infoBg,
    Color? infoBorder,
    Color? infoText,
  }) {
    return AgroColors(
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      background: background ?? this.background,
      secondaryBackground: secondaryBackground ?? this.secondaryBackground,
      surface: surface ?? this.surface,
      secondarySurface: secondarySurface ?? this.secondarySurface,
      elevatedCard: elevatedCard ?? this.elevatedCard,
      selectedSurface: selectedSurface ?? this.selectedSurface,
      softGreen: softGreen ?? this.softGreen,
      softEmerald: softEmerald ?? this.softEmerald,
      lightAccent: lightAccent ?? this.lightAccent,
      primaryText: primaryText ?? this.primaryText,
      secondaryText: secondaryText ?? this.secondaryText,
      mutedText: mutedText ?? this.mutedText,
      disabledText: disabledText ?? this.disabledText,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      accent: accent ?? this.accent,
      success: success ?? this.success,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      warningText: warningText ?? this.warningText,
      errorBg: errorBg ?? this.errorBg,
      errorBorder: errorBorder ?? this.errorBorder,
      errorText: errorText ?? this.errorText,
      info: info ?? this.info,
      infoBg: infoBg ?? this.infoBg,
      infoBorder: infoBorder ?? this.infoBorder,
      infoText: infoText ?? this.infoText,
    );
  }

  @override
  AgroColors lerp(ThemeExtension<AgroColors>? other, double t) {
    if (other is! AgroColors) return this;
    return AgroColors(
      primary: Color.lerp(primary, other.primary, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      background: Color.lerp(background, other.background, t)!,
      secondaryBackground: Color.lerp(secondaryBackground, other.secondaryBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      secondarySurface: Color.lerp(secondarySurface, other.secondarySurface, t)!,
      elevatedCard: Color.lerp(elevatedCard, other.elevatedCard, t)!,
      selectedSurface: Color.lerp(selectedSurface, other.selectedSurface, t)!,
      softGreen: Color.lerp(softGreen, other.softGreen, t)!,
      softEmerald: Color.lerp(softEmerald, other.softEmerald, t)!,
      lightAccent: Color.lerp(lightAccent, other.lightAccent, t)!,
      primaryText: Color.lerp(primaryText, other.primaryText, t)!,
      secondaryText: Color.lerp(secondaryText, other.secondaryText, t)!,
      mutedText: Color.lerp(mutedText, other.mutedText, t)!,
      disabledText: Color.lerp(disabledText, other.disabledText, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      success: Color.lerp(success, other.success, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      errorBg: Color.lerp(errorBg, other.errorBg, t)!,
      errorBorder: Color.lerp(errorBorder, other.errorBorder, t)!,
      errorText: Color.lerp(errorText, other.errorText, t)!,
      info: Color.lerp(info, other.info, t)!,
      infoBg: Color.lerp(infoBg, other.infoBg, t)!,
      infoBorder: Color.lerp(infoBorder, other.infoBorder, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
    );
  }
}

class AppTheme {
  // Light Color Palette (unchanged)
  static const Color primaryGreen = Color(0xFF4CAF50);
  static const Color secondaryGreen = Color(0xFF81C784);
  static const Color softGreen = Color(0xFFE8F5E9);
  static const Color backgroundLight = Color(0xFFF8FAF7);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color primaryTextLight = Color(0xFF26352B);
  static const Color secondaryTextLight = Color(0xFF718071);
  static const Color cardBorder = Color(0xFFE5EDE5);

  // Dark Color Palette: Midnight Navy + Fresh Emerald
  static const Color darkBackground = Color(0xFF111827);
  static const Color darkSecondaryBackground = Color(0xFF151F30);
  static const Color darkCardBackground = Color(0xFF1E293B);
  static const Color darkElevatedCard = Color(0xFF263449);
  static const Color darkSelectedSurface = Color(0xFF263B50);

  static const Color darkPrimaryEmerald = Color(0xFF4ADE80);
  static const Color darkSecondaryMint = Color(0xFF2DD4BF);
  static const Color darkSoftEmerald = Color(0xFF86EFAC);
  static const Color darkLightAccent = Color(0xFFA7F3D0);
  static const Color darkOnPrimary = Color(0xFF0F172A);

  static const Color darkMainText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFFCBD5E1);
  static const Color darkMutedText = Color(0xFF94A3B8);
  static const Color darkDisabledText = Color(0xFF64748B);

  static const Color darkBorder = Color(0xFF334155);
  static const Color darkDivider = Color(0xFF29364A);

  static const Color darkSuccess = Color(0xFF4ADE80);
  static const Color darkWarning = Color(0xFFFBBF24);
  static const Color darkError = Color(0xFFFB7185);
  static const Color darkInfo = Color(0xFF38BDF8);

  /// Helper to read semantic theme tokens cleanly inside any widget.
  static AgroColors colors(BuildContext context) {
    return Theme.of(context).extension<AgroColors>() ??
        (Theme.of(context).brightness == Brightness.dark ? AgroColors.dark : AgroColors.light);
  }

  static bool isDark(BuildContext context) => Theme.of(context).brightness == Brightness.dark;

  static ThemeData lightTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    extensions: const [AgroColors.light],
    colorScheme: const ColorScheme.light(
      primary: primaryGreen,
      onPrimary: Colors.white,
      secondary: secondaryGreen,
      onSecondary: primaryTextLight,
      tertiary: Color(0xFFF57F17),
      surface: surfaceLight,
      onSurface: primaryTextLight,
      onSurfaceVariant: secondaryTextLight,
      surfaceContainerHighest: softGreen,
      outline: cardBorder,
    ),
    scaffoldBackgroundColor: backgroundLight,
    textTheme: GoogleFonts.notoSansDevanagariTextTheme(ThemeData.light().textTheme).apply(
      bodyColor: primaryTextLight,
      displayColor: primaryTextLight,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: primaryGreen,
      foregroundColor: Colors.white,
      elevation: 1,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryGreen,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        elevation: 1,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primaryGreen,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: primaryGreen, width: 1.8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    cardTheme: CardThemeData(
      color: surfaceLight,
      elevation: 1.5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: cardBorder, width: 1),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    ),
    dividerTheme: const DividerThemeData(color: cardBorder, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: surfaceLight,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceLight,
      labelStyle: const TextStyle(color: secondaryTextLight),
      hintStyle: const TextStyle(color: secondaryTextLight),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: cardBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: cardBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: primaryGreen, width: 2)),
    ),
  );

  static ThemeData darkTheme = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    extensions: const [AgroColors.dark],
    colorScheme: const ColorScheme.dark(
      primary: darkPrimaryEmerald,
      onPrimary: darkOnPrimary,
      secondary: darkSecondaryMint,
      onSecondary: darkOnPrimary,
      tertiary: darkWarning,
      onTertiary: darkOnPrimary,
      surface: darkCardBackground,
      onSurface: darkMainText,
      onSurfaceVariant: darkSecondaryText,
      surfaceContainerLowest: darkBackground,
      surfaceContainerLow: darkSecondaryBackground,
      surfaceContainer: darkCardBackground,
      surfaceContainerHigh: darkElevatedCard,
      surfaceContainerHighest: darkSelectedSurface,
      outline: darkBorder,
      outlineVariant: darkDivider,
      error: darkError,
      onError: darkOnPrimary,
    ),
    scaffoldBackgroundColor: darkBackground,
    canvasColor: darkSecondaryBackground,
    textTheme: GoogleFonts.notoSansDevanagariTextTheme(ThemeData.dark().textTheme).apply(
      bodyColor: darkMainText,
      displayColor: darkMainText,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: darkSecondaryBackground,
      foregroundColor: darkMainText,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: true,
      shape: Border(bottom: BorderSide(color: darkDivider, width: 1)),
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkMainText),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: darkPrimaryEmerald,
      unselectedLabelColor: darkMutedText,
      indicatorColor: darkPrimaryEmerald,
      dividerColor: darkDivider,
    ),
    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: darkSecondaryBackground,
      selectedItemColor: darkPrimaryEmerald,
      unselectedItemColor: darkMutedText,
      type: BottomNavigationBarType.fixed,
      elevation: 4,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: darkSecondaryBackground,
      indicatorColor: darkSelectedSurface,
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: darkPrimaryEmerald);
        }
        return const IconThemeData(color: darkMutedText);
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const TextStyle(color: darkPrimaryEmerald, fontSize: 12, fontWeight: FontWeight.w600);
        }
        return const TextStyle(color: darkMutedText, fontSize: 12);
      }),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: darkPrimaryEmerald,
        foregroundColor: darkOnPrimary,
        disabledBackgroundColor: darkElevatedCard,
        disabledForegroundColor: darkDisabledText,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        elevation: 1,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: darkPrimaryEmerald,
        disabledForegroundColor: darkDisabledText,
        minimumSize: const Size.fromHeight(50),
        side: const BorderSide(color: darkPrimaryEmerald, width: 1.6),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: darkSecondaryMint,
        disabledForegroundColor: darkDisabledText,
      ),
    ),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: darkPrimaryEmerald,
      foregroundColor: darkOnPrimary,
      elevation: 3,
    ),
    cardTheme: CardThemeData(
      color: darkCardBackground,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black54,
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: darkBorder, width: 1),
      ),
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
    ),
    dividerTheme: const DividerThemeData(color: darkDivider, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: darkCardBackground,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkMainText),
      contentTextStyle: const TextStyle(fontSize: 14, color: darkSecondaryText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: darkBorder),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: darkCardBackground,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: darkElevatedCard,
      surfaceTintColor: Colors.transparent,
      textStyle: const TextStyle(color: darkMainText),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: darkBorder),
      ),
    ),
    chipTheme: const ChipThemeData(
      backgroundColor: darkElevatedCard,
      selectedColor: darkSelectedSurface,
      secondarySelectedColor: darkSelectedSurface,
      checkmarkColor: darkPrimaryEmerald,
      labelStyle: TextStyle(color: darkSecondaryText, fontSize: 13),
      secondaryLabelStyle: TextStyle(color: darkMainText, fontSize: 13, fontWeight: FontWeight.w600),
      side: BorderSide(color: darkBorder),
    ),
    snackBarTheme: const SnackBarThemeData(
      backgroundColor: darkElevatedCard,
      contentTextStyle: TextStyle(color: darkMainText),
      behavior: SnackBarBehavior.floating,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: darkPrimaryEmerald,
      linearTrackColor: darkElevatedCard,
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: darkSecondaryMint,
      textColor: darkMainText,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: darkSecondaryBackground,
      labelStyle: const TextStyle(color: darkMutedText),
      hintStyle: const TextStyle(color: darkDisabledText),
      prefixIconColor: darkSecondaryMint,
      suffixIconColor: darkMutedText,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkPrimaryEmerald, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkError),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: darkError, width: 2),
      ),
      errorStyle: const TextStyle(color: darkError),
    ),
  );
}
