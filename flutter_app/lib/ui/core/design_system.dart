import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../view_models/bridge_view_model.dart';
import 'motion.dart';

/// The 2026-12 look, after two real apps (a day planner's timeline and an events app's
/// lists): a grey ground, white sheets, near-black text and one purple from the team logo.
/// The colour names are the notebook look's, kept so the rest of the app reads the same:
/// "moss" is the action colour, "brick" the link colour.
abstract final class Palette {
  static const paper = Color(0xFFF2F1F5),
      grid =
          Color(0xFFF2F1F5), // a flat ground, no grid
      header = Color(0xFFF2F1F5),
      nav = Color(0xFFFFFFFF),
      high =
          Color(0xFFFFFFFF), // sheets
      soft = Color(0x00FFFFFF),
      chip =
          Color(0xFFF2F1F5), // pills, fields
      readCard = Color(0xFFFFFFFF),
      oat =
          Color(0xFFEBEBEF), // hairlines
      edge =
          Color(0xFFEBEBEF), // dividers
      ink = Color(0xFF111114),
      inkSoft =
          Color(0xFF3F3F46), // excerpts
      readInk = Color(0xFF6B6B73),
      // At least 4.5:1 (WCAG AA) on the ground, sheets and pills.
      muted = Color(
        0xFF65656D,
      ),
      control =
          Color(0xFF8E8E96), // borders of things you tap or type in
      moss = Color(0xFF8E3DF2),
      mossDeep = Color(0xFF6F24CF),
      paleMoss = Color(0xFFF1E8FE),
      brick = Color(0xFF7A2FDB),
      brickDeep =
          Color(0xFF6F24CF), // links
      ochre =
          Color(0xFFFFF1CC), // stuck, needs review
      ochreInk = Color(0xFF6B4E00),
      bubble = Color(0xFFF2F1F5),
      danger = Color(0xFFB42318),
      onMoss = Color(0xFFFFFFFF),
      done = Color(0xFF3F8F2B); // a finished step or procedure

  /// The timeline's colours: one per row, in turn.
  static const tints = [
    Color(0xFF8E3DF2),
    Color(0xFF4B7799),
    Color(0xFF1F4E79),
    Color(0xFF41832C),
    Color(0xFF9A3F63),
    Color(0xFFBF4F3B),
  ];
  static Color tint(int i) => tints[i % tints.length];
}

/// The bundled font. Every style that replaces the theme's text (button text, chip
/// labels) names it again, or that text falls back to Roboto, which has no Chinese.
const appFont = 'NotoSansTC';

/// Corner radii: soft, so cards and posts don't feel sharp.
abstract final class Radii {
  static const card = 16.0, control = 12.0, pill = 999.0;

  /// A card's corners.
  static const arch = BorderRadius.all(Radius.circular(card));

  /// A white sheet holding a list.
  static const sheet = BorderRadius.all(Radius.circular(24));
}

class BridgeScope extends InheritedNotifier<BridgeViewModel> {
  const BridgeScope({
    super.key,
    required BridgeViewModel viewModel,
    required super.child,
  }) : super(notifier: viewModel);
  static BridgeViewModel of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<BridgeScope>()!.notifier!;
}

/// A 2px ring while a control has keyboard focus: Material's grey focus wash hardly
/// shows on the paper. Buttons take it through copyWith: styleFrom(side:) would freeze it
/// into a plain 1px black border.
WidgetStateProperty<BorderSide?> _focusRing(
  BorderSide? rest, {
  Color ring = Palette.moss,
}) => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused)
      ? BorderSide(color: ring, width: 2)
      : rest,
);

OutlineInputBorder _field([BorderSide side = BorderSide.none]) =>
    OutlineInputBorder(
      borderRadius: BorderRadius.circular(Radii.control),
      borderSide: side,
    );

