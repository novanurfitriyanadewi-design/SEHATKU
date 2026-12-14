import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../theme/sehatku_ui.dart';

// ============================================================================
// STAGE: avatar + glow berlapis + ripple + ikon melayang (ukuran tetap 300x300)
// Bungkus dengan FittedBox / SizedBox kalau mau diperkecil.
// ============================================================================
class GlowAvatarStage extends StatelessWidget {
  /// Loop 0..1 yang berulang terus (untuk glow, ripple, melayang).
  final Animation<double> loop;

  /// 0..1: seberapa "menyala" glow, ripple, dan ikon (untuk animasi masuk).
  final Animation<double> appear;

  const GlowAvatarStage({super.key, required this.loop, required this.appear});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 300,
      height: 300,
      child: AnimatedBuilder(
        animation: Listenable.merge([loop, appear]),
        builder: (context, _) {
          final t = loop.value;
          final a = appear.value.clamp(0.0, 1.0);
          final pulse = (math.sin(t * 2 * math.pi) + 1) / 2; // 0..1
          final bob = math.sin(t * 2 * math.pi) * 5;

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Ripple ring
              for (int i = 0; i < 3; i++) _ring((t + i / 3) % 1.0, a),

              // Glow lapis luar (lebar, lembut)
              Container(
                width: 190,
                height: 190,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF2DD4BF)
                          .withValues(alpha: (0.18 + 0.12 * pulse) * a),
                      blurRadius: 70 + 20 * pulse,
                      spreadRadius: 10,
                    ),
                  ],
                ),
              ),
              // Glow lapis dalam (biru utama)
              Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: SK.primary
                          .withValues(alpha: (0.28 + 0.20 * pulse) * a),
                      blurRadius: 36 + 18 * pulse,
                      spreadRadius: 4,
                    ),
                  ],
                ),
              ),
              // Lingkaran latar
              Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Colors.white, Color(0xFFEAF2FF)],
                  ),
                  border: Border.all(
                    color: SK.primary.withValues(alpha: 0.35),
                    width: 3,
                  ),
                ),
              ),
              // Avatar
              Transform.translate(
                offset: Offset(0, 14 - bob),
                child: const HealthyAvatar(width: 150),
              ),

              // Ikon melayang
              _icon(Icons.favorite, Colors.redAccent, const Offset(-108, -72),
                  0.0, t, a),
              _icon(Icons.water_drop, Colors.lightBlue, const Offset(108, -62),
                  0.25, t, a),
              _icon(Icons.eco, Colors.green, const Offset(-106, 70), 0.5, t, a),
              _icon(Icons.directions_run, SK.primary, const Offset(108, 76),
                  0.75, t, a),
            ],
          );
        },
      ),
    );
  }

  Widget _ring(double p, double a) {
    return Opacity(
      opacity: ((1 - p) * 0.45 * a).clamp(0.0, 1.0),
      child: Container(
        width: 170 + 125 * p,
        height: 170 + 125 * p,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: SK.primary, width: 2),
        ),
      ),
    );
  }

  Widget _icon(IconData icon, Color color, Offset pos, double phase, double t,
      double a) {
    final dy = math.sin((t + phase) * 2 * math.pi) * 6;
    return Transform.translate(
      offset: Offset(pos.dx, pos.dy + dy),
      child: Opacity(
        opacity: a,
        child: Transform.scale(
          scale: 0.5 + 0.5 * a,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: SK.cardShadow,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// AVATAR: melambai, berkedip, bernapas. Tanpa asset. Rasio 200:240.
// ============================================================================
class HealthyAvatar extends StatefulWidget {
  final double width;
  const HealthyAvatar({super.key, this.width = 150});

  @override
  State<HealthyAvatar> createState() => _HealthyAvatarState();
}

class _HealthyAvatarState extends State<HealthyAvatar>
    with TickerProviderStateMixin {
  late final AnimationController _wave;
  late final AnimationController _blink;
  late final AnimationController _breathe;

  @override
  void initState() {
    super.initState();
    _wave = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();

    _breathe = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wave.dispose();
    _blink.dispose();
    _breathe.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      height: widget.width * 1.2,
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: Listenable.merge([_wave, _blink, _breathe]),
          builder: (context, _) {
            final t = _blink.value;
            final blink =
            t > 0.92 ? math.sin((t - 0.92) / 0.08 * math.pi) : 0.0;
            return CustomPaint(
              painter: _AvatarPainter(
                wave: Curves.easeInOut.transform(_wave.value),
                blink: blink,
                breathe: _breathe.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AvatarPainter extends CustomPainter {
  final double wave;
  final double blink;
  final double breathe;

  _AvatarPainter({
    required this.wave,
    required this.blink,
    required this.breathe,
  });

  static const _skin = Color(0xFFFFD3B0);
  static const _skinShade = Color(0xFFF2B98F);
  static const _hair = Color(0xFF2B2B3A);
  static const _pants = Color(0xFF1F3A5F);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 200, size.height / 240);

    final skin = Paint()..color = _skin;
    final shirt = Paint()..color = SK.primary;
    final white = Paint()..color = Colors.white;

    // Bayangan tanah
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(100, 231), width: 92, height: 10),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    // Kaki
    final pants = Paint()..color = _pants;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(76, 168, 22, 56), const Radius.circular(8)),
      pants,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          const Rect.fromLTWH(102, 168, 22, 56), const Radius.circular(8)),
      pants,
    );

    // Sepatu
    final shoe = Paint()..color = Colors.white;
    final shoeStripe = Paint()..color = SK.primary;
    for (final x in [72.0, 100.0]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, 220, 30, 12), const Radius.circular(6)),
        shoe,
      );
      canvas.drawRect(Rect.fromLTWH(x + 4, 226, 22, 3), shoeStripe);
    }

    // Bagian atas (bernapas)
    canvas.save();
    canvas.translate(0, -breathe * 2.0);

    final skinStroke = Paint()
      ..color = _skin
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;
    final sleeve = Paint()
      ..color = SK.primary
      ..strokeWidth = 19
      ..strokeCap = StrokeCap.round;

    // Lengan kiri
    canvas.drawLine(const Offset(68, 120), const Offset(54, 160), skinStroke);
    canvas.drawLine(const Offset(68, 118), const Offset(62, 134), sleeve);
    canvas.drawCircle(const Offset(53, 164), 9, skin);

    // Badan
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        const Rect.fromLTWH(66, 100, 68, 76),
        topLeft: const Radius.circular(26),
        topRight: const Radius.circular(26),
        bottomLeft: const Radius.circular(10),
        bottomRight: const Radius.circular(10),
      ),
      shirt,
    );

    // Logo medis
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(100, 138), width: 8, height: 24),
        const Radius.circular(2),
      ),
      white,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: const Offset(100, 138), width: 24, height: 8),
        const Radius.circular(2),
      ),
      white,
    );

    // Lengan kanan (melambai)
    canvas.save();
    canvas.translate(130, 116);
    canvas.rotate(0.35 + wave * 0.55);
    canvas.drawLine(const Offset(0, -12), const Offset(0, -46), skinStroke);
    canvas.drawLine(const Offset(0, 0), const Offset(0, -16), sleeve);
    canvas.drawCircle(const Offset(0, -53), 9, skin);
    canvas.restore();

    // Leher
    canvas.drawRect(
      const Rect.fromLTWH(92, 88, 16, 16),
      Paint()..color = _skinShade,
    );

    // Telinga & kepala
    canvas.drawCircle(const Offset(66, 70), 6, skin);
    canvas.drawCircle(const Offset(134, 70), 6, skin);
    canvas.drawCircle(const Offset(100, 66), 34, skin);

    // Rambut
    final hairPath = Path()
      ..moveTo(65, 68)
      ..cubicTo(60, 26, 140, 26, 135, 68)
      ..cubicTo(128, 52, 112, 46, 100, 48)
      ..cubicTo(88, 46, 72, 52, 65, 68)
      ..close();
    canvas.drawPath(hairPath, Paint()..color = _hair);

    // Alis
    final brow = Paint()
      ..color = _hair
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(82, 61), const Offset(93, 60), brow);
    canvas.drawLine(const Offset(107, 60), const Offset(118, 61), brow);

    // Mata
    final eyeH = 9 * (1 - blink) + 1.5;
    final eye = Paint()..color = _hair;
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(88, 70), width: 6, height: eyeH),
        eye);
    canvas.drawOval(
        Rect.fromCenter(center: const Offset(112, 70), width: 6, height: eyeH),
        eye);

    // Pipi
    final cheek = Paint()
      ..color = const Color(0xFFFF9E9E).withValues(alpha: 0.55);
    canvas.drawCircle(const Offset(79, 80), 5, cheek);
    canvas.drawCircle(const Offset(121, 80), 5, cheek);

    // Senyum
    final smile = Paint()
      ..color = _hair
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCenter(center: const Offset(100, 80), width: 24, height: 16),
      0.25,
      math.pi - 0.5,
      false,
      smile,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AvatarPainter old) =>
      old.wave != wave || old.blink != blink || old.breathe != breathe;
}