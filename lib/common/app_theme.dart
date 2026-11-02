import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show TargetPlatform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class AppFonts {
  static const String ui = 'Nunito';
  static const String serif = 'Literata';
  static const String reading = 'Literata';
  static const List<String> readerChoices = [
    'Literata',
    'Lora',
    'Merriweather',
    'Source Serif 4',
    'Atkinson Hyperlegible',
    'Lexend',
  ];

  static Future<void> preload() => GoogleFonts.pendingFonts([
    GoogleFonts.nunito(fontWeight: FontWeight.w400),
    GoogleFonts.nunito(fontWeight: FontWeight.w500),
    GoogleFonts.nunito(fontWeight: FontWeight.w600),
    GoogleFonts.nunito(fontWeight: FontWeight.w700),
    GoogleFonts.literata(fontWeight: FontWeight.w400),
    GoogleFonts.literata(fontWeight: FontWeight.w600),
  ]);
}

abstract final class AppFontSizes {
  static const double heroNumber = 46;
  static const double screenTitle = 28;
  static const double wordmark = 26;
  static const double sectionTitle = 18;
  static const double headline = 17;
  static const double body = 17;
  static const double subhead = 15;
  static const double footnote = 13;
  static const double caption = 12;

  static const double readingDefault = 18;
  static const double readingMin = 12;
  static const double readingMax = 36;
  static const double readingLineHeight = 1.55;
}

abstract final class AppType {
  static TextStyle _ui(
    double size,
    
    FontWeight weight,
    Color color, {
    double? height,
  }) => GoogleFonts.nunito(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );

  static TextStyle _serif(double size, FontWeight weight, Color color) =>
      GoogleFonts.literata(fontSize: size, fontWeight: weight, color: color);

  static TextStyle heroNumber(Color c) =>
      _ui(AppFontSizes.heroNumber, FontWeight.w700, c);
  static TextStyle screenTitle(Color c) =>
      _ui(AppFontSizes.screenTitle, FontWeight.w700, c);
  static TextStyle wordmark(Color c) =>
      _serif(AppFontSizes.wordmark, FontWeight.w600, c);
  static TextStyle sectionTitle(Color c) =>
      _ui(AppFontSizes.sectionTitle, FontWeight.w600, c);
  static TextStyle headline(Color c) =>
      _ui(AppFontSizes.headline, FontWeight.w600, c);
  static TextStyle body(Color c) => _ui(AppFontSizes.body, FontWeight.w400, c);
  static TextStyle subhead(Color c) =>
      _ui(AppFontSizes.subhead, FontWeight.w400, c);
  static TextStyle footnote(Color c) =>
      _ui(AppFontSizes.footnote, FontWeight.w400, c);
  static TextStyle caption(Color c) =>
      _ui(AppFontSizes.caption, FontWeight.w500, c);

  static TextStyle bookTitle(Color c) =>
      _serif(AppFontSizes.headline, FontWeight.w600, c);

  static TextStyle reading({
    required Color color,
    double size = AppFontSizes.readingDefault,
    double lineHeight = AppFontSizes.readingLineHeight,
    String? fontFamily,
  }) => GoogleFonts.getFont(
    fontFamily ?? AppFonts.reading,
    fontSize: size
        .clamp(AppFontSizes.readingMin, AppFontSizes.readingMax)
        .toDouble(),
    height: lineHeight,
    color: color,
  );

