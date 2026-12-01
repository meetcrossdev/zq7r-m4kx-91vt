import 'package:flutter/material.dart';

/// Build number passed in by the GitHub build (--dart-define=BUILD=...).
const String kBuild = String.fromEnvironment('BUILD', defaultValue: 'dev');

/// Sunrise colours (same as the website).
class NcColors {
  static const violet = Color(0xFF5B3FD6);
  static const deep = Color(0xFF16124A);
  static const indigo = Color(0xFF2C2A84);
  static const purple = Color(0xFF5A4FB0);
  static const gold = Color(0xFFFFCF8A);
  static const page = Color(0xFFEEF0FB);
  static const ink = Color(0xFF1C1A3A);
}

void main() => runApp(const NcsApp());

class NcsApp extends StatelessWidget {
  const NcsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nepali Christian Songs',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: NcColors.violet, surface: Colors.white),
        scaffoldBackgroundColor: NcColors.page,
      ),
      home: const WelcomeScreen(),
    );
  }
}

/// Phase 0: a first screen that proves the build pipeline works.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [NcColors.deep, NcColors.indigo, NcColors.purple, Color(0xFFE9A77A)],
            stops: [0, .5, .8, 1.15],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _Logo(),
                const SizedBox(height: 22),
                const Text(
                  'Nepali Christian Songs',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text(
                  'नेपाली ख्रीष्टीय गीतहरू',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFDCD8FF), fontSize: 18),
                ),
                const SizedBox(height: 36),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: .25)),
                  ),
                  child: Column(
                    children: [
                      const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle, color: NcColors.gold),
                          SizedBox(width: 8),
                          Text('The app pipeline works',
                              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text('Test build #$kBuild', style: const TextStyle(color: Color(0xFFDCD8FF))),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                const Text(
                  'Songs, lyrics and offline listening are coming in the next builds.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFDCD8FF), fontSize: 14, height: 1.4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cross over an open book, like the website logo.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: .3)),
      ),
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 32;
    final p = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s * .9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.translate(size.width * .2, size.height * .2);
    canvas.scale(.6);
    canvas.drawLine(Offset(16 * s, 3 * s), Offset(16 * s, 17 * s), p);
    canvas.drawLine(Offset(11 * s, 8 * s), Offset(21 * s, 8 * s), p);
    final book = Path()
      ..moveTo(3 * s, 21 * s)
      ..cubicTo(7 * s, 19 * s, 12 * s, 19 * s, 16 * s, 22 * s)
      ..cubicTo(20 * s, 19 * s, 25 * s, 19 * s, 29 * s, 21 * s)
      ..lineTo(29 * s, 28 * s)
      ..cubicTo(25 * s, 26 * s, 20 * s, 26 * s, 16 * s, 29 * s)
      ..cubicTo(12 * s, 26 * s, 7 * s, 26 * s, 3 * s, 28 * s)
      ..close();
    canvas.drawPath(book, p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
