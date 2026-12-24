/// Mm Exam design system v2 (2026-12-24, Smith: reference other apps).
///
/// Borrowed patterns (principles only, own palette/copy):
/// - Duolingo: gamified HUD (streak flame / XP), chunky 3D buttons and
///   circular lesson-path nodes with a darker bottom ledge, thick pill
///   progress bars, rounded-everything, blue-tinted dark canvas.
/// - Khan Academy: mastery progress always visible next to content,
///   consistent card/button/progress shapes, white panels on neutral bg.
/// - Brilliant: clear current position on a path, milestone chapters.
/// - Quizlet: clean subject tiles, one accent per set, generous spacing.
library;

import 'package:flutter/material.dart';

// ---------------------------------------------------------------------------
// Tokens: 8pt spacing, radius scale, brand palette
// ---------------------------------------------------------------------------

abstract final class Space {
  static const xs = 4.0, sm = 8.0, md = 16.0, lg = 24.0, xl = 32.0;

  /// Vertical gap between stacked cards (Smith 2026-12-24: cards touching).
  static const listGap = 14.0;
}

abstract final class Radii {
  static const tile = 16.0, card = 20.0, hero = 28.0, pill = 999.0;
}

/// Brand: teal-green primary (icon), indigo secondary, amber XP, orange
/// streak. Semantic colors stay fixed in both modes (Duolingo rule:
/// color = mechanic), surfaces are designed per mode.
abstract final class Brand {
  static const primary = Color(0xFF0E9F6E); // learning green
  static const primaryDeep = Color(0xFF0B7A55); // 3D ledge
  static const indigo = Color(0xFF3D5AFE);
  static const indigoDeep = Color(0xFF2B3FBF);
  static const xp = Color(0xFFF5A623); // amber points
  static const streak = Color(0xFFFF7A1A); // flame orange
  static const danger = Color(0xFFE5484D);
  static const gold = Color(0xFFFFC53D);

  // Light surfaces (Khan: white panels on soft neutral)
  static const lightBg = Color(0xFFF4F7FA);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder = Color(0xFFDCE5EE);
  static const lightInk = Color(0xFF14213D);
  static const lightMuted = Color(0xFF5B6B82);

  // Dark surfaces (Duolingo: blue-tinted navy, never true black)
  static const darkBg = Color(0xFF0E1A2B);
  static const darkSurface = Color(0xFF16263C);
  static const darkBorder = Color(0xFF27405E);
  static const darkInk = Color(0xFFF2F6FC);
  static const darkMuted = Color(0xFF9DB2CC);
}

/// Per-subject palette: one harmonious family (same saturation/lightness
/// band), hue carries identity only. Deep variant = 3D ledge shade.
const subjectColors = <String, Color>{
  'ged-math': Color(0xFF2F6FED),
  'ged-rla': Color(0xFF7C4DFF),
  'ged-science': Color(0xFF0E9F8A),
  'ged-social': Color(0xFFF07D1A),
  'g12-myanmar': Color(0xFFE5487A),
  'g12-english': Color(0xFF3D5AFE),
  'g12-mathematics': Color(0xFF2F6FED),
  'g12-physics': Color(0xFF6C4CF1),
  'g12-chemistry': Color(0xFF0891B2),
  'g12-biology': Color(0xFF22A35C),
  'g12-economics': Color(0xFFF0A202),
  'g12-geography': Color(0xFF0E9488),
  'g12-history': Color(0xFFB0653A),
  'g12-optional-myanmar': Color(0xFFDB2777),
  'g12-social-science': Color(0xFFF07D1A),
};

Color subjectColor(String id) => subjectColors[id] ?? Brand.indigo;

/// Darker ledge shade for 3D buttons/nodes.
Color deepOf(Color c) => HSLColor.fromColor(c)
    .withLightness((HSLColor.fromColor(c).lightness - 0.14).clamp(0.0, 1.0))
    .toColor();

const subjectIcons = <String, IconData>{
  'ged-math': Icons.calculate_rounded,
  'ged-rla': Icons.menu_book_rounded,
  'ged-science': Icons.science_rounded,
  'ged-social': Icons.public_rounded,
  'g12-myanmar': Icons.translate_rounded,
  'g12-english': Icons.language_rounded,
  'g12-mathematics': Icons.functions_rounded,
  'g12-physics': Icons.rocket_launch_rounded,
  'g12-chemistry': Icons.biotech_rounded,
  'g12-biology': Icons.eco_rounded,
  'g12-economics': Icons.trending_up_rounded,
  'g12-geography': Icons.map_rounded,
  'g12-history': Icons.account_balance_rounded,
  'g12-optional-myanmar': Icons.translate_rounded,
  'g12-social-science': Icons.groups_rounded,
};

