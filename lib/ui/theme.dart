import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// SIP Riego design system: a calm, flat, "grouped list" look (soft grey background, white
/// cards without borders, pill controls, iOS-style switches, Manrope type) rather than stock
/// Material. Used on Android and iPhone alike.

const sipFont = 'Manrope';

/// Muted accent tones for icons and hero gradients (same in light and dark).
abstract final class SipTones {
  static const slate = Color(0xFF8A8F96);
  static const petrol = Color(0xFF4E7F8E);
  static const blue = Color(0xFF6B8FB3);
  static const sage = Color(0xFF7E9A88);
  static const plum = Color(0xFF8E7BA3);
  static const sand = Color(0xFFC29B62);
  static const clay = Color(0xFFC26F62);

  // Hero card gradients (top-left → bottom-right).
  static const heroIdle = [Color(0xFF6F8F96), Color(0xFF4A6A73)];
  static const heroWatering = [Color(0xFF6D93B8), Color(0xFF46698D)];
  static const heroRain = [Color(0xFF8A9099), Color(0xFF616872)];
  static const heroOff = [Color(0xFFC08378), Color(0xFF94584F)];
}

/// Palette and semantic colours, one set per brightness.
@immutable
class SipColors extends ThemeExtension<SipColors> {
  const SipColors({
    required this.background,
    required this.card,
    required this.cardAlt,
    required this.ink,
    required this.ink2,
    required this.line,
    required this.accent,
    required this.accentSoft,
    required this.watering,
    required this.onWatering,
    required this.waiting,
    required this.onWaiting,
    required this.danger,
    required this.dangerSoft,
    required this.shadow,
  });

  final Color background;
  final Color card;
  final Color cardAlt;
  final Color ink;
  final Color ink2;
  final Color line;
  final Color accent;
  final Color accentSoft;
  final Color watering;
  final Color onWatering;
  final Color waiting;
  final Color onWaiting;
  final Color danger;
  final Color dangerSoft;
  final Color shadow;

  // Calm, desaturated palette: warm paper background, petrol-blue accent, sand and clay tones.
  static const light = SipColors(
    background: Color(0xFFF5F3EF),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFEEEBE5),
    ink: Color(0xFF1E2226),
    ink2: Color(0xFF7B7F84),
    line: Color(0xFFE9E5DE),
    accent: Color(0xFF3F6E7D),
    accentSoft: Color(0xFFE2ECEE),
    watering: Color(0xFFE3ECF4),
    onWatering: Color(0xFF41698F),
    waiting: Color(0xFFF3EBDD),
    onWaiting: Color(0xFF94703F),
    danger: Color(0xFFB8574C),
    dangerSoft: Color(0xFFF5E5E1),
    shadow: Color(0x121E2226),
  );

  static const dark = SipColors(
    background: Color(0xFF121416),
    card: Color(0xFF1B1E21),
    cardAlt: Color(0xFF25292D),
    ink: Color(0xFFECEAE6),
    ink2: Color(0xFF9A9EA3),
    line: Color(0xFF2A2E32),
    accent: Color(0xFF7FAAB8),
    accentSoft: Color(0xFF1F3238),
    watering: Color(0xFF1E2D3B),
    onWatering: Color(0xFF9DBDDB),
    waiting: Color(0xFF332A1D),
    onWaiting: Color(0xFFD9B98A),
    danger: Color(0xFFD98378),
    dangerSoft: Color(0xFF3A2422),
    shadow: Color(0x00000000),
  );

  static SipColors of(BuildContext context) => Theme.of(context).extension<SipColors>() ?? light;

  /// Soft drop shadow for floating surfaces (tab bar, hero cards).
  List<BoxShadow> get softShadow => [BoxShadow(color: shadow, blurRadius: 28, offset: const Offset(0, 10))];

  @override
  SipColors copyWith() => this;

  @override
  SipColors lerp(SipColors? other, double t) => t < .5 || other == null ? this : other;
}

