import 'package:flutter/material.dart';

enum VeralumeTheme {
  royalPurple('Royal Purple'),
  oceanBlue('Ocean Blue'),
  emerald('Emerald'),
  sunrise('Sunrise'),
  rose('Rose'),
  crimson('Crimson'),
  sky('Sky'),
  amber('Amber'),
  teal('Teal'),
  midnight('Midnight'),
  forest('Forest'),
  lavender('Lavender'),
  coral('Coral'),
  slate('Slate'),
  christmas('Christmas Special Edition'),
  newYear('New Year'),
  goldenScripture('Golden Scripture'),
  oliveGarden('Olive Garden'),
  ancientParchment('Ancient Parchment'),
  emeraldWisdom('Emerald Wisdom'),
  paperWhite('Paper White');

  const VeralumeTheme(this.label);
  final String label;
}

@immutable
class VeralumePalette extends ThemeExtension<VeralumePalette> {
  const VeralumePalette(
    this.primary,
    this.secondary,
    this.accent,
    this.background,
    this.surface,
    this.card,
    this.text,
    this.secondaryText,
    this.border,
    this.navigation,
    this.highlight,
    this.david,
    this.reader,
    this.stories,
    this.quizzes,
    this.settings,
    this.footer,
    this.brightness,
  );
  final Color primary,
      secondary,
      accent,
      background,
      surface,
      card,
      text,
      secondaryText,
      border,
      navigation,
      highlight,
      david,
      reader,
      stories,
      quizzes,
      settings,
      footer;
  final Brightness brightness;
  @override
  VeralumePalette copyWith() => this;
  @override
  VeralumePalette lerp(covariant VeralumePalette? other, double t) =>
      other == null || t < .5 ? this : other;
}

