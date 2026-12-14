import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

/// Halaman Welcome Sehatku (memakai logo `assets/logo.jpeg`).
///
/// Pastikan di pubspec.yaml sudah ada:
///   flutter:
///     assets:
///       - assets/logo.jpeg
///
/// Urutan animasi saat pertama dibuka (~3 detik):
/// 1. Logo membal masuk, glow biru-tosca menyala di belakangnya
/// 2. Riak air melebar dari logo, tiga ikon (tetes air, daun, hati)
///    mulai mengorbit pelan
/// 3. Headline muncul per baris, lalu deskripsi
/// 4. Chip Air Minum / Olahraga / Tidur muncul satu per satu
/// 5. Tombol "Mulai Sekarang" naik dan berdenyut
///
/// Setelah itu animasi ringan terus berulang: kilau lewat di logo,
/// logo melayang pelan, gelembung naik, riak air, ikon mengorbit.
class WelcomeView extends StatefulWidget {
  const WelcomeView({super.key});

  @override
  State<WelcomeView> createState() => _WelcomeViewState();
}

class _WelcomeViewState extends State<WelcomeView>
    with TickerProviderStateMixin {
  static const Color _teal = Color(0xFF2FC4D8);
  static const Color _leaf = Color(0xFF3FAE5A);

  late final AnimationController _intro; // sekali jalan
  late final AnimationController _loop; // berulang

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<double> _glow;
  late final Animation<double> _orbit;
  late final Animation<double> _line1;
  late final Animation<double> _line2;
  late final Animation<double> _body;
  late final Animation<double> _button;
  late final List<Animation<double>> _chips;

  Animation<double> _iv(
      double begin,
      double end, [
        Curve curve = Curves.easeOutCubic,
      ]) {
    return CurvedAnimation(
      parent: _intro,
      curve: Interval(begin, end, curve: curve),
    );
  }

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    );
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _logoFade = _iv(0.0, 0.12);
    _logoScale = _iv(0.0, 0.36, Curves.elasticOut);
    _glow = _iv(0.06, 0.34);
    _orbit = _iv(0.30, 0.52);
    _line1 = _iv(0.42, 0.60);
    _line2 = _iv(0.50, 0.68);
    _body = _iv(0.58, 0.76);
    _chips = [
      _iv(0.64, 0.80, Curves.easeOutBack),
      _iv(0.70, 0.86, Curves.easeOutBack),
      _iv(0.76, 0.92, Curves.easeOutBack),
    ];
    _button = _iv(0.86, 1.0, Curves.easeOutBack);

    _intro.forward();
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  void _start() {
    HapticFeedback.lightImpact();
    // AppRoutes.home sudah dihapus, jadi diarahkan ke beranda user.
    // Kalau halaman Welcome ini juga dipakai admin/dokter, ganti tujuannya
    // sesuai role (AppRoutes.adminHome / AppRoutes.dokterHome).
    Get.offAllNamed(AppRoutes.userHome);
  }

  // Muncul: fade + naik
  Widget _reveal({
    required Animation<double> animation,
    required Widget child,
    double dy = 24,
  }) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final v = animation.value;
        return Opacity(
          opacity: v.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, dy * (1 - v)),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Latar gradasi lembut
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFEAF4FB), Colors.white, Color(0xFFDDEFF5)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),

          // Gelembung air naik pelan
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _loop,
                  builder: (context, _) => CustomPaint(
                    painter: _BubblesPainter(_loop.value, AppColors.primary),
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(width: 342, child: _buildContent()),
                      ),
                    ),
                  ),
                  _buildButton(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Konten tengah
  // ---------------------------------------------------------------------------
  Widget _buildContent() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildLogoStage(),
        const SizedBox(height: 14),
        _reveal(
          animation: _line1,
          child: const Text(
            'Mulai Langkah Kecil,',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.navy,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 2),
        _reveal(
          animation: _line2,
          child: Text(
            'Wujudkan Hidup Lebih Sehat!',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ),
        const SizedBox(height: 12),
        _reveal(
          animation: _body,
          dy: 16,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Catat air minum, olahraga, dan tidurmu setiap hari dengan mudah.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.secondary,
                fontSize: 14.5,
                height: 1.45,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _miniChip(0, Icons.water_drop_rounded, 'Air Minum'),
            const SizedBox(width: 8),
            _miniChip(1, Icons.directions_run_rounded, 'Olahraga'),
            const SizedBox(width: 8),
            _miniChip(2, Icons.bedtime_rounded, 'Tidur'),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Panggung logo: glow + riak + orbit + kartu logo melayang + kilau
  // ---------------------------------------------------------------------------
  Widget _buildLogoStage() {
    const double stage = 300;
    const double card = 206;

    return SizedBox(
      height: stage,
      width: stage,
      child: AnimatedBuilder(
        animation: Listenable.merge([_intro, _loop]),
        builder: (context, _) {
          final t = _loop.value;
          final glow = _glow.value.clamp(0.0, 1.0);
          final pulse = (math.sin(2 * math.pi * t * 2) + 1) / 2; // 0..1
          final floatY = math.sin(2 * math.pi * t) * 6;

          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Glow biru + tosca di belakang logo
              Opacity(
                opacity: glow,
                child: Container(
                  height: card,
                  width: card,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(48),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(
                          alpha: 0.22 + 0.10 * pulse,
                        ),
                        blurRadius: 50 + 16 * pulse,
                        spreadRadius: 4,
                        offset: const Offset(-10, 12),
                      ),
                      BoxShadow(
                        color: _teal.withValues(alpha: 0.22 + 0.10 * pulse),
                        blurRadius: 50 + 16 * pulse,
                        spreadRadius: 4,
                        offset: const Offset(10, -6),
                      ),
                    ],
                  ),
                ),
              ),

              // Riak air
              Opacity(
                opacity: glow,
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: const Size(stage, stage),
                    painter: _RipplePainter(t, AppColors.primary, _teal),
                  ),
                ),
              ),

              // Ikon mengorbit: tetes air, daun, hati
              ..._buildOrbiters(t),

              // Kartu logo (melayang + kilau)
              Opacity(
                opacity: _logoFade.value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, floatY),
                  child: Transform.scale(
                    scale: _logoScale.value,
                    child: _buildLogoCard(card, t),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildLogoCard(double size, double t) {
    // Kilau lewat sekali tiap 3 detik (setengah siklus loop)
    final p = (t * 2) % 1.0;
    final slide = p < 0.45 ? -1.2 + (p / 0.45) * 2.4 : -3.0;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(48),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(46),
        child: ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            return LinearGradient(
              colors: [
                Colors.white.withValues(alpha: 0),
                Colors.white.withValues(alpha: 0.75),
                Colors.white.withValues(alpha: 0),
              ],
              stops: const [0.35, 0.5, 0.65],
              begin: const Alignment(-1, -0.4),
              end: const Alignment(1, 0.4),
              transform: _SlideGradient(slide),
            ).createShader(bounds);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Image.asset(
              'assets/logo.jpeg',
              fit: BoxFit.contain,
              // Jika asset belum terdaftar, tampil ikon cadangan (tidak crash)
              errorBuilder: (context, error, stack) => Icon(
                Icons.favorite_rounded,
                color: AppColors.primary,
                size: 90,
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildOrbiters(double t) {
    final items = <_Orbiter>[
      _Orbiter(Icons.water_drop_rounded, AppColors.primary),
      _Orbiter(Icons.eco_rounded, _leaf),
      _Orbiter(Icons.favorite_rounded, _teal),
    ];
    const double radius = 134;
    final appear = _orbit.value.clamp(0.0, 1.0);

    return List.generate(items.length, (i) {
      final angle = 2 * math.pi * (t + i / items.length) - math.pi / 2;
      final dx = math.cos(angle) * radius;
      final dy = math.sin(angle) * radius;
      return Transform.translate(
        offset: Offset(dx, dy),
        child: Opacity(
          opacity: appear,
          child: Transform.scale(
            scale: 0.4 + 0.6 * appear,
            child: Container(
              height: 34,
              width: 34,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: items[i].color.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Icon(items[i].icon, color: items[i].color, size: 18),
            ),
          ),
        ),
      );
    });
  }

  // ---------------------------------------------------------------------------
  // Chip fitur (melayang pelan)
  // ---------------------------------------------------------------------------
  Widget _miniChip(int index, IconData icon, String label) {
    final pop = _chips[index];
    return AnimatedBuilder(
      animation: Listenable.merge([pop, _loop]),
      builder: (context, _) {
        final float = math.sin(2 * math.pi * _loop.value + index * 1.3) * 2.5;
        return Opacity(
          opacity: pop.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, float),
            child: Transform.scale(
              scale: pop.value,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.10),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 16, color: AppColors.primary),
                    const SizedBox(width: 5),
                    Text(
                      label,
                      style: const TextStyle(
                        color: AppColors.navy,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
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

  // ---------------------------------------------------------------------------
  // Tombol Mulai Sekarang (berdenyut halus)
  // ---------------------------------------------------------------------------
  Widget _buildButton() {
    return AnimatedBuilder(
      animation: Listenable.merge([_button, _loop]),
      builder: (context, _) {
        final pulse = (math.sin(2 * math.pi * 2 * _loop.value) + 1) / 2;
        return Opacity(
          opacity: _button.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, 40 * (1 - _button.value)),
            child: Container(
              height: 58,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primary.withValues(
                      alpha: 0.22 + 0.14 * pulse,
                    ),
                    blurRadius: 16 + 10 * pulse,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Material(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(30),
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: _start,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Mulai Sekarang',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Transform.translate(
                        offset: Offset(3 * pulse, 0),
                        child: Container(
                          height: 30,
                          width: 30,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: AppColors.primary,
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

// =============================================================================
// Pendukung
// =============================================================================

class _Orbiter {
  final IconData icon;
  final Color color;
  const _Orbiter(this.icon, this.color);
}

/// Menggeser gradasi horizontal untuk efek kilau.
class _SlideGradient extends GradientTransform {
  final double slidePercent;
  const _SlideGradient(this.slidePercent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}

/// Riak air bergantian biru dan tosca di sekeliling logo.
class _RipplePainter extends CustomPainter {
  final double t; // 0..1 (loop)
  final Color colorA;
  final Color colorB;

  _RipplePainter(this.t, this.colorA, this.colorB);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final phase = (t * 2 + i / 3) % 1.0;
      final radius = 104 + (maxR - 104) * phase;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = (i.isEven ? colorA : colorB).withValues(
          alpha: (1 - phase) * 0.26,
        );
      canvas.drawCircle(center, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter old) => old.t != t;
}

/// Gelembung air yang naik pelan dari bawah layar (loop mulus).
class _BubblesPainter extends CustomPainter {
  final double t; // 0..1 (loop)
  final Color color;

  _BubblesPainter(this.t, this.color);

  // [posisi x (0..1), ukuran, kecepatan (bilangan bulat), fase]
  static const List<List<double>> _bubbles = [
    [0.10, 14, 1, 0.10],
    [0.28, 8, 2, 0.55],
    [0.50, 20, 1, 0.80],
    [0.74, 10, 2, 0.30],
    [0.90, 16, 1, 0.45],
    [0.18, 24, 1, 0.65],
    [0.64, 7, 2, 0.90],
    [0.40, 12, 1, 0.25],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in _bubbles) {
      final p = (t * b[2] + b[3]) % 1.0;
      final x = size.width * b[0] + math.sin(p * 2 * math.pi) * 10;
      final y = size.height * (1.05 - p * 1.1);
      final fade = math.sin(p * math.pi);

      final fill = Paint()..color = color.withValues(alpha: 0.10 * fade);
      final edge = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.7 * fade);

      canvas.drawCircle(Offset(x, y), b[1], fill);
      canvas.drawCircle(Offset(x, y), b[1], edge);
    }
  }

  @override
  bool shouldRepaint(covariant _BubblesPainter old) => old.t != t;
}