/// Forum layout in the notebook look: paper, cream cards, Noto Sans TC, moss and brick.
ThemeData bridgeTheme() => ThemeData(
  useMaterial3: true,
  // Bundled (pubspec), so Latin and Chinese text never waits on a font download.
  fontFamily: appFont,
  // No Android ripple: pressed things shrink a little instead (PressScale in FocusInk).
  splashFactory: NoSplash.splashFactory,
  scaffoldBackgroundColor: Palette.paper,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.moss,
    surface: Palette.high,
    onSurface: Palette.ink,
    primary: Palette.moss,
    onPrimary: Palette.onMoss,
    error: Palette.danger,
  ),
  textTheme: const TextTheme(
    bodyLarge: TextStyle(fontSize: 16, height: 1.6, color: Palette.ink),
    bodyMedium: TextStyle(fontSize: 15, height: 1.6, color: Palette.ink),
    bodySmall: TextStyle(fontSize: 13, height: 1.5, color: Palette.muted),
  ),
  dividerTheme: const DividerThemeData(color: Palette.edge, space: 1),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      backgroundColor: Palette.moss,
      foregroundColor: Palette.onMoss,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      disabledBackgroundColor: Palette.oat,
      disabledForegroundColor: Palette.muted,
      shape: const StadiumBorder(),
    ).copyWith(side: _focusRing(null, ring: Palette.ink)),
  ),
  // Icon buttons (back, bookmark, report) are 40px by default; 44 is the floor.
  iconButtonTheme: IconButtonThemeData(
    style: IconButton.styleFrom(minimumSize: const Size(44, 44))
        .copyWith(side: _focusRing(null)),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      minimumSize: const Size(44, 44),
      foregroundColor: Palette.brickDeep,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(Radii.control)),
      ),
    ).copyWith(side: _focusRing(null)),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(48, 48),
      foregroundColor: Palette.ink,
      backgroundColor: Palette.high,
      textStyle: const TextStyle(
        fontFamily: appFont,
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
      shape: const StadiumBorder(),
    ).copyWith(side: _focusRing(const BorderSide(color: Palette.control))),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: Palette.high,
    selectedColor: Palette.moss,
    // A theme labelStyle replaces Material's default instead of merging with it, so the
    // font, size and line height are restated here (as labelLarge).
    labelStyle: TextStyle(
      fontFamily: appFont,
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w500,
      letterSpacing: .1,
      color: WidgetStateColor.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Palette.onMoss
            : Palette.ink,
      ),
    ),
    secondaryLabelStyle: const TextStyle(
      fontFamily: appFont,
      color: Palette.onMoss,
    ),
    checkmarkColor: Palette.onMoss,
    side: WidgetStateBorderSide.resolveWith(
      (states) => states.contains(WidgetState.focused)
          ? const BorderSide(color: Palette.moss, width: 2)
          : const BorderSide(color: Palette.control),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    shape: const StadiumBorder(),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Palette.chip,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    border: _field(const BorderSide(color: Palette.control)),
    enabledBorder: _field(const BorderSide(color: Palette.control)),
    focusedBorder: _field(const BorderSide(color: Palette.moss, width: 1.5)),
    errorBorder: _field(const BorderSide(color: Palette.danger, width: 1.5)),
    focusedErrorBorder: _field(
      const BorderSide(color: Palette.danger, width: 1.5),
    ),
    hintStyle: const TextStyle(color: Palette.muted),
  ),
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: Palette.ink,
    contentTextStyle: TextStyle(color: Palette.onMoss, fontSize: 14),
    behavior: SnackBarBehavior.floating,
  ),
  dialogTheme: DialogThemeData(
    backgroundColor: Palette.high,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
  ),
);

/// The soft purple shadow under the round write button.
class RaisedEdge extends StatelessWidget {
  const RaisedEdge({
    super.key,
    required this.raised,
    this.radius = const BorderRadius.all(Radius.circular(Radii.pill)),
    this.child,
  });
  final bool raised;
  final BorderRadius radius;
  final Widget? child;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: radius,
      boxShadow: [
        if (raised)
          const BoxShadow(
            color: Color(0x478E3DF2),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
      ],
    ),
    child: child,
  );
}

/// Headings (brand, page and card titles): bold sans.
TextStyle displayStyle(double size, {Color color = Palette.ink}) => TextStyle(
  fontSize: size,
  fontWeight: FontWeight.w800,
  height: 1.3,
  letterSpacing: -.2,
  color: color,
);

/// Small section labels.
const labelStyle = TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  letterSpacing: .2,
  color: Palette.muted,
);

const mutedStyle = TextStyle(fontSize: 13, color: Palette.muted, height: 1.5);

// ---------- icons (line drawings from the trial, 24×24) ----------