  static TextTheme textTheme(AppColors c) {
    final primary = c.textPrimary;
    return TextTheme(
      displayLarge: heroNumber(primary),
      displayMedium: screenTitle(primary),
      displaySmall: screenTitle(primary),
      headlineLarge: screenTitle(primary),
      headlineMedium: screenTitle(primary),
      headlineSmall: sectionTitle(primary),
      titleLarge: sectionTitle(primary),
      titleMedium: headline(primary),
      titleSmall: subhead(primary),
      bodyLarge: body(primary),
      bodyMedium: subhead(c.textSecondary),
      bodySmall: footnote(c.textSecondary),
      labelLarge: headline(primary),
      labelMedium: caption(primary),
      labelSmall: caption(c.textSecondary),
    );
  }
}

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.bg,
    required this.surface,
    required this.surfaceAlt,
    required this.separator,
    required this.lightCard,
    required this.lightCardText,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accent,
    required this.accentSoft,
    required this.ai,
    required this.aiSoft,
    required this.success,
    required this.premium,
    required this.danger,
    required this.heroStart,
    required this.heroEnd,
  });

  final Color bg;
  final Color surface;
  final Color surfaceAlt;
  final Color separator;
  final Color lightCard;
  final Color lightCardText;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accent;
  final Color accentSoft;
  final Color ai;
  final Color aiSoft;
  final Color success;
  final Color premium;
  final Color danger;
  final Color heroStart;
  final Color heroEnd;

  LinearGradient get heroGradient => LinearGradient(
    begin: const Alignment(-0.26, -0.97),
    end: const Alignment(0.26, 0.97),
    colors: [heroStart, heroEnd],
  );

  static const AppColors dark = AppColors(
    bg: Color(0xFF121212),
    surface: Color(0xFF1E1E1E),
    surfaceAlt: Color(0xFF2A2A2A),
    separator: Color(0xFF323232),
    lightCard: Color(0xFFF2F3F5),
    lightCardText: Color(0xFF16171A),
    textPrimary: Color(0xFFF4F2EE),
    textSecondary: Color(0xFFA8A5A0),
    textTertiary: Color(0xFF74716C),
    accent: Color(0xFFF0642A),
    accentSoft: Color(0xFF3A2218),
    ai: Color(0xFF8E8EF0),
    aiSoft: Color(0xFF25254A),
    success: Color(0xFF4CC38A),
    premium: Color(0xFFE6C25C),
    danger: Color(0xFFFF6B5E),
    heroStart: Color(0xFFF0642A),
    heroEnd: Color(0xFF8A2E12),
  );

  static const AppColors light = AppColors(
    bg: Color(0xFFF5F3EF),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFECE9E3),
    separator: Color(0xFFE2DED6),
    lightCard: Color(0xFFF2F3F5),
    lightCardText: Color(0xFF16171A),
    textPrimary: Color(0xFF16171A),
    textSecondary: Color(0xFF6A6762),
    textTertiary: Color(0xFF9A968F),
    accent: Color(0xFFD9531E),
    accentSoft: Color(0xFFFBE4D8),
    ai: Color(0xFF5B5BD6),
    aiSoft: Color(0xFFE9E9FB),
    success: Color(0xFF2E8B57),
    premium: Color(0xFFB8860B),
    danger: Color(0xFFC0392B),
    heroStart: Color(0xFFF0642A),
    heroEnd: Color(0xFF8A2E12),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? surface,
    Color? surfaceAlt,
    Color? separator,
    Color? lightCard,
    Color? lightCardText,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accent,
    Color? accentSoft,
    Color? ai,
    Color? aiSoft,
    Color? success,
    Color? premium,
    Color? danger,
    Color? heroStart,
    Color? heroEnd,
  }) => AppColors(
    bg: bg ?? this.bg,
    surface: surface ?? this.surface,
    surfaceAlt: surfaceAlt ?? this.surfaceAlt,
    separator: separator ?? this.separator,
    lightCard: lightCard ?? this.lightCard,
    lightCardText: lightCardText ?? this.lightCardText,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textTertiary: textTertiary ?? this.textTertiary,
    accent: accent ?? this.accent,
    accentSoft: accentSoft ?? this.accentSoft,
    ai: ai ?? this.ai,
    aiSoft: aiSoft ?? this.aiSoft,
    success: success ?? this.success,
    premium: premium ?? this.premium,
    danger: danger ?? this.danger,
    heroStart: heroStart ?? this.heroStart,
    heroEnd: heroEnd ?? this.heroEnd,
  );

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      separator: l(separator, other.separator),
      lightCard: l(lightCard, other.lightCard),
      lightCardText: l(lightCardText, other.lightCardText),
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textTertiary: l(textTertiary, other.textTertiary),
      accent: l(accent, other.accent),
      accentSoft: l(accentSoft, other.accentSoft),
      ai: l(ai, other.ai),
      aiSoft: l(aiSoft, other.aiSoft),
      success: l(success, other.success),
      premium: l(premium, other.premium),
      danger: l(danger, other.danger),
      heroStart: l(heroStart, other.heroStart),
      heroEnd: l(heroEnd, other.heroEnd),
    );
  }
}