IconData subjectIcon(String id) => subjectIcons[id] ?? Icons.school_rounded;

const cardRadius = Radii.card;

// ---------------------------------------------------------------------------
// Theme
// ---------------------------------------------------------------------------

ThemeData mmTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: Brand.primary,
    onPrimary: Colors.white,
    primaryContainer: dark ? const Color(0xFF0B3D2C) : const Color(0xFFD9F5E8),
    onPrimaryContainer: dark
        ? const Color(0xFFB9F0D8)
        : const Color(0xFF06402C),
    secondary: Brand.indigo,
    onSecondary: Colors.white,
    secondaryContainer: dark
        ? const Color(0xFF1D2A6B)
        : const Color(0xFFDEE5FF),
    onSecondaryContainer: dark
        ? const Color(0xFFC9D4FF)
        : const Color(0xFF16236B),
    tertiary: Brand.xp,
    onTertiary: const Color(0xFF3A2400),
    tertiaryContainer: dark ? const Color(0xFF4A3205) : const Color(0xFFFFEBC2),
    onTertiaryContainer: dark
        ? const Color(0xFFFFD98A)
        : const Color(0xFF5C3D00),
    error: Brand.danger,
    onError: Colors.white,
    errorContainer: dark ? const Color(0xFF4A1719) : const Color(0xFFFFDEDF),
    onErrorContainer: dark ? const Color(0xFFFFC2C4) : const Color(0xFF6B1114),
    surface: dark ? Brand.darkSurface : Brand.lightSurface,
    onSurface: dark ? Brand.darkInk : Brand.lightInk,
    onSurfaceVariant: dark ? Brand.darkMuted : Brand.lightMuted,
    surfaceContainerLowest: dark ? Brand.darkBg : Brand.lightBg,
    surfaceContainerLow: dark
        ? const Color(0xFF122136)
        : const Color(0xFFEDF2F7),
    surfaceContainer: dark ? Brand.darkSurface : Brand.lightSurface,
    surfaceContainerHigh: dark
        ? const Color(0xFF1C3049)
        : const Color(0xFFE6EDF5),
    outline: dark ? Brand.darkBorder : Brand.lightBorder,
    outlineVariant: dark ? Brand.darkBorder : Brand.lightBorder,
  );
  final ink = scheme.onSurface;
  TextStyle t(double size, FontWeight w, {double h = 1.35}) =>
      TextStyle(fontSize: size, fontWeight: w, height: h, color: ink);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? Brand.darkBg : Brand.lightBg,
    fontFamily: 'NotoSansMyanmar',
    useMaterial3: true,
    textTheme: TextTheme(
      headlineMedium: t(28, FontWeight.w800, h: 1.25),
      headlineSmall: t(23, FontWeight.w800, h: 1.3),
      titleLarge: t(20, FontWeight.w800),
      titleMedium: t(16.5, FontWeight.w700),
      titleSmall: t(14.5, FontWeight.w700),
      bodyLarge: t(16, FontWeight.w500, h: 1.55),
      bodyMedium: t(14.5, FontWeight.w500, h: 1.5),
      bodySmall: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: t(15, FontWeight.w800),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? Brand.darkBg : Brand.lightBg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontFamily: 'NotoSansMyanmar',
        fontSize: 21,
        fontWeight: FontWeight.w800,
        color: ink,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: scheme.surface,
      margin: const EdgeInsets.only(bottom: Space.listGap),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.tile),
        ),
        textStyle: const TextStyle(
          fontFamily: 'NotoSansMyanmar',
          fontSize: 15.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        side: BorderSide(color: scheme.outline, width: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.tile),
        ),
        textStyle: const TextStyle(
          fontFamily: 'NotoSansMyanmar',
          fontSize: 15,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.pill),
        side: BorderSide(color: scheme.outline, width: 1.5),
      ),
      labelStyle: TextStyle(
        fontFamily: 'NotoSansMyanmar',
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: BorderSide(color: scheme.outline, width: 1.5),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: BorderSide(color: scheme.outline, width: 1.5),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(Radii.tile),
        borderSide: const BorderSide(color: Brand.primary, width: 2),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 76,
      elevation: 0,
      backgroundColor: scheme.surface,
      indicatorColor: scheme.primaryContainer,
      labelTextStyle: WidgetStatePropertyAll(
        TextStyle(
          fontFamily: 'NotoSansMyanmar',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: Brand.primary,
      linearTrackColor: scheme.surfaceContainerHigh,
      linearMinHeight: 12,
    ),
    dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1.5),
  );
}