const _iconPaths = {
  'home': '<path d="M3.6 11.3 12 4.5l8.4 6.8"/><path d="M5.7 10.1v8.6c0 .5.4.9.9.9h10.8c.5 0 .9-.4.9-.9v-8.6"/><path d="M9.8 19.6v-4.3c0-.5.4-.9.9-.9h2.6c.5 0 .9.4.9.9v4.3"/>',
  'explore': '<path d="M12 3.8a8.2 8.2 0 1 0 .1 0z"/><path d="M15.6 8.3 10.9 10.8 8.4 15.6 13.1 13.2z"/>',
  'share': '<path d="M19.2 4.7C12.9 4.4 6.3 9.6 6 17.7c7-.2 13.5-4.5 13.2-13z"/><path d="M6 18c1.2-3 3.3-5.4 6.3-6.9"/><path d="M5 19.3 8 16.3"/>',
  'me': '<circle cx="12" cy="8.5" r="3.7"/><path d="M5.4 19.6c0-4.2 3-6.5 6.6-6.5s6.6 2.3 6.6 6.5"/>',
  'bookmark': '<path d="M6.5 3.8h11v16.4l-5.5-3.9-5.5 3.9z"/>',
  'chat': '<path d="M4.5 6.8c0-1.3 1-2.3 2.3-2.3h10.4c1.3 0 2.3 1 2.3 2.3v7c0 1.3-1 2.3-2.3 2.3H11l-4.2 3.4v-3.4h0c-1.3 0-2.3-1-2.3-2.3z"/><path d="M8.6 10.3h.01M12 10.3h.01M15.4 10.3h.01" stroke-width="2.4"/>',
  'search': '<circle cx="11" cy="11" r="7"/><path d="M20 20l-4-4"/>',
  'close': '<path d="M6 6l12 12M18 6 6 18"/>',
  'back': '<path d="M15 5l-7 7 7 7"/>',
  'chevron': '<path d="M9 6l6 6-6 6"/>',
  'down': '<path d="M6 9l6 6 6-6"/>',
  'spark': '<path d="M12 3.5v4M12 15.5v4M4.5 12h4M15.5 12h4M6.6 6.6l2.6 2.6M14.8 14.8l2.6 2.6M17.4 6.6l-2.6 2.6M9.2 14.8l-2.6 2.6"/>',
  'settings': '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/>',
  'more': '<path d="M6 12h.01M12 12h.01M18 12h.01" stroke-width="2.6"/>',
  'up': '<path d="M12 5l7 8h-4v6H9v-6H5z"/>',
  'add': '<path d="M12 5v14M5 12h14"/>',
  'boards': '<rect x="4" y="4" width="7" height="7" rx="1.6"/><rect x="13" y="4" width="7" height="7" rx="1.6"/><rect x="4" y="13" width="7" height="7" rx="1.6"/><rect x="13" y="13" width="7" height="7" rx="1.6"/>',
  // boards
  'all': '<circle cx="12" cy="12" r="8"/><path d="M12 4c2.6 2.4 2.6 13.6 0 16M12 4c-2.6 2.4-2.6 13.6 0 16M4 12h16"/>',
  'life': '<path d="M4 11.5 12 5l8 6.5"/><path d="M6 10.5V19h12v-8.5"/><path d="M10 19v-5h4v5"/>',
  'food': '<path d="M4 11h16a8 8 0 0 1-16 0z"/><path d="M9 4.5c0 1.5 1.5 1.5 1.5 3M13.5 4.5c0 1.5 1.5 1.5 1.5 3"/>',
  'housing': '<path d="M3.5 18v-9M3.5 14.5h17V18M20.5 14.5v-2a3 3 0 0 0-3-3h-6v5"/><circle cx="7.5" cy="11.5" r="1.6"/>',
  'transit': '<rect x="5" y="4" width="14" height="13" rx="3"/><path d="M5 11h14M8 20l1-3M16 20l-1-3"/>',
  'study': '<path d="M12 7c-2-1.6-5-2-8-1.5v12c3-.5 6-.1 8 1.5 2-1.6 5-2 8-1.5v-12c-3-.5-6-.1-8 1.5z"/><path d="M12 7v12"/>',
  'culture': '<path d="M4 9.5 12 5l8 4.5M5 9.5h14M6.5 9.5V17M10 9.5V17M14 9.5V17M17.5 9.5V17M4.5 19.5h15M5.500 17h13"/>',
  'difference':
      '<circle cx="9" cy="12" r="5.5"/><circle cx="15" cy="12" r="5.5"/>',
  'send': '<path d="M5 12h14M13 6l6 6-6 6"/>',
  // procedures
  'card': '<rect x="3.5" y="5.5" width="17" height="13" rx="2.5"/><circle cx="8.6" cy="11" r="1.9"/><path d="M5.9 15.6c.5-1.3 1.5-1.9 2.7-1.9s2.2.6 2.7 1.9M14 10h4M14 13.5h4"/>',
  'heart': '<path d="M12 19.5c-4.6-3.3-7.5-6-7.5-9.3A3.9 3.9 0 0 1 8.4 6.300c1.500 0 2.800.800 3.600 2 .8-1.200 2.100-2 3.600-2a3.900 3.900 0 0 1 3.900 3.900c0 3.300-2.900 6-7.500 9.300z"/>',
  'bank': '<path d="M4 9.500 12 5l8 4.500M5 9.500h14M7 12v5M12 12v5M17 12v5M4.500 19.500h15"/>',
  'work': '<rect x="3.5" y="7.5" width="17" height="11.5" rx="2.3"/><path d="M9 7.500V6.300c0-.7.600-1.300 1.300-1.300h3.400c.7 0 1.300.6 1.300 1.300v1.200M3.500 12.500h17"/>',
  'check': '<path d="M5 12.500l4.500 4.500L19 7.500"/>',
  'phone': '<rect x="7" y="3.500" width="10" height="17" rx="2.300"/><path d="M10.500 17.500h3"/>',
  'guide': '<path d="M7 4.5h10.5c.6 0 1 .4 1 1v13c0 .6-.4 1-1 1H7c-.8 0-1.5-.7-1.5-1.5v-12c0-.8.7-1.5 1.5-1.5z"/><path d="M9 9.2l1.2 1.2 2.3-2.4M9 14.2l1.2 1.2 2.3-2.4M14.6 9.5h1.6M14.6 14.5h1.6"/>',
};