class AppTheme {
  static const gold = Color(0xFFD9B86C),
      navy = Color(0xFF111827),
      cream = Color(0xFFFFFBF2);
  static const palettes = <VeralumeTheme, VeralumePalette>{
    VeralumeTheme.royalPurple: VeralumePalette(
      Color(0xFF7251B5),
      Color(0xFF9D79D6),
      Color(0xFFE0B85A),
      Color(0xFFF8F5FC),
      Color(0xFFFFFBFF),
      Color(0xFFF0EAF8),
      Color(0xFF251B32),
      Color(0xFF695D75),
      Color(0xFFD9CFE5),
      Color(0xFFF7F1FC),
      Color(0xFFFFE59A),
      Color(0xFF6842A5),
      Color(0xFFFFFCF6),
      Color(0xFF8A5CB5),
      Color(0xFFC08A2C),
      Color(0xFF7251B5),
      Color(0xFF2C1D3C),
      Brightness.light,
    ),
    VeralumeTheme.oceanBlue: VeralumePalette(
      Color(0xFF1769AA),
      Color(0xFF3C8DCA),
      Color(0xFF56C1C8),
      Color(0xFFF2F8FC),
      Color(0xFFFBFDFF),
      Color(0xFFE5F1F8),
      Color(0xFF142735),
      Color(0xFF536B7A),
      Color(0xFFC8DCE8),
      Color(0xFFEDF6FB),
      Color(0xFFA9E4E7),
      Color(0xFF145A91),
      Color(0xFFFAFDFE),
      Color(0xFF287FB4),
      Color(0xFF168C91),
      Color(0xFF1769AA),
      Color(0xFF102F45),
      Brightness.light,
    ),
    VeralumeTheme.emerald: VeralumePalette(
      Color(0xFF167D5A),
      Color(0xFF43A47D),
      Color(0xFFD2A93B),
      Color(0xFFF3F9F5),
      Color(0xFFFCFEFC),
      Color(0xFFE3F1E9),
      Color(0xFF173128),
      Color(0xFF587166),
      Color(0xFFC7DED1),
      Color(0xFFEDF7F1),
      Color(0xFFF8E39A),
      Color(0xFF126849),
      Color(0xFFFCFFF9),
      Color(0xFF2C8B65),
      Color(0xFFB27D16),
      Color(0xFF167D5A),
      Color(0xFF123B2C),
      Brightness.light,
    ),
    VeralumeTheme.sunrise: VeralumePalette(
      Color(0xFFD56B32),
      Color(0xFFE79A55),
      Color(0xFFB94E67),
      Color(0xFFFFF8F1),
      Color(0xFFFFFDFC),
      Color(0xFFFBE9DA),
      Color(0xFF38251C),
      Color(0xFF806557),
      Color(0xFFEACFBA),
      Color(0xFFFFF2E7),
      Color(0xFFFFD68A),
      Color(0xFFB9532B),
      Color(0xFFFFFCF7),
      Color(0xFFD8753F),
      Color(0xFFB94E67),
      Color(0xFFC65E2C),
      Color(0xFF4A291C),
      Brightness.light,
    ),
    VeralumeTheme.rose: VeralumePalette(
      Color(0xFFB84F74),
      Color(0xFFD17B98),
      Color(0xFF8D6AB8),
      Color(0xFFFFF6F8),
      Color(0xFFFFFCFD),
      Color(0xFFF8E5EB),
      Color(0xFF39212A),
      Color(0xFF80616D),
      Color(0xFFE7CAD4),
      Color(0xFFFDF0F4),
      Color(0xFFFFD4A8),
      Color(0xFF9C4162),
      Color(0xFFFFFCFA),
      Color(0xFFC05B7D),
      Color(0xFF8060A8),
      Color(0xFFB84F74),
      Color(0xFF482432),
      Brightness.light,
    ),
    VeralumeTheme.crimson: VeralumePalette(
      Color(0xFF9E2A3B),
      Color(0xFFC4515D),
      Color(0xFFD8A63A),
      Color(0xFFFBF5F4),
      Color(0xFFFFFCFB),
      Color(0xFFF4E4E3),
      Color(0xFF351D20),
      Color(0xFF785D60),
      Color(0xFFE2C8C8),
      Color(0xFFF9EEEE),
      Color(0xFFF5D98A),
      Color(0xFF862231),
      Color(0xFFFFFBF7),
      Color(0xFFAA3748),
      Color(0xFFB18122),
      Color(0xFF9E2A3B),
      Color(0xFF421D24),
      Brightness.light,
    ),
    VeralumeTheme.sky: VeralumePalette(
      Color(0xFF287DB8),
      Color(0xFF69A9D1),
      Color(0xFFF2A65A),
      Color(0xFFF4FAFE),
      Color(0xFFFCFEFF),
      Color(0xFFE5F3FA),
      Color(0xFF18303F),
      Color(0xFF58717F),
      Color(0xFFC9DFEA),
      Color(0xFFECF7FC),
      Color(0xFFFFD9A6),
      Color(0xFF216B9D),
      Color(0xFFFCFEFE),
      Color(0xFF3D8CC0),
      Color(0xFFD17F30),
      Color(0xFF287DB8),
      Color(0xFF17384D),
      Brightness.light,
    ),
    VeralumeTheme.amber: VeralumePalette(
      Color(0xFF9B6912),
      Color(0xFFC58A21),
      Color(0xFF386A64),
      Color(0xFFFFFAEF),
      Color(0xFFFFFDF8),
      Color(0xFFF7EBCF),
      Color(0xFF342A18),
      Color(0xFF75684F),
      Color(0xFFE5D4AC),
      Color(0xFFFCF3DD),
      Color(0xFFFFD86A),
      Color(0xFF7D5510),
      Color(0xFFFFFDF7),
      Color(0xFFA97518),
      Color(0xFF386A64),
      Color(0xFF91610F),
      Color(0xFF3D3018),
      Brightness.light,
    ),
    VeralumeTheme.teal: VeralumePalette(
      Color(0xFF087F78),
      Color(0xFF42A69E),
      Color(0xFFE2A84B),
      Color(0xFFF1FAF9),
      Color(0xFFFBFEFD),
      Color(0xFFDFF2F0),
      Color(0xFF143330),
      Color(0xFF53726E),
      Color(0xFFBFDFDB),
      Color(0xFFEAF7F5),
      Color(0xFFFFDD8A),
      Color(0xFF076A64),
      Color(0xFFFAFEFC),
      Color(0xFF188D84),
      Color(0xFFC18427),
      Color(0xFF087F78),
      Color(0xFF103D39),
      Brightness.light,
    ),
    VeralumeTheme.midnight: VeralumePalette(
      Color(0xFF9B8BE8),
      Color(0xFF5CA6D6),
      Color(0xFFE2B85B),
      Color(0xFF0B1220),
      Color(0xFF111B2D),
      Color(0xFF18253A),
      Color(0xFFF3F0FA),
      Color(0xFFAFB8C9),
      Color(0xFF2A3A52),
      Color(0xFF101A2A),
      Color(0xFF655522),
      Color(0xFF7968CC),
      Color(0xFF0E1827),
      Color(0xFF6D79CA),
      Color(0xFFC39335),
      Color(0xFF8979D5),
      Color(0xFF070C15),
      Brightness.dark,
    ),
    VeralumeTheme.forest: VeralumePalette(
      Color(0xFF356B4D),
      Color(0xFF6A9B72),
      Color(0xFFD7B45A),
      Color(0xFFF4F8F1),
      Color(0xFFFCFEFA),
      Color(0xFFE5EFE2),
      Color(0xFF1E3024),
      Color(0xFF607365),
      Color(0xFFC9D9C9),
      Color(0xFFEDF5EA),
      Color(0xFFF2D98F),
      Color(0xFF2D5B40),
      Color(0xFFFCFFF9),
      Color(0xFF477A59),
      Color(0xFFA47C2F),
      Color(0xFF356B4D),
      Color(0xFF1B3827),
      Brightness.light,
    ),
    VeralumeTheme.lavender: VeralumePalette(
      Color(0xFF7664A8),
      Color(0xFFA28FC9),
      Color(0xFFD5A96B),
      Color(0xFFF8F6FC),
      Color(0xFFFFFDFF),
      Color(0xFFEEE9F6),
      Color(0xFF2D2639),
      Color(0xFF6F667D),
      Color(0xFFD8D0E4),
      Color(0xFFF3EFF9),
      Color(0xFFFFE0A8),
      Color(0xFF67558F),
      Color(0xFFFFFCFF),
      Color(0xFF8A76B8),
      Color(0xFFAD8042),
      Color(0xFF7664A8),
      Color(0xFF302541),
      Brightness.light,
    ),
    VeralumeTheme.coral: VeralumePalette(
      Color(0xFFC45E55),
      Color(0xFFE28C78),
      Color(0xFF547F7A),
      Color(0xFFFFF7F3),
      Color(0xFFFFFDFC),
      Color(0xFFF8E7E0),
      Color(0xFF382522),
      Color(0xFF80635C),
      Color(0xFFE9CEC5),
      Color(0xFFFFF0E9),
      Color(0xFFFFD9A0),
      Color(0xFFA84D47),
      Color(0xFFFFFCF8),
      Color(0xFFC66A5E),
      Color(0xFF547F7A),
      Color(0xFFC45E55),
      Color(0xFF472A26),
      Brightness.light,
    ),
    VeralumeTheme.slate: VeralumePalette(
      Color(0xFF53677F),
      Color(0xFF7F92A8),
      Color(0xFFD2A95B),
      Color(0xFFF4F6F9),
      Color(0xFFFCFDFE),
      Color(0xFFE7ECF2),
      Color(0xFF222D3A),
      Color(0xFF5F6C7B),
      Color(0xFFCCD5DF),
      Color(0xFFEDF1F6),
      Color(0xFFFFE1A0),
      Color(0xFF485C73),
      Color(0xFFFBFCFE),
      Color(0xFF627991),
      Color(0xFF9D772F),
      Color(0xFF53677F),
      Color(0xFF202C3A),
      Brightness.light,
    ),
    VeralumeTheme.christmas: VeralumePalette(
      Color(0xFF1F5A43),
      Color(0xFF9D3545),
      Color(0xFFD6AC58),
      Color(0xFFF6F4EA),
      Color(0xFFFFFEF9),
      Color(0xFFE8EEE5),
      Color(0xFF1E2D24),
      Color(0xFF647267),
      Color(0xFFD2DDD0),
      Color(0xFFEEF3EA),
      Color(0xFFF7E9B7),
      Color(0xFF184B39),
      Color(0xFFFFFCF3),
      Color(0xFF287052),
      Color(0xFFA33343),
      Color(0xFF1F5A43),
      Color(0xFF173D30),
      Brightness.light,
    ),
    VeralumeTheme.newYear: VeralumePalette(
      Color(0xFF334FA3),
      Color(0xFF527BD1),
      Color(0xFFE2B85F),
      Color(0xFFF4F6FD),
      Color(0xFFFFFEFF),
      Color(0xFFE8ECF8),
      Color(0xFF20263D),
      Color(0xFF616A83),
      Color(0xFFD1D8EA),
      Color(0xFFEEF1FA),
      Color(0xFFFFE9AE),
      Color(0xFF293F88),
      Color(0xFFFFFCF4),
      Color(0xFF405EAE),
      Color(0xFF168C8A),
      Color(0xFF334FA3),
      Color(0xFF222D56),
      Brightness.light,
    ),
    VeralumeTheme.goldenScripture: VeralumePalette(
      Color(0xFF765323),
      Color(0xFFB68A43),
      Color(0xFFD5B45F),
      Color(0xFFFAF5E9),
      Color(0xFFFFFCF5),
      Color(0xFFF1E8D5),
      Color(0xFF30271B),
      Color(0xFF786B56),
      Color(0xFFE2D5BA),
      Color(0xFFF8F0DE),
      Color(0xFFFFE7A0),
      Color(0xFF65451E),
      Color(0xFFFFFCF5),
      Color(0xFF96703A),
      Color(0xFFA67B2D),
      Color(0xFF765323),
      Color(0xFF332719),
      Brightness.light,
    ),
    VeralumeTheme.oliveGarden: VeralumePalette(
      Color(0xFF52643C),
      Color(0xFF82915C),
      Color(0xFFC7A957),
      Color(0xFFF5F6ED),
      Color(0xFFFCFDF8),
      Color(0xFFE9EDDC),
      Color(0xFF283022),
      Color(0xFF68705D),
      Color(0xFFD5DCC6),
      Color(0xFFF1F4E7),
      Color(0xFFE9D99A),
      Color(0xFF4A5A34),
      Color(0xFFFCFDF8),
      Color(0xFF61734A),
      Color(0xFF9B7D36),
      Color(0xFF52643C),
      Color(0xFF293321),
      Brightness.light,
    ),
    VeralumeTheme.ancientParchment: VeralumePalette(
      Color(0xFF8B6339),
      Color(0xFFB18455),
      Color(0xFF9D7137),
      Color(0xFFF7F0E3),
      Color(0xFFFFFAF0),
      Color(0xFFEFE3CF),
      Color(0xFF35291D),
      Color(0xFF786653),
      Color(0xFFE1D1B9),
      Color(0xFFF5EBDD),
      Color(0xFFFFE5A2),
      Color(0xFF76512D),
      Color(0xFFFFFAF0),
      Color(0xFF9A7046),
      Color(0xFF9D7137),
      Color(0xFF8B6339),
      Color(0xFF3C2C1D),
      Brightness.light,
    ),
    VeralumeTheme.emeraldWisdom: VeralumePalette(
      Color(0xFF17644D),
      Color(0xFF43866C),
      Color(0xFFC4A34B),
      Color(0xFFF1F7F3),
      Color(0xFFFBFEFC),
      Color(0xFFE0EEE6),
      Color(0xFF19352B),
      Color(0xFF587267),
      Color(0xFFC8DDD2),
      Color(0xFFEAF4EE),
      Color(0xFFF2E2A7),
      Color(0xFF14553F),
      Color(0xFFFBFEFC),
      Color(0xFF2D795D),
      Color(0xFFA17B25),
      Color(0xFF17644D),
      Color(0xFF183B2E),
      Brightness.light,
    ),
    VeralumeTheme.paperWhite: VeralumePalette(
      Color(0xFF75624B),
      Color(0xFF998873),
      Color(0xFFC7A85B),
      Color(0xFFF8F7F2),
      Color(0xFFFFFEFA),
      Color(0xFFF0EFE8),
      Color(0xFF302F2A),
      Color(0xFF77756D),
      Color(0xFFDDDAD0),
      Color(0xFFF2F0E8),
      Color(0xFFF6E6AD),
      Color(0xFF6B5A44),
      Color(0xFFFFFEFA),
      Color(0xFF8B7A60),
      Color(0xFFA18442),
      Color(0xFF786B57),
      Color(0xFF453F34),
      Brightness.light,
    ),
  };
  static ThemeData forTheme(VeralumeTheme selected) {
    final p = palettes[selected]!;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.primary,
          brightness: p.brightness,
          surface: p.surface,
        ).copyWith(
          primary: p.primary,
          secondary: p.secondary,
          tertiary: p.accent,
          outline: p.border,
          surfaceContainerHighest: p.card,
        );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: p.brightness,
    );
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    return base.copyWith(
      scaffoldBackgroundColor: p.background,
      extensions: [p],
      textTheme: base.textTheme.apply(bodyColor: p.text, displayColor: p.text),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _SoftPageTransitionsBuilder(),
          TargetPlatform.iOS: _SoftPageTransitionsBuilder(),
          TargetPlatform.linux: _SoftPageTransitionsBuilder(),
          TargetPlatform.macOS: _SoftPageTransitionsBuilder(),
          TargetPlatform.windows: _SoftPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.text,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: p.navigation,
        indicatorColor: p.primary.withValues(alpha: .18),
        height: 72,
      ),
      cardTheme: CardThemeData(elevation: 0, color: p.card, shape: rounded),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        modalBackgroundColor: p.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.primary,
        foregroundColor: scheme.onPrimary,
      ),
    );
  }

  static ThemeData light() => forTheme(VeralumeTheme.royalPurple);
  static ThemeData dark() => forTheme(VeralumeTheme.midnight);

  static Widget paperTextureOverlay() => const IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        painter: _PaperTexturePainter(),
        child: SizedBox.expand(),
      ),
    ),
  );
}