@immutable
class ReaderTheme {
  const ReaderTheme({
    required this.id,
    required this.page,
    required this.text,
    required this.highlight,
  });

  final String id;
  final Color page;
  final Color text;
  final Color highlight;

  static const paper = ReaderTheme(
    id: 'paper',
    page: Color(0xFFFBF8F1),
    text: Color(0xFF1E1C18),
    highlight: Color(0xFFFFE58A),
  );
  static const sepia = ReaderTheme(
    id: 'sepia',
    page: Color(0xFFF1E4C8),
    text: Color(0xFF3B2F1E),
    highlight: Color(0xFFF3C969),
  );
  static const dark = ReaderTheme(
    id: 'dark',
    page: Color(0xFF17171A),
    text: Color(0xFFD9D6CF),
    highlight: Color(0xFF6B6A2E),
  );
  static const black = ReaderTheme(
    id: 'black',
    page: Color(0xFF000000),
    text: Color(0xFFC9C6BF),
    highlight: Color(0xFF55541F),
  );

  static const all = [paper, sepia, dark, black];

  static ReaderTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => paper);

  TextStyle style({
    double size = AppFontSizes.readingDefault,
    double lineHeight = AppFontSizes.readingLineHeight,
    String? fontFamily,
  }) => AppType.reading(
    color: text,
    size: size,
    lineHeight: lineHeight,
    fontFamily: fontFamily,
  );
}

abstract final class HighlightColors {
  static const yellow = Color(0xFFFFE58A);
  static const green = Color(0xFFB9E8B0);
  static const blue = Color(0xFFAFD4FF);
  static const pink = Color(0xFFFFC1D9);
  static const purple = Color(0xFFD6C4FF);
  static const all = [yellow, green, blue, pink, purple];

  static const yellowDark = Color(0xFF6B6A2E);
  static const greenDark = Color(0xFF2F5A3A);
  static const blueDark = Color(0xFF2B4A70);
  static const pinkDark = Color(0xFF6E3350);
  static const purpleDark = Color(0xFF4B3E78);
  static const allDark = [
    yellowDark,
    greenDark,
    blueDark,
    pinkDark,
    purpleDark,
  ];
}

abstract final class AppSpacing {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double x3 = 32;
  static const double x4 = 48;

  static const double screen = 20;
  static const double belowFloatingBar = 120;
}

abstract final class AppRadius {
  static const double card = 24;
  static const double trendingCard = 24;
  static const double quickActionCard = 22;
  static const double heroSheet = 28;
  static const double sheet = 28;
  static const double bellSquare = 14;
  static const double cover = 10;
  static const double pill = 999;

  static const BorderRadius cardAll = BorderRadius.all(Radius.circular(card));
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(sheet),
  );
  static const BorderRadius heroSheetTop = BorderRadius.vertical(
    top: Radius.circular(heroSheet),
  );
  static const BorderRadius coverAll = BorderRadius.all(Radius.circular(cover));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));
}

abstract final class AppSizes {
  static const double buttonHeight = 52;
  static const double chipHeight = 32;
  static const double segmentedHeight = 32;
  static const double avatar = 44;
  static const double iconButton = 44;
  static const double categoryCircle = 60;
  static const double coverAspect = 2 / 3;
  static const double trendingCoverHeight = 170;
  static const double heroOverlap = 46;
  static const double progressStroke = 6;
  static const double minTapTarget = 44;