/// Line drawings for the icons that carry meaning (boards, tabs, procedures), on the same
/// 24×24 grid and drawn with the same stroke as the small controls. From Lucide (ISC, see
/// third_party/lucide-LICENSE).
const _linePaths = {
  'home': '<path d="M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8"/><path d="M3 10a2 2 0 0 1 .709-1.528l7-6a2 2 0 0 1 2.582 0l7 6A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/>',
  'boards': '<rect width="7" height="7" x="3" y="3" rx="1"/><rect width="7" height="7" x="14" y="3" rx="1"/><rect width="7" height="7" x="14" y="14" rx="1"/><rect width="7" height="7" x="3" y="14" rx="1"/>',
  'me': '<path d="M19 21v-2a4 4 0 0 0-4-4H9a4 4 0 0 0-4 4v2"/><circle cx="12" cy="7" r="4"/>',
  'add': '<path d="M5 12h14m-7-7v14"/>',
  'guide': '<rect width="8" height="4" x="8" y="2" rx="1" ry="1"/><path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2m4 7h4m-4 5h4m-8-5h.01M8 16h.01"/>',
  'all': '<rect width="18" height="18" x="3" y="3" rx="2"/><path d="M3 9h18M3 15h18M9 3v18m6-18v18"/>',
  'life': '<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M4.93 4.93l1.41 1.41m11.32 11.32l1.41 1.41M2 12h2m16 0h2M6.34 17.66l-1.41 1.41M19.07 4.93l-1.41 1.41"/>',
  'food': '<path d="M10 2v2m4-2v2m2 4a1 1 0 0 1 1 1v8a4 4 0 0 1-4 4H7a4 4 0 0 1-4-4V9a1 1 0 0 1 1-1h14a4 4 0 1 1 0 8h-1M6 2v2"/>',
  'housing': '<path d="M2 4v16M2 8h18a2 2 0 0 1 2 2v10M2 17h20M6 8v9"/>',
  'transit': '<path d="M8 6v6m7-6v6M2 12h19.6M18 18h3s.5-1.7.8-2.8c.1-.4.2-.8.2-1.2s-.1-.8-.2-1.2l-1.4-5C20.1 6.8 19.1 6 18 6H4a2 2 0 0 0-2 2v10h3"/><circle cx="7" cy="18" r="2"/><path d="M9 18h5"/><circle cx="16" cy="18" r="2"/>',
  'study': '<path d="M12 5v16m8.001-2A2 2 0 0 0 22 17V5a2 2 0 0 0-1.999-2L16 3.002A5 5 0 0 0 12 5a5 5 0 0 0-4-2H4a2 2 0 0 0-2 2v12a2 2 0 0 0 1.999 2H8a5 5 0 0 1 4 2a5 5 0 0 1 4-2z"/>',
  'culture': '<path d="M4 22V4a1 1 0 0 1 .4-.8A6 6 0 0 1 8 2c3 0 5 2 7.333 2q2 0 3.067-.8A1 1 0 0 1 20 4v10a1 1 0 0 1-.4.8A6 6 0 0 1 16 16c-3 0-5-2-8-2a6 6 0 0 0-4 1.528"/>',
  'difference': '<path d="M8 3L4 7l4 4M4 7h16m-4 14l4-4l-4-4m4 4H4"/>',
  'card': '<path d="M13 19a4 4 0 0 0-8 0m11-9h2m-2 4h2"/><circle cx="9" cy="12" r="3"/><rect width="20" height="14" x="2" y="5" rx="2"/>',
  'heart': '<path d="M2 9.5a5.5 5.5 0 0 1 9.591-3.676a.56.56 0 0 0 .818 0A5.49 5.49 0 0 1 22 9.5c0 2.29-1.5 4-3 5.5l-5.492 5.313a2 2 0 0 1-3 .019L5 15c-1.5-1.5-3-3.2-3-5.5"/>',
  'bank': '<rect width="20" height="12" x="2" y="6" rx="2"/><circle cx="12" cy="12" r="2"/><path d="M6 12h.01M18 12h.01"/>',
  'work': '<path d="M16 20V4a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v16"/><rect width="20" height="14" x="2" y="6" rx="2"/>',
  'phone': '<rect width="12" height="20" x="6" y="2" rx="2" ry="2"/><path d="M12 18h.01"/>',
  'chat': '<path d="M22 17a2 2 0 0 1-2 2H6.828a2 2 0 0 0-1.414.586l-2.202 2.202A.71.71 0 0 1 2 21.286V5a2 2 0 0 1 2-2h16a2 2 0 0 1 2 2z"/>',
};

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// A line icon; [filled] also fills the shape (the saved bookmark).
class AppIcon extends StatelessWidget {
  const AppIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color = Palette.ink,
    this.filled = false,
    this.strokeWidth = 1.7,
  });
  final String name;
  final double size;
  final Color color;
  final bool filled;
  final double strokeWidth;
  @override
  Widget build(BuildContext context) {
    final hex = _hex(color);
    final svg =
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="${filled ? hex : 'none'}" stroke="$hex" stroke-width="$strokeWidth" '
        'stroke-linecap="round" stroke-linejoin="round">'
        '${_linePaths[name] ?? _iconPaths[name] ?? ''}</svg>';
    return ExcludeSemantics(
      child: SvgPicture.string(svg, width: size, height: size),
    );
  }
}