// ---------------------------------------------------------------------------
// Components
// ---------------------------------------------------------------------------

/// Duolingo-style chunky button: colored face on a darker ledge that
/// compresses on press.
class ChunkyButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final String label;
  final IconData? icon;
  final Color color;
  final Color foreground;
  final bool expand;
  const ChunkyButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.color = Brand.primary,
    this.foreground = Colors.white,
    this.expand = false,
  });

  @override
  State<ChunkyButton> createState() => _ChunkyButtonState();
}

class _ChunkyButtonState extends State<ChunkyButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final face = enabled ? widget.color : Theme.of(context).colorScheme.outline;
    final ledge = enabled ? deepOf(widget.color) : face;
    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled
          ? (_) {
              setState(() => _down = false);
              widget.onPressed!();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        margin: EdgeInsets.only(top: _down ? 4 : 0),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
        width: widget.expand ? double.infinity : null,
        decoration: BoxDecoration(
          color: face,
          borderRadius: BorderRadius.circular(Radii.tile),
          boxShadow: [
            BoxShadow(color: ledge, offset: Offset(0, _down ? 0 : 4)),
          ],
        ),
        child: Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(widget.icon, color: widget.foreground, size: 21),
              const SizedBox(width: Space.sm),
            ],
            Flexible(
              child: Text(
                widget.label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'NotoSansMyanmar',
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: widget.foreground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thick pill progress bar (Duolingo) with optional gloss highlight.
class ThickBar extends StatelessWidget {
  final double value; // 0..1
  final Color color;
  final double height;
  const ThickBar({
    super.key,
    required this.value,
    this.color = Brand.primary,
    this.height = 12,
  });

  @override
  Widget build(BuildContext context) {
    final track = Theme.of(context).colorScheme.surfaceContainerHigh;
    return ClipRRect(
      borderRadius: BorderRadius.circular(Radii.pill),
      child: Stack(
        children: [
          Container(height: height, color: track),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(Radii.pill),
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  height: height * 0.38,
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(Radii.pill),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress ring with center label (Khan mastery / weekly goal).
class ProgressRing extends StatelessWidget {
  final double value;
  final double size;
  final Color color;
  final Color trackColor;
  final Widget child;
  const ProgressRing({
    super.key,
    required this.value,
    required this.child,
    this.size = 84,
    this.color = Brand.gold,
    this.trackColor = Colors.white24,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: value.clamp(0.0, 1.0),
              strokeWidth: size * 0.11,
              strokeCap: StrokeCap.round,
              color: color,
              backgroundColor: trackColor,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Illustration-like subject medallion: saturated disc, white icon,
/// soft inner highlight + ledge.
class Medallion extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const Medallion({
    super.key,
    required this.icon,
    required this.color,
    this.size = 56,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            HSLColor.fromColor(color)
                .withLightness(
                  (HSLColor.fromColor(color).lightness + 0.10).clamp(0, 1),
                )
                .toColor(),
            color,
          ],
        ),
        boxShadow: [
          BoxShadow(color: deepOf(color), offset: const Offset(0, 4)),
        ],
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.52),
    );
  }
}

/// HUD stat pill (streak / XP / gems) — always-visible gamified header.
class HudChip extends StatelessWidget {
  final IconData icon;
  final String value;
  final Color color;
  const HudChip({
    super.key,
    required this.icon,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(Radii.pill),
        border: Border.all(color: scheme.outline, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}

/// Section header with optional trailing action (Quizlet/Khan rhythm).
class SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  const SectionHeader({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleLarge),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(subtitle!, style: theme.textTheme.bodySmall),
        ],
      ],
    );
  }
}

/// Floating rounded pill bottom navigation (Smith 2026-12-24).
/// Selected item = filled pill (icon+label), unselected = icon+small
/// label, badge dot supported, safe-area aware, light/dark via scheme.
class FloatingNavItem {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final int badge;
  const FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    this.badge = 0,
  });
}

class FloatingNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<FloatingNavItem> items;
  const FloatingNav({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(color: scheme.outline, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.45 : 0.14),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(child: _item(context, i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(BuildContext context, int i) {
    final scheme = Theme.of(context).colorScheme;
    final item = items[i];
    final selected = i == selectedIndex;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? Brand.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(Radii.pill),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: Brand.primaryDeep,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Badge(
              isLabelVisible: item.badge > 0,
              label: Text('${item.badge}'),
              child: Icon(
                selected ? item.selectedIcon : item.icon,
                size: 24,
                color: selected ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'NotoSansMyanmar',
                fontSize: selected ? 12.5 : 11.5,
                fontWeight: FontWeight.w800,
                color: selected ? Colors.white : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Designed theme selector bottom sheet (Smith 2026-12-24): rounded card
/// options with icon medallions, mini preview swatches, filled selected
/// state + check. Values: system/light/dark.
Future<void> showThemeSheet(
  BuildContext context, {
  required String current,
  required String title,
  required String systemLabel,
  required String lightLabel,
  required String darkLabel,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      Widget option(
        String value,
        String label,
        IconData icon,
        Color color,
        Color bg,
        Color surface,
        Color ink,
      ) {
        final selected = value == current;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            onSelected(value);
            Navigator.pop(sheetContext);
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: Space.listGap),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: selected ? scheme.primaryContainer : scheme.surface,
              borderRadius: BorderRadius.circular(Radii.card),
              border: Border.all(
                color: selected ? Brand.primary : scheme.outline,
                width: selected ? 2.5 : 1.5,
              ),
            ),
            child: Row(
              children: [
                Medallion(icon: icon, color: color, size: 52),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: Theme.of(sheetContext).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 8),
                      // Mini preview swatch: bg + surface card + ink line.
                      Container(
                        height: 26,
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: scheme.outline),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            color: surface,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Container(
                            width: 44,
                            height: 6,
                            decoration: BoxDecoration(
                              color: ink,
                              borderRadius: BorderRadius.circular(99),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (selected)
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Brand.primary,
                    size: 30,
                  )
                else
                  Icon(
                    Icons.circle_outlined,
                    color: scheme.onSurfaceVariant,
                    size: 30,
                  ),
              ],
            ),
          ),
        );
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(Radii.hero),
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  option(
                    'system',
                    systemLabel,
                    Icons.brightness_auto_rounded,
                    Brand.indigo,
                    Brand.lightBg,
                    Brand.darkSurface,
                    Brand.gold,
                  ),
                  option(
                    'light',
                    lightLabel,
                    Icons.light_mode_rounded,
                    Brand.xp,
                    Brand.lightBg,
                    Brand.lightSurface,
                    Brand.lightInk,
                  ),
                  option(
                    'dark',
                    darkLabel,
                    Icons.dark_mode_rounded,
                    Brand.indigo,
                    Brand.darkBg,
                    Brand.darkSurface,
                    Brand.darkInk,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

/// One Grade 12 combination option for [showCombinationSheet].
class CombinationOption {
  final String value;
  final String subjectsLabel;
  final Color color;
  const CombinationOption(this.value, this.subjectsLabel, this.color);
}

/// Designed Grade 12 combination selector (Smith 2026-12-25): bottom
/// sheet with rounded cards, each showing its 6 subjects, filled
/// selected state + check. Replaces the plain dropdown menu.
Future<void> showCombinationSheet(
  BuildContext context, {
  required String current,
  required String title,
  required List<CombinationOption> options,
  required ValueChanged<String> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (sheetContext) {
      final scheme = Theme.of(sheetContext).colorScheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(Radii.hero),
              border: Border.all(color: scheme.outline, width: 1.5),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: Theme.of(sheetContext).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  for (final o in options)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        onSelected(o.value);
                        Navigator.pop(sheetContext);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(bottom: Space.listGap),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: o.value == current
                              ? scheme.primaryContainer
                              : scheme.surface,
                          borderRadius: BorderRadius.circular(Radii.card),
                          border: Border.all(
                            color: o.value == current
                                ? Brand.primary
                                : scheme.outline,
                            width: o.value == current ? 2.5 : 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Medallion(
                              icon: Icons.school_rounded,
                              color: o.color,
                              size: 52,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    o.value,
                                    style: Theme.of(
                                      sheetContext,
                                    ).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    o.subjectsLabel,
                                    style: Theme.of(sheetContext)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (o.value == current)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: Brand.primary,
                                size: 30,
                              )
                            else
                              Icon(
                                Icons.circle_outlined,
                                color: scheme.onSurfaceVariant,
                                size: 30,
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
