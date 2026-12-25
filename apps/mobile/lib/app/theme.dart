import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// PrismGo design tokens. Same names and values as the web app
/// (apps/web/src/index.css); the guide is docs/design-system.md.
///
/// Colour has jobs: [action] is the one next thing to do, [route] is where you are
/// and how far along, [wait] means someone else has to act, [bad] is declined or
/// destructive, [sign] is the road-sign surface behind the app bar.
class Tokens extends ThemeExtension<Tokens> {
  const Tokens({
    required this.canvas,
    required this.surface,
    required this.sunken,
    required this.line,
    required this.lineStrong,
    required this.fg,
    required this.fg2,
    required this.fg3,
    required this.actionSoft,
    required this.actionInk,
    required this.route,
    required this.onRoute,
    required this.routeSoft,
    required this.wait,
    required this.waitSoft,
    required this.bad,
    required this.badSoft,
    required this.sign,
  });

  final Color canvas, surface, sunken, line, lineStrong;
  final Color fg, fg2, fg3;
  final Color actionSoft, actionInk;
  final Color route, onRoute, routeSoft;
  final Color wait, waitSoft, bad, badSoft;
  final Color sign;

  // The same in light and dark.
  static const action = Color(0xFFFC6B3F);
  static const onAction = Color(0xFF1F130E);
  static const mint = Color(0xFF84F2D6);
  static const onSign = Color(0xFFFFF6DA);
  static const onSign2 = Color(0xFFB9D9CF);
  static const ink = Color(0xFF1D2623);

  /// Map lines sit on street tiles, so they don't follow the theme.
  static const mapRoute = Color(0xFF0B5F4B);
  static const mapPlanned = Color(0xFF5D6B65);
  static const mapStale = Color(0xFFA7B3AE);

  static const light = Tokens(
    canvas: Color(0xFFEEF2F0),
    surface: Color(0xFFFFFFFF),
    sunken: Color(0xFFE3E9E6),
    line: Color(0xFFD2DBD7),
    lineStrong: Color(0xFF7D8C86),
    fg: ink,
    fg2: Color(0xFF47554F),
    fg3: Color(0xFF5D6B65),
    actionSoft: Color(0xFFFFE7DD),
    actionInk: Color(0xFFAB2A03),
    route: Color(0xFF0B5F4B),
    onRoute: Color(0xFFFFFFFF),
    routeSoft: Color(0xFFD5F3E9),
    wait: Color(0xFF7D4A00),
    waitSoft: Color(0xFFFFEECB),
    bad: Color(0xFFAD231B),
    badSoft: Color(0xFFFDE5E2),
    sign: Color(0xFF0C4A3B),
  );

  static const dark = Tokens(
    canvas: Color(0xFF121917),
    surface: Color(0xFF1B2421),
    sunken: Color(0xFF0D1311),
    line: Color(0xFF2E3A36),
    lineStrong: Color(0xFF72827C),
    fg: Color(0xFFE8EFEC),
    fg2: Color(0xFFB6C3BE),
    fg3: Color(0xFF94A39D),
    actionSoft: Color(0xFF44251A),
    actionInk: Color(0xFFFF9C7C),
    route: Color(0xFF84F2D6),
    onRoute: Color(0xFF0D1311),
    routeSoft: Color(0xFF17392F),
    wait: Color(0xFFFFC968),
    waitSoft: Color(0xFF3B2D12),
    bad: Color(0xFFFF9F96),
    badSoft: Color(0xFF45201C),
    sign: Color(0xFF0D2E26),
  );

  @override
  Tokens copyWith() => this;

  @override
  Tokens lerp(Tokens? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return Tokens(
      canvas: mix(canvas, other.canvas),
      surface: mix(surface, other.surface),
      sunken: mix(sunken, other.sunken),
      line: mix(line, other.line),
      lineStrong: mix(lineStrong, other.lineStrong),
      fg: mix(fg, other.fg),
      fg2: mix(fg2, other.fg2),
      fg3: mix(fg3, other.fg3),
      actionSoft: mix(actionSoft, other.actionSoft),
      actionInk: mix(actionInk, other.actionInk),
      route: mix(route, other.route),
      onRoute: mix(onRoute, other.onRoute),
      routeSoft: mix(routeSoft, other.routeSoft),
      wait: mix(wait, other.wait),
      waitSoft: mix(waitSoft, other.waitSoft),
      bad: mix(bad, other.bad),
      badSoft: mix(badSoft, other.badSoft),
      sign: mix(sign, other.sign),
    );
  }
}

extension TokensContext on BuildContext {
  Tokens get tokens => Theme.of(this).extension<Tokens>()!;
  TextTheme get text => Theme.of(this).textTheme;
}

/// Controls are tight like a sign plate; panels a little softer.
const radiusControl = BorderRadius.all(Radius.circular(6));
const radiusPanel = BorderRadius.all(Radius.circular(10));