/// The asset icons of the first design (still used by a few admin screens).
class InkIcon extends StatelessWidget {
  const InkIcon(
    this.name, {
    super.key,
    this.size = 24,
    this.color = Palette.ink,
  });
  final String name;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
    ),
  );
}

/// The official account's mark next to "Culture Bridge": a small moss square with the
/// bridge, no text and no check mark. Screen readers hear "official account".
class OfficialSeal extends StatelessWidget {
  const OfficialSeal({super.key, this.size = 16});
  final double size;
  static const _svg =
      '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
      '<rect x="1" y="1" width="22" height="22" rx="6" fill="#6A2BD9"/>'
      '<path d="M4.5 16.5h15M6 16.5c1.4-3.8 3.6-5.6 6-5.6s4.6 1.8 6 5.6M9 16.5v-2.6M12 16.5v-5.4M15 16.5v-2.6" '
      'fill="none" stroke="#FFFFFF" stroke-width="1.9" stroke-linecap="round" stroke-linejoin="round"/></svg>';
  @override
  Widget build(BuildContext context) => Semantics(
    label: BridgeScope.of(context).pair('官方帳號', 'Official account'),
    child: ExcludeSemantics(
      child: SvgPicture.string(_svg, width: size, height: size),
    ),
  );
}

/// A round avatar: the person's photo if they have one, else the author's initial,
/// or the team logo mark for Culture Bridge itself (no initial).
class Avatar extends StatelessWidget {
  const Avatar({super.key, this.initial, this.size = 32, this.imageUrl});
  final String? initial;
  final double size;

