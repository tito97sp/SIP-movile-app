import 'dart:ui' show ImageFilter;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

/// SIP Riego design system: a calm, flat, "grouped list" look (soft grey background, white
/// cards without borders, pill controls, iOS-style switches, Manrope type) rather than stock
/// Material. Used on Android and iPhone alike.

const sipFont = 'Manrope';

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
    required this.green,
    required this.greenSoft,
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
  final Color green;
  final Color greenSoft;
  final Color watering;
  final Color onWatering;
  final Color waiting;
  final Color onWaiting;
  final Color danger;
  final Color dangerSoft;
  final Color shadow;

  static const light = SipColors(
    background: Color(0xFFF2F4F1),
    card: Color(0xFFFFFFFF),
    cardAlt: Color(0xFFEDF0EC),
    ink: Color(0xFF111814),
    ink2: Color(0xFF6B746E),
    line: Color(0xFFE6EAE5),
    green: Color(0xFF1E9E55),
    greenSoft: Color(0xFFDDF3E4),
    watering: Color(0xFFDCEBFF),
    onWatering: Color(0xFF1668D9),
    waiting: Color(0xFFFFF0D1),
    onWaiting: Color(0xFFA06300),
    danger: Color(0xFFE5484D),
    dangerSoft: Color(0xFFFDE7E7),
    shadow: Color(0x140F2A18),
  );

  static const dark = SipColors(
    background: Color(0xFF0B0F0C),
    card: Color(0xFF161B17),
    cardAlt: Color(0xFF1F2620),
    ink: Color(0xFFF1F5F2),
    ink2: Color(0xFF9AA59D),
    line: Color(0xFF252D27),
    green: Color(0xFF34C26F),
    greenSoft: Color(0xFF173522),
    watering: Color(0xFF14304F),
    onWatering: Color(0xFF8CC0FF),
    waiting: Color(0xFF3B2C0E),
    onWaiting: Color(0xFFFFC966),
    danger: Color(0xFFFF6369),
    dangerSoft: Color(0xFF3A1A1B),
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
  final onGreenSoft = dark ? const Color(0xFFB7F0CB) : const Color(0xFF0E5A2E);

  final scheme = ColorScheme.fromSeed(seedColor: p.green, brightness: brightness).copyWith(
    primary: p.green,
    onPrimary: Colors.white,
    primaryContainer: p.greenSoft,
    onPrimaryContainer: onGreenSoft,
    secondaryContainer: p.greenSoft,
    onSecondaryContainer: onGreenSoft,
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
        return s.contains(WidgetState.selected) ? p.green : (dark ? const Color(0xFF39413B) : const Color(0xFFDDE2DC));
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
        foregroundColor: WidgetStatePropertyAll(p.green),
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
      selectedColor: p.green.withValues(alpha: dark ? .45 : .30),
      checkmarkColor: p.green,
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
        (s) => s.contains(WidgetState.selected) ? p.green : Colors.transparent,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.card,
      floatingLabelStyle: f(14, FontWeight.w700, p.green),
      labelStyle: f(15, FontWeight.w500, p.ink2),
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: p.green, width: 2),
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
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.green),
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