  static const double tabBarBottomGap = 14;
  static const double tabBarSideInset = 18;
  static const double tabBarItem = 48;
  static const double tabBarPadding = 6;
}

abstract final class AppMotion {
  static const SpringDescription spring = SpringDescription(
    mass: 1,
    stiffness: 247,
    damping: 26.7,
  );
  static const Duration fast = Duration(milliseconds: 200);
  static const Duration normal = Duration(milliseconds: 300);
  static const Duration slow = Duration(milliseconds: 350);
  static const Duration ringFill = Duration(milliseconds: 600);
  static const Curve curve = Curves.easeOutCubic;
}

abstract final class AppTheme {
  static const ThemeMode defaultMode = ThemeMode.dark;

  static ThemeData get dark => _build(AppColors.dark, Brightness.dark);
  static ThemeData get light => _build(AppColors.light, Brightness.light);

  static ThemeData _build(AppColors c, Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final text = AppType.textTheme(c);

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: Colors.white,
      secondary: c.ai,
      onSecondary: isDark ? c.bg : Colors.white,
      error: c.danger,
      onError: Colors.white,
      surface: c.bg,
      onSurface: c.textPrimary,
      surfaceContainerHighest: c.surfaceAlt,
      outline: c.separator,
      outlineVariant: c.separator,
      tertiary: c.premium,
    );

    const pill = StadiumBorder();

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      textTheme: text,
      primaryTextTheme: text,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      extensions: <ThemeExtension<dynamic>>[c],

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),

      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: AppType.screenTitle(c.textPrimary),
        iconTheme: IconThemeData(color: c.textPrimary),
      ),

      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.cardAll),
      ),

      dividerTheme: DividerThemeData(
        color: c.separator,
        thickness: 1,
        space: 1,
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(88, AppSizes.buttonHeight),
          shape: pill,
          elevation: 0,
          backgroundColor: c.accent,
          foregroundColor: Colors.white,
          textStyle: AppType.headline(Colors.white),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(88, AppSizes.buttonHeight),
          shape: pill,
          backgroundColor: c.accent,
          foregroundColor: Colors.white,
          textStyle: AppType.headline(Colors.white),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(88, AppSizes.buttonHeight),
          shape: pill,
          side: BorderSide.none,
          backgroundColor: c.accentSoft,
          foregroundColor: c.accent,
          textStyle: AppType.headline(c.accent),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.accent,
          textStyle: AppType.headline(c.accent),
          minimumSize: const Size(AppSizes.minTapTarget, AppSizes.minTapTarget),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          foregroundColor: c.textPrimary,
          minimumSize: const Size(AppSizes.iconButton, AppSizes.iconButton),
        ),
      ),

      chipTheme: ChipThemeData(
        shape: pill,
        side: BorderSide.none,
        backgroundColor: c.accentSoft,
        selectedColor: c.accent,
        labelStyle: AppType.caption(c.accent),
        secondaryLabelStyle: AppType.caption(Colors.white),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        labelPadding: EdgeInsets.zero,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        hintStyle: AppType.body(c.textTertiary),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: c.separator),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: c.separator),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppRadius.pillAll,
          borderSide: BorderSide(color: c.accent, width: 1.5),
        ),
        prefixIconColor: c.textSecondary,
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.bg,
        showDragHandle: true,
        dragHandleColor: c.separator,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.sheetTop),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.surfaceAlt,
        contentTextStyle: AppType.subhead(c.textPrimary),
        shape: pill,
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.separator,
        circularTrackColor: c.separator,
        strokeCap: StrokeCap.round,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.separator,
        thumbColor: c.accent,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.success : c.separator,
        ),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSecondary,
        titleTextStyle: AppType.body(c.textPrimary),
        subtitleTextStyle: AppType.subhead(c.textSecondary),
      ),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  TextTheme get text => Theme.of(this).textTheme;
}