  /// A profile photo; the initial shows instead if it fails to load.
  final String? imageUrl;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // The purple logo reads best on white; people's initials sit on pale moss.
        color: initial == null && imageUrl == null
            ? Colors.white
            : Palette.paleMoss,
        shape: BoxShape.circle,
        border: initial == null && imageUrl == null
            ? Border.all(color: Palette.edge)
            : null,
      ),
      child: imageUrl == null
          ? _fallback()
          : Image.network(
              imageUrl!,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(),
            ),
    ),
  );

  Widget _fallback() => initial == null
      ? Image.asset(
          'assets/images/logo-mark.png',
          width: size * .72,
          height: size * .72,
          fit: BoxFit.contain,
        )
      : Text(
          initial!,
          style: TextStyle(
            fontSize: size * .4,
            fontWeight: FontWeight.w700,
            color: Palette.moss,
            height: 1,
          ),
        );
}

// ---------- paper ----------

/// One of the hand-drawn botanical stickers from the team's asset library; decoration only.
class Sticker extends StatelessWidget {
  const Sticker(this.index, {super.key, this.size = 120});
  final int index;
  final double size;
  static const count = 5;
  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: Image.asset(
        'assets/images/botanical-${index % count}.webp',
        width: size,
        fit: BoxFit.contain,
      ),
    ),
  );
}

class NotebookBackground extends StatelessWidget {
  const NotebookBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: const _GridPainter(), isComplex: true, child: child);
}

/// The flat page ground.
class _GridPainter extends CustomPainter {
  const _GridPainter();
  @override
  void paint(Canvas canvas, Size size) =>
      canvas.drawRect(Offset.zero & size, Paint()..color = Palette.paper);

  @override
  bool shouldRepaint(_GridPainter old) => false;
}

/// Cards sit flat on the ground: white on grey, no shadow.
const paperShadow = BoxDecoration(borderRadius: Radii.arch);

/// A cream card on the paper: rounded, a hairline and a soft shadow. [read] keeps it (titles
/// dim instead).
class NoteCard extends StatelessWidget {
  const NoteCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.read = false,
    this.color,
    this.borderColor,
    this.onTap,
    this.focusable = true,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool read;
  final Color? color;
  final Color? borderColor;

  /// Makes the whole card one tap target; buttons inside keep their own actions.
  final VoidCallback? onTap;

  /// False when a title inside is the button for the same tap, so keyboards and screen
  /// readers meet it once.
  final bool focusable;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: paperShadow,
    child: Material(
      color: color ?? (read ? Palette.readCard : Palette.high),
      shape: RoundedRectangleBorder(
        borderRadius: Radii.arch,
        side: borderColor == null
            ? BorderSide.none
            : BorderSide(color: borderColor!, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : FocusInk(
              onTap: onTap,
              focusable: focusable,
              child: Padding(padding: padding, child: child),
            ),
    ),
  );
}

/// An InkWell that draws a 2px moss ring while it has keyboard focus. [focusable] false
/// keeps the mouse tap but leaves keyboards and screen readers to a button inside.
class FocusInk extends StatefulWidget {
  const FocusInk({
    super.key,
    required this.child,
    required this.onTap,
    this.ringRadius = const BorderRadius.all(Radius.circular(Radii.card)),
    this.customBorder,
    this.focusable = true,
    this.inkColor,
  });
  final Widget child;
  final VoidCallback? onTap;