ThemeData buildSipTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final p = dark ? SipColors.dark : SipColors.light;
  final onAccentSoft = dark ? const Color(0xFFCFE3E8) : const Color(0xFF26505C);

  final scheme = ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness).copyWith(
    primary: p.accent,
    onPrimary: Colors.white,
    primaryContainer: p.accentSoft,
    onPrimaryContainer: onAccentSoft,
    secondaryContainer: p.accentSoft,
    onSecondaryContainer: onAccentSoft,
    error: p.danger,
    errorContainer: p.dangerSoft,
    surface: p.background,
    onSurface: p.ink,
    onSurfaceVariant: p.ink2,
    surfaceContainerLowest: p.card,
    surfaceContainerLow: p.card,
    surfaceContainer: p.card,
    surfaceContainerHigh: p.cardAlt,
    surfaceContainerHighest: p.cardAlt,
    outline: p.ink2,
    outlineVariant: p.line,
    surfaceTint: Colors.transparent,
  );

  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
    fontFamily: sipFont,
    splashFactory: NoSplash.splashFactory,
    highlightColor: p.ink.withValues(alpha: .04),
  );
  final t = base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink, fontFamily: sipFont);
  TextStyle? w(TextStyle? s, FontWeight weight, {double? ls}) => s?.copyWith(fontWeight: weight, letterSpacing: ls);
  const pill = WidgetStatePropertyAll<OutlinedBorder>(StadiumBorder());
  TextStyle f(double size, FontWeight weight, [Color? color]) =>
      TextStyle(fontFamily: sipFont, fontSize: size, fontWeight: weight, color: color);

  return base.copyWith(
    scaffoldBackgroundColor: p.background,
    canvasColor: p.background,
    dividerColor: p.line,
    extensions: [p],
    textTheme: t.copyWith(
      headlineLarge: w(t.headlineLarge, FontWeight.w800, ls: -1),
      headlineMedium: w(t.headlineMedium, FontWeight.w800, ls: -.8),
      headlineSmall: w(t.headlineSmall, FontWeight.w800, ls: -.5),
      titleLarge: w(t.titleLarge, FontWeight.w700, ls: -.3),
      titleMedium: w(t.titleMedium, FontWeight.w700, ls: -.1),
      titleSmall: w(t.titleSmall, FontWeight.w700),
      bodyLarge: w(t.bodyLarge, FontWeight.w500),
      bodyMedium: w(t.bodyMedium, FontWeight.w500),
      bodySmall: w(t.bodySmall, FontWeight.w500)?.copyWith(color: p.ink2),
      labelLarge: w(t.labelLarge, FontWeight.w700),
      labelMedium: w(t.labelMedium, FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      titleTextStyle: f(28, FontWeight.w800, p.ink).copyWith(letterSpacing: -.8),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: p.card,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
      iconColor: p.ink2,
      titleTextStyle: f(16, FontWeight.w600, p.ink),
      subtitleTextStyle: f(13, FontWeight.w500, p.ink2),
    ),
    dividerTheme: DividerThemeData(color: p.line, space: 1, thickness: 1),
    // iOS-like switch: white round thumb of constant size, no outline.
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      thumbIcon: const WidgetStatePropertyAll(Icon(Icons.circle, size: 0, color: Colors.transparent)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      trackColor: WidgetStateProperty.resolveWith((s) {
        if (s.contains(WidgetState.disabled)) return p.cardAlt;
        return s.contains(WidgetState.selected) ? p.accent : (dark ? const Color(0xFF39413B) : const Color(0xFFDDE2DC));
      }),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        minimumSize: const WidgetStatePropertyAll(Size(64, 46)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 20)),
        elevation: const WidgetStatePropertyAll(0),
        textStyle: WidgetStatePropertyAll(f(15, FontWeight.w700)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        minimumSize: const WidgetStatePropertyAll(Size(64, 46)),
        side: WidgetStatePropertyAll(BorderSide(color: p.line, width: 1.5)),
        foregroundColor: WidgetStatePropertyAll(p.ink),
        textStyle: WidgetStatePropertyAll(f(15, FontWeight.w700)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: ButtonStyle(
        shape: pill,
        foregroundColor: WidgetStatePropertyAll(p.accent),
        textStyle: WidgetStatePropertyAll(f(15, FontWeight.w700)),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(p.ink))),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      elevation: 0,
      focusElevation: 0,
      hoverElevation: 0,
      highlightElevation: 0,
      backgroundColor: p.ink,
      foregroundColor: p.background,
      shape: const StadiumBorder(),
      extendedTextStyle: f(15, FontWeight.w700),
    ),
    chipTheme: ChipThemeData(
      shape: const StadiumBorder(),
      side: BorderSide.none,
      backgroundColor: p.cardAlt,
      selectedColor: p.accent.withValues(alpha: dark ? .45 : .30),
      checkmarkColor: p.accent,
      showCheckmark: false,
      labelStyle: f(14, FontWeight.w700, p.ink),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        side: const WidgetStatePropertyAll(BorderSide.none),
        backgroundColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.ink : p.card),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? p.background : p.ink,
        ),
        textStyle: WidgetStatePropertyAll(f(14, FontWeight.w700)),
        minimumSize: const WidgetStatePropertyAll(Size(0, 44)),
      ),
      selectedIcon: const SizedBox.shrink(),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: p.ink2, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? p.accent : Colors.transparent,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      floatingLabelStyle: f(14, FontWeight.w700, p.accent),
      labelStyle: f(15, FontWeight.w500, p.ink2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.accent, width: 2),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.ink,
      contentTextStyle: f(14, FontWeight.w600, p.background),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 0,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.background,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.line,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: p.card,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.accent),
    // iOS-style slide transitions everywhere (swipe back on iPhone).
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}

/// Section label above a group of cards ("ESTACIONES").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 22, 6, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text.toUpperCase(),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.1, color: p.ink2),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// White rounded card whose rows are separated by inset hairlines (iOS grouped list).
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children, this.indent = 18});
  final List<Widget> children;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(22)),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[if (i > 0) Divider(indent: indent, height: 1), children[i]],
          ],
        ),
      ),
    );
  }
}

/// Rounded square icon badge, tinted.
class IconBadge extends StatelessWidget {
  const IconBadge({super.key, required this.icon, required this.bg, required this.fg, this.size = 40});
  final IconData icon;
  final Color bg;
  final Color fg;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(size * .32)),
    child: Icon(icon, color: fg, size: size * .52),
  );
}

/// Floating tab bar: blurred translucent pill above the content, selected item in a dark pill.
class FloatingTabBar extends StatelessWidget {
  const FloatingTabBar({super.key, required this.index, required this.onSelected, required this.items});
  final int index;
  final ValueChanged<int> onSelected;
  final List<(IconData, IconData, String)> items; // (icon, selected icon, label)

  @override
  Widget build(BuildContext context) {
    final p = SipColors.of(context);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Container(
          height: 68,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(color: Colors.black.withValues(alpha: .10), blurRadius: 30, offset: const Offset(0, 10)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(34),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                padding: const EdgeInsets.all(6),
                color: p.card.withValues(alpha: .86),
                child: Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == index,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => onSelected(i),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              decoration: BoxDecoration(
                                color: i == index ? p.ink : Colors.transparent,
                                borderRadius: BorderRadius.circular(28),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    i == index ? items[i].$2 : items[i].$1,
                                    size: 22,
                                    color: i == index ? p.background : p.ink2,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    items[i].$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: i == index ? p.background : p.ink2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