class _PaperTexturePainter extends CustomPainter {
  const _PaperTexturePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final fiberPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final speckPaint = Paint()..style = PaintingStyle.fill;

    for (var i = 0; i < 210; i++) {
      final x = ((i * 73 + 29) % 997) / 997 * size.width;
      final y = ((i * 191 + 13) % 991) / 991 * size.height;
      final length = 3.0 + (i % 9) * 1.35;
      final slope = ((i % 5) - 2) * .22;
      fiberPaint
        ..color = i.isEven ? const Color(0x147B715D) : const Color(0x10A5967A)
        ..strokeWidth = i % 7 == 0 ? .7 : .45;
      canvas.drawLine(Offset(x, y), Offset(x + length, y + slope), fiberPaint);
    }

    for (var i = 0; i < 96; i++) {
      final x = ((i * 137 + 47) % 983) / 983 * size.width;
      final y = ((i * 83 + 71) % 977) / 977 * size.height;
      speckPaint.color = i.isEven
          ? const Color(0x127B715D)
          : const Color(0x0FA5967A);
      canvas.drawCircle(Offset(x, y), .45 + (i % 3) * .18, speckPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PaperTexturePainter oldDelegate) => false;
}

class _SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const _SoftPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final eased = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: eased,
      child: SlideTransition(
        position: eased.drive(
          Tween<Offset>(begin: const Offset(.025, 0), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }
}

extension VeralumeThemeContext on BuildContext {
  VeralumePalette get palette => Theme.of(this).extension<VeralumePalette>()!;
}