  /// The colour the row takes while pointed at or pressed; Material's grey if null.
  final Color? inkColor;
  final BorderRadius ringRadius;
  final ShapeBorder? customBorder;
  final bool focusable;
  @override
  State<FocusInk> createState() => _FocusInkState();
}

class _FocusInkState extends State<FocusInk> {
  var _focused = false;
  @override
  Widget build(BuildContext context) => PressScale(
    enabled: widget.onTap != null,
    child: InkWell(
      onTap: widget.onTap,
      customBorder: widget.customBorder,
      hoverColor: widget.inkColor?.withValues(alpha: 0.12),
      highlightColor: widget.inkColor?.withValues(alpha: 0.28),
      splashColor: widget.inkColor?.withValues(alpha: 0.28),
      canRequestFocus: widget.focusable,
      excludeFromSemantics: !widget.focusable,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: _focused
            ? BoxDecoration(
                border: Border.all(color: Palette.moss, width: 2),
                borderRadius: widget.ringRadius,
              )
            : const BoxDecoration(),
        child: widget.child,
      ),
    ),
  );
}

/// An on/off icon button (save, "me too"): one named switch to screen readers and one
/// tab stop, a 48px round target, the focus ring, and a tooltip for the mouse.
class ToggleIconButton extends StatelessWidget {
  const ToggleIconButton({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
    required this.icon,
    this.burst = false,
  });
  final String label;
  final bool on;
  final VoidCallback onPressed;
  final Widget icon;

  /// Lines spray out when it turns on (save); without it the icon only pops ("me too").
  final bool burst;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    toggled: on,
    label: label,
    child: Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: FocusInk(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        ringRadius: const BorderRadius.all(Radius.circular(24)),
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: ExcludeSemantics(
              child: PopOnToggle(
                on: on,
                burst: burst,
                burstColor: Palette.moss,
                child: icon,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Older screens' name for a card.
class PaperCard extends StatelessWidget {
  const PaperCard({
    super.key,
    required this.child,
    this.color = Palette.high,
    this.padding = const EdgeInsets.all(20),
  });
  final Widget child;
  final Color color;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: NoteCard(color: color, padding: padding, child: child),
  );
}

/// A typewriter section label with an optional muted note after it.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.title, {super.key, this.note});
  final String title;
  final String? note;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 2,
    crossAxisAlignment: WrapCrossAlignment.end,
    children: [
      Semantics(
        header: true,
        child: Text(title.toUpperCase(), style: labelStyle),
      ),
      if (note != null) Text(note!, style: mutedStyle),
    ],
  );
}

/// Older screens' section heading.
class PaperHeading extends StatelessWidget {
  const PaperHeading(this.title, {super.key, this.badge});
  final String title;
  final String? badge;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(title.toUpperCase(), style: labelStyle),
        if (badge != null) PaperTag(badge!),
      ],
    ),
  );
}

/// A small gray pill, e.g. a post's category.
class PaperTag extends StatelessWidget {
  const PaperTag(this.text, {super.key, this.color = Palette.chip});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(Radii.pill),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    child: Text(
      text,
      style: const TextStyle(fontSize: 12, height: 1.3, color: Palette.inkSoft),
    ),
  );
}

