import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// Brand seed: irrigation green.
const sipSeed = Color(0xFF2E7D32);

/// Colours with a fixed meaning across the app (station states), tuned per brightness.
@immutable
class SipColors extends ThemeExtension<SipColors> {
  const SipColors({required this.watering, required this.onWatering, required this.waiting, required this.onWaiting});

  final Color watering;
  final Color onWatering;
  final Color waiting;
  final Color onWaiting;

  static const light = SipColors(
    watering: Color(0xFFD6E8FF),
    onWatering: Color(0xFF0B57B5),
    waiting: Color(0xFFFFEBC2),
    onWaiting: Color(0xFF7A4E00),
  );
  static const dark = SipColors(
    watering: Color(0xFF16365C),
    onWatering: Color(0xFFA9CCFF),
    waiting: Color(0xFF4A3510),
    onWaiting: Color(0xFFFFD58A),
  );

  static SipColors of(BuildContext context) => Theme.of(context).extension<SipColors>() ?? light;

  @override
  SipColors copyWith({Color? watering, Color? onWatering, Color? waiting, Color? onWaiting}) => SipColors(
    watering: watering ?? this.watering,
    onWatering: onWatering ?? this.onWatering,
    waiting: waiting ?? this.waiting,
    onWaiting: onWaiting ?? this.onWaiting,
  );

  @override
  SipColors lerp(SipColors? other, double t) => other == null
      ? this
      : SipColors(
          watering: Color.lerp(watering, other.watering, t)!,
          onWatering: Color.lerp(onWatering, other.onWatering, t)!,
          waiting: Color.lerp(waiting, other.waiting, t)!,
          onWaiting: Color.lerp(onWaiting, other.onWaiting, t)!,
        );
}

/// Material 3 theme: flat tonal cards, pill buttons, filled inputs, floating snackbars.
ThemeData buildSipTheme(Brightness brightness) {
  final c = ColorScheme.fromSeed(seedColor: sipSeed, brightness: brightness);
  final base = ThemeData(colorScheme: c, useMaterial3: true, brightness: brightness);
  final t = base.textTheme;
  const radius = 20.0;

  return base.copyWith(
    scaffoldBackgroundColor: c.surface,
    extensions: [brightness == Brightness.dark ? SipColors.dark : SipColors.light],
    textTheme: t.copyWith(
      headlineSmall: t.headlineSmall?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -.2),
      titleLarge: t.titleLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -.2),
      titleMedium: t.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      labelLarge: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: c.surface,
      foregroundColor: c.onSurface,
      surfaceTintColor: c.surfaceTint,
      centerTitle: false,
      elevation: 0,
      scrolledUnderElevation: 3,
      titleTextStyle: t.titleLarge?.copyWith(fontWeight: FontWeight.w700, color: c.onSurface, fontSize: 22),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: c.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 10),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: c.outlineVariant.withValues(alpha: .5)),
      ),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      iconColor: c.onSurfaceVariant,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius)),
    ),
    dividerTheme: DividerThemeData(color: c.outlineVariant.withValues(alpha: .6), space: 1, thickness: 1),
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      elevation: 0,
      backgroundColor: c.surfaceContainer,
      indicatorColor: c.primaryContainer,
      indicatorShape: const StadiumBorder(),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => t.labelMedium?.copyWith(
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? c.onSurface : c.onSurfaceVariant,
        ),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 44),
        shape: const StadiumBorder(),
        textStyle: t.labelLarge?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(minimumSize: const Size(64, 44), shape: const StadiumBorder()),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(shape: const StadiumBorder())),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 2,
      highlightElevation: 4,
      backgroundColor: c.primary,
      foregroundColor: c.onPrimary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      extendedTextStyle: t.labelLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide(color: c.outlineVariant),
      labelStyle: t.labelLarge,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surfaceContainerHighest.withValues(alpha: .6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c.primary, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      showDragHandle: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