ThemeData _theme(Tokens t, Brightness brightness) {
  final scheme = ColorScheme(
    brightness: brightness,
    primary: t.route,
    onPrimary: t.onRoute,
    primaryContainer: t.routeSoft,
    onPrimaryContainer: t.route,
    secondary: t.route,
    onSecondary: t.onRoute,
    secondaryContainer: t.routeSoft,
    onSecondaryContainer: t.route,
    tertiary: Tokens.action,
    onTertiary: Tokens.onAction,
    // The time picker's am/pm switch uses these; coral is for actions only.
    tertiaryContainer: t.routeSoft,
    onTertiaryContainer: t.route,
    error: t.bad,
    onError: brightness == Brightness.light ? Colors.white : t.sunken,
    errorContainer: t.badSoft,
    onErrorContainer: t.bad,
    surface: t.surface,
    onSurface: t.fg,
    onSurfaceVariant: t.fg2,
    surfaceContainerLowest: t.surface,
    surfaceContainerLow: t.surface,
    surfaceContainer: t.surface,
    surfaceContainerHigh: t.surface,
    surfaceContainerHighest: t.sunken,
    outline: t.lineStrong,
    outlineVariant: t.line,
    inverseSurface: t.sign,
    onInverseSurface: Tokens.onSign,
    inversePrimary: Tokens.mint,
  );
  TextStyle s(double size, FontWeight w, [double height = 1.4, Color? c]) =>
      TextStyle(
        fontFamily: 'Overpass',
        fontSize: size,
        fontWeight: w,
        height: height,
        // Material adds its own spacing, which breaks words in tight places.
        letterSpacing: 0,
        color: c ?? t.fg,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
  const bold = FontWeight.w700;
  const semi = FontWeight.w600;
  const regular = FontWeight.w400;
  final text = TextTheme(
    displaySmall: s(36, FontWeight.w800, 1.08),
    headlineMedium: s(28, FontWeight.w800, 1.15),
    headlineSmall: s(24, bold, 1.2),
    titleLarge: s(20, bold, 1.3),
    titleMedium: s(17, bold, 1.35),
    titleSmall: s(15, semi),
    bodyLarge: s(17, regular),
    bodyMedium: s(15, regular),
    bodySmall: s(13, regular, 1.4, t.fg3),
    labelLarge: s(16, semi, 1.2),
    labelMedium: s(13, semi, 1.2),
    labelSmall: s(12, semi, 1.2),
  );
  const buttonShape = RoundedRectangleBorder(borderRadius: radiusControl);
  const buttonSize = Size(64, 48);
  // Overpass sits high in its line box; a little more room above centres it.
  const buttonPadding = EdgeInsets.fromLTRB(18, 13, 18, 10);
  OutlineInputBorder field(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: radiusControl,
    borderSide: BorderSide(color: c, width: w),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'Overpass',
    colorScheme: scheme,
    textTheme: text,
    scaffoldBackgroundColor: t.canvas,
    extensions: [t],
    dividerTheme: DividerThemeData(color: t.line, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: t.sign,
      foregroundColor: Tokens.onSign,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: s(20, bold, 1.2, Tokens.onSign),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: Tokens.onSign,
      unselectedLabelColor: Tokens.onSign2,
      indicatorColor: Tokens.mint,
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      labelStyle: s(15, bold),
      unselectedLabelStyle: s(15, regular),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.routeSoft,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? t.route : t.fg2,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? s(13, bold, 1.2, t.route)
            : s(13, regular, 1.2, t.fg2),
      ),
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: Tokens.action,
      textColor: Tokens.onAction,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Tokens.action,
        foregroundColor: Tokens.onAction,
        disabledBackgroundColor: t.sunken,
        disabledForegroundColor: t.fg3,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: t.fg,
        backgroundColor: t.surface,
        side: BorderSide(color: t.lineStrong),
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: t.route,
        minimumSize: buttonSize,
        padding: buttonPadding,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.surface,
      contentPadding: const EdgeInsets.fromLTRB(14, 16, 14, 13),
      hintStyle: s(15, regular, 1.4, t.fg3),
      labelStyle: s(15, regular, 1.4, t.fg2),
      floatingLabelStyle: s(15, semi, 1.4, t.route),
      helperStyle: s(13, regular, 1.4, t.fg3),
      errorStyle: s(13, regular, 1.4, t.bad),
      border: field(t.lineStrong),
      enabledBorder: field(t.lineStrong),
      focusedBorder: field(t.route, 2),
      errorBorder: field(t.bad),
      focusedErrorBorder: field(t.bad, 2),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.surface,
      selectedColor: t.routeSoft,
      side: WidgetStateBorderSide.resolveWith(
        (states) => BorderSide(
          color: states.contains(WidgetState.selected) ? t.route : t.line,
        ),
      ),
      shape: buttonShape,
      showCheckmark: false,
      labelStyle: s(15, regular, 1.2),
      secondaryLabelStyle: s(15, semi, 1.2, t.route),
      labelPadding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
      padding: const EdgeInsets.all(8),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.surface,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: brightness == Brightness.light
          ? t.sign
          : Tokens.light.sign,
      contentTextStyle: s(15, semi, 1.3, Tokens.onSign),
      actionTextColor: Tokens.mint,
      shape: buttonShape,
    ),
  );
}

final appTheme = _theme(Tokens.light, Brightness.light);
final appDarkTheme = _theme(Tokens.dark, Brightness.dark);