/// "#tag" in brick ink; tapping searches for it. The tap area stays 44px tall.
class TagLink extends StatelessWidget {
  const TagLink(this.tag, {super.key, this.onTap, this.large = false});
  final String tag;
  final VoidCallback? onTap;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return Semantics(
      button: onTap != null,
      label: onTap == null ? tag : vm.pair('搜尋 $tag', 'Search $tag'),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Radii.control),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: large ? 10 : 6),
            child: Center(
              widthFactor: 1,
              child: Text(
                tag,
                style: TextStyle(
                  fontSize: large ? 14 : 13,
                  color: Palette.brickDeep,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A choice pill: moss when chosen, cream with a clear edge when not.
class NoteChip extends StatelessWidget {
  const NoteChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.dense = false,
  });
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool dense;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    child: Material(
      color: selected ? Palette.moss : Palette.high,
      shape: StadiumBorder(
        side: BorderSide(color: selected ? Palette.moss : Palette.control),
      ),
      child: FocusInk(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        ringRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: dense ? 14 : 16),
            child: Center(
              widthFactor: 1,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: dense ? 13 : 14,
                  color: selected ? Palette.onMoss : Palette.ink,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The icon for a board; one without its own drawing gets the boards icon, never a blank.
String boardIcon(String key) => _iconPaths.containsKey(key) ? key : 'boards';

/// A board as a pill with its icon: dark when chosen.
class BoardTile extends StatelessWidget {
  const BoardTile({
    super.key,
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tint = Palette.moss,
  });
  final String icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// The board's colour: its icon while not chosen, the whole chip once chosen.
  final Color tint;
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: Material(
      color: selected ? tint : Palette.high,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: FocusInk(
        onTap: onTap,
        ringRadius: const BorderRadius.all(Radius.circular(Radii.pill)),
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AppIcon(
                    icon,
                    size: 19,
                    color: selected ? Palette.onMoss : tint,
                    strokeWidth: 2,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: selected ? Palette.onMoss : Palette.ink,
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

/// A round check: empty until [on], then filled. Used on steps and on procedures.
class CheckDot extends StatelessWidget {
  const CheckDot({super.key, required this.on, this.size = 26});
  final bool on;
  final double size;
  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? Palette.ink : Palette.high,
        border: Border.all(color: on ? Palette.ink : Palette.control, width: 2),
      ),
      child: on
          ? Center(
              child: AppIcon(
                'check',
                size: size * .62,
                color: Palette.onMoss,
                strokeWidth: 2.6,
              ),
            )
          : null,
    ),
  );
}

/// A white sheet on the grey ground: lists sit on it.
class Sheet extends StatelessWidget {
  const Sheet({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 6),
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) => Material(
    color: Palette.high,
    shape: const RoundedRectangleBorder(borderRadius: Radii.sheet),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// Long text cut to [maxLines] with 看更多 / 收起, so a page can be scanned first and
/// read in full only where the reader wants to.
class ExpandableText extends StatefulWidget {
  const ExpandableText(this.text, {super.key, this.maxLines = 3, this.style});
  final String text;
  final int maxLines;
  final TextStyle? style;
  @override
  State<ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<ExpandableText> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    final vm = BridgeScope.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          text: TextSpan(
            text: widget.text,
            style: DefaultTextStyle.of(context).style.merge(widget.style),
          ),
          maxLines: widget.maxLines,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: box.maxWidth);
        final long = painter.didExceedMaxLines;
        painter.dispose();
        final cut = long && !_open;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.text,
              style: widget.style,
              maxLines: cut ? widget.maxLines : null,
              overflow: cut ? TextOverflow.ellipsis : null,
            ),
            if (long)
              TextButton(
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => setState(() => _open = !_open),
                child: Text(
                  _open
                      ? vm.pair('收起', 'Show less')
                      : vm.pair('看更多', 'Show more'),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// The page's own heading: the h1 of a post or question.
class PageTitle extends StatelessWidget {
  const PageTitle(this.text, {super.key, this.size = 28});
  final String text;
  final double size;
  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    headingLevel: 1,
    child: Text(text, style: displayStyle(size)),
  );
}

/// A vertical list with even gaps, capped to a comfortable reading width.
class FlowBody extends StatelessWidget {
  const FlowBody({
    super.key,
    required this.children,
    this.maxWidth = 880,
    this.gap = 18,
  });
  final List<Widget> children;
  final double maxWidth;
  final double gap;
  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0) SizedBox(height: gap),
            children[i],
          ],
        ],
      ),
    ),
  );
}

/// A form field with its label above the line, so stacked fields never overlap.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    required this.label,
    required this.controller,
    this.minLines = 1,
    this.hint,
  });
  final String label;
  final TextEditingController controller;
  final int minLines;
  final String? hint;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: mutedStyle),
        TextField(
          controller: controller,
          minLines: minLines,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          decoration: InputDecoration(hintText: hint),
        ),
      ],
    ),
  );
}

/// How long ago, in the reader's language ("3 小時前" / "3 h ago").
String timeAgo(BridgeViewModel vm, DateTime when, {DateTime? now}) {
  final minutes = (now ?? DateTime.now()).difference(when).inMinutes;
  if (minutes < 1) return vm.pair('剛剛', 'just now');
  if (minutes < 60) return vm.pair('$minutes 分鐘前', '$minutes min ago');
  final hours = minutes ~/ 60;
  if (hours < 24) return vm.pair('$hours 小時前', '$hours h ago');
  final days = hours ~/ 24;
  if (days < 7) return vm.pair('$days 天前', '$days d ago');
  final weeks = days ~/ 7;
  if (weeks < 9) return vm.pair('$weeks 週前', '$weeks wk ago');
  return '${when.year}-${when.month.toString().padLeft(2, '0')}-'
      '${when.day.toString().padLeft(2, '0')}';
}
