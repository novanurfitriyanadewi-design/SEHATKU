import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import 'splash_view.dart' show HealthyAvatar;

/// Onboarding SehatKu: 3 halaman dengan ilustrasi, indikator, dan tombol Next.
class OnboardingView extends StatefulWidget {
  const OnboardingView({super.key});

  @override
  State<OnboardingView> createState() => _OnboardingViewState();
}

class _OnboardingViewState extends State<OnboardingView>
    with SingleTickerProviderStateMixin {
  final PageController _page = PageController();
  late final AnimationController _float;
  int _index = 0;

  static const _pages = <_OnbData>[
    _OnbData(
      title: 'Selamat Datang di',
      highlight: 'SehatKu',
      desc: 'Teman harianmu untuk hidup lebih sehat. Mulai dari langkah kecil yang mudah dilakukan.',
    ),
    _OnbData(
      title: 'Catat',
      highlight: 'Kebiasaanmu',
      desc: 'Catat air minum, olahraga, dan tidurmu setiap hari dalam satu tempat, tanpa ribet.',
    ),
    _OnbData(
      title: 'Raih Hidup',
      highlight: 'Lebih Sehat',
      desc: 'Langkah kecil setiap hari membawa perubahan besar. Pantau progresmu dan konsultasi dengan ahli.',
    ),
  ];

  bool get _isLast => _index == _pages.length - 1;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _page.dispose();
    _float.dispose();
    super.dispose();
  }

  void _finish() {
    HapticFeedback.lightImpact();
    // Ganti tujuan jika alurmu berbeda (mis. AppRoutes.register).
    Get.offAllNamed(AppRoutes.login);
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_isLast) {
      _finish();
    } else {
      _page.nextPage(
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SK.canvas,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE3EEFF), SK.wash, SK.canvas],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Tombol Lewati
              SizedBox(
                height: 48,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: AnimatedOpacity(
                    opacity: _isLast ? 0 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: TextButton(
                      onPressed: _isLast ? null : _finish,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          'Lewati',
                          style: TextStyle(
                            color: SK.muted,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Halaman
              Expanded(
                child: PageView.builder(
                  controller: _page,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) =>
                      _OnbPage(data: _pages[i], illustration: _illustration(i)),
                ),
              ),

              // Indikator + tombol
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 8, 28, 24),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(_pages.length, (i) {
                        final active = i == _index;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          height: 8,
                          width: active ? 26 : 8,
                          decoration: BoxDecoration(
                            color: active ? SK.primary : SK.outline,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 22),
                    _NextButton(
                      label: _isLast ? 'Mulai Sekarang' : 'Lanjut',
                      onPressed: _next,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _illustration(int i) {
    switch (i) {
      case 0:
        return _WelcomeIllustration(anim: _float);
      case 1:
        return _HabitIllustration(anim: _float);
      default:
        return _GoalIllustration(anim: _float);
    }
  }
}

class _OnbData {
  final String title;
  final String highlight;
  final String desc;
  const _OnbData({
    required this.title,
    required this.highlight,
    required this.desc,
  });
}

// ============================================================================
// Layout satu halaman
// ============================================================================

class _OnbPage extends StatelessWidget {
  final _OnbData data;
  final Widget illustration;
  const _OnbPage({required this.data, required this.illustration});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: SK.navy,
              height: 1.15,
              letterSpacing: -0.5,
            ),
          ),
          Text(
            data.highlight,
            style: const TextStyle(
              fontSize: 30,
              fontWeight: FontWeight.w800,
              color: SK.primary,
              height: 1.15,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            data.desc,
            style: const TextStyle(
              fontSize: 14.5,
              color: SK.muted,
              height: 1.5,
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(width: 320, height: 320, child: illustration),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Helper animasi melayang
// ============================================================================

class _Float extends StatelessWidget {
  final Animation<double> anim;
  final double phase;
  final double amplitude;
  final Widget child;
  const _Float({
    required this.anim,
    required this.child,
    this.phase = 0,
    this.amplitude = 6,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: anim,
      child: child,
      builder: (context, child) {
        final dy = math.sin((anim.value + phase) * 2 * math.pi) * amplitude;
        return Transform.translate(offset: Offset(0, dy), child: child);
      },
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  const _Blob({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.45),
        gradient: RadialGradient(
          colors: [
            SK.primary.withValues(alpha: 0.20),
            SK.primary.withValues(alpha: 0.06),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const _Chip({required this.icon, required this.color}) : size = 22;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: SK.cardShadow,
      ),
      child: Icon(icon, color: color, size: size),
    );
  }
}

// ============================================================================
// Ilustrasi 1: Selamat datang (avatar)
// ============================================================================

class _WelcomeIllustration extends StatelessWidget {
  final Animation<double> anim;
  const _WelcomeIllustration({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const _Blob(size: 280),
        // Glow lembut di belakang avatar
        AnimatedBuilder(
          animation: anim,
          builder: (context, _) {
            final p = (math.sin(anim.value * 2 * math.pi) + 1) / 2;
            return Container(
              width: 170,
              height: 170,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: SK.primary.withValues(alpha: 0.22 + 0.18 * p),
                    blurRadius: 36 + 18 * p,
                    spreadRadius: 4,
                  ),
                ],
              ),
            );
          },
        ),
        Positioned(
          bottom: 28,
          child: _Float(
            anim: anim,
            amplitude: 4,
            child: const HealthyAvatar(width: 170),
          ),
        ),
        Positioned(
          top: 22,
          left: 14,
          child: _Float(
            anim: anim,
            child: const _Chip(icon: Icons.favorite, color: Colors.redAccent),
          ),
        ),
        Positioned(
          top: 50,
          right: 10,
          child: _Float(
            anim: anim,
            phase: 0.33,
            child: const _Chip(icon: Icons.water_drop, color: Colors.lightBlue),
          ),
        ),
        Positioned(
          bottom: 56,
          left: 6,
          child: _Float(
            anim: anim,
            phase: 0.66,
            child: const _Chip(icon: Icons.eco, color: Colors.green),
          ),
        ),
        Positioned(
          bottom: 40,
          right: 14,
          child: _Float(
            anim: anim,
            phase: 0.5,
            child: const _Chip(icon: Icons.directions_run, color: SK.primary),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// Ilustrasi 2: Checklist kebiasaan
// ============================================================================

class _HabitIllustration extends StatelessWidget {
  final Animation<double> anim;
  const _HabitIllustration({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const _Blob(size: 290),
        _Float(
          anim: anim,
          amplitude: 4,
          child: Container(
            width: 220,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(30),
              boxShadow: [
                BoxShadow(
                  color: SK.primary.withValues(alpha: 0.18),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.menu_rounded, size: 18, color: SK.navy),
                    SizedBox(width: 8),
                    Text(
                      'Hari Ini',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: SK.navy,
                      ),
                    ),
                    Spacer(),
                    Icon(
                      Icons.calendar_today_rounded,
                      size: 16,
                      color: SK.muted,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const _HabitRow(
                  icon: Icons.water_drop_rounded,
                  color: Colors.lightBlue,
                  label: 'Minum 8 gelas',
                  done: true,
                ),
                const SizedBox(height: 10),
                const _HabitRow(
                  icon: Icons.directions_run_rounded,
                  color: SK.primary,
                  label: 'Olahraga 30 menit',
                  done: true,
                ),
                const SizedBox(height: 10),
                const _HabitRow(
                  icon: Icons.bedtime_rounded,
                  color: Color(0xFFF5A524),
                  label: 'Tidur 8 jam',
                  done: false,
                ),
              ],
            ),
          ),
        ),
        // Badge centang
        Positioned(
          top: 8,
          right: 18,
          child: _Float(
            anim: anim,
            phase: 0.4,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: SK.gradient,
                boxShadow: SK.pillShadow,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
        // Tanaman
        Positioned(
          bottom: 10,
          right: 10,
          child: _Float(
            anim: anim,
            phase: 0.7,
            amplitude: 3,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.eco_rounded, color: Colors.green, size: 52),
                Container(
                  width: 34,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 6,
          bottom: 36,
          child: _Float(
            anim: anim,
            phase: 0.2,
            child: const _Chip(
              icon: Icons.favorite_rounded,
              color: Colors.redAccent,
            ),
          ),
        ),
      ],
    );
  }
}

class _HabitRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final bool done;
  const _HabitRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: SK.wash.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: SK.navy,
              ),
            ),
          ),
          Icon(
            done ? Icons.check_circle_rounded : Icons.circle_outlined,
            size: 20,
            color: done ? SK.primary : SK.outline,
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// Ilustrasi 3: Gunung + progres
// ============================================================================

class _GoalIllustration extends StatelessWidget {
  final Animation<double> anim;
  const _GoalIllustration({required this.anim});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        const _Blob(size: 290),
        // Matahari
        Positioned(
          top: 30,
          left: 22,
          child: _Float(
            anim: anim,
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFFFE08A),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFFD34D).withValues(alpha: 0.5),
                    blurRadius: 24,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: 18,
          right: 10,
          child: _Float(
            anim: anim,
            phase: 0.5,
            child: Icon(
              Icons.cloud_rounded,
              size: 46,
              color: Colors.white.withValues(alpha: 0.95),
            ),
          ),
        ),
        // Gunung
        const Positioned(
          top: 24,
          child: SizedBox(
            width: 300,
            height: 230,
            child: CustomPaint(painter: _MountainPainter()),
          ),
        ),
        // Kartu progres
        Positioned(
          bottom: 14,
          child: _Float(
            anim: anim,
            amplitude: 3,
            child: Container(
              width: 210,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: SK.primary.withValues(alpha: 0.20),
                    blurRadius: 26,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Progres Mingguan',
                    style: TextStyle(
                      fontSize: 11,
                      color: SK.muted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '75%',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: SK.navy,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 0.75),
                      duration: const Duration(milliseconds: 1400),
                      curve: Curves.easeOutCubic,
                      builder: (context, v, _) => LinearProgressIndicator(
                        value: v,
                        minHeight: 7,
                        backgroundColor: SK.outline,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          SK.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Kerja bagus! 🎉',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SK.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MountainPainter extends CustomPainter {
  const _MountainPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 300;
    final sy = size.height / 230;
    canvas.scale(sx, sy);

    // Gunung belakang
    final back = Path()
      ..moveTo(0, 230)
      ..lineTo(82, 120)
      ..lineTo(180, 230)
      ..close();
    canvas.drawPath(back, Paint()..color = SK.primary.withValues(alpha: 0.35));

    // Gunung utama
    final main = Path()
      ..moveTo(50, 230)
      ..lineTo(160, 40)
      ..lineTo(275, 230)
      ..close();
    canvas.drawPath(
      main,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [SK.primary, SK.primary.withValues(alpha: 0.65)],
        ).createShader(const Rect.fromLTWH(50, 40, 225, 190)),
    );

    // Salju
    final snow = Path()
      ..moveTo(160, 40)
      ..lineTo(137, 84)
      ..lineTo(150, 77)
      ..lineTo(161, 92)
      ..lineTo(172, 76)
      ..lineTo(183, 84)
      ..close();
    canvas.drawPath(snow, Paint()..color = Colors.white);

    // Jalan berkelok
    final road = Path()
      ..moveTo(150, 230)
      ..cubicTo(210, 200, 110, 170, 165, 130)
      ..cubicTo(190, 112, 150, 100, 160, 84);
    canvas.drawPath(
      road,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..color = Colors.white.withValues(alpha: 0.9),
    );

    // Bendera
    canvas.drawLine(
      const Offset(160, 40),
      const Offset(160, 12),
      Paint()
        ..color = SK.navy
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round,
    );
    final flag = Path()
      ..moveTo(160, 12)
      ..lineTo(184, 20)
      ..lineTo(160, 28)
      ..close();
    canvas.drawPath(flag, Paint()..color = Colors.redAccent);
  }

  @override
  bool shouldRepaint(covariant _MountainPainter old) => false;
}

// ============================================================================
// Tombol
// ============================================================================

class _NextButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  const _NextButton({required this.label, required this.onPressed});

  @override
  State<_NextButton> createState() => _NextButtonState();
}

class _NextButtonState extends State<_NextButton> {
  bool _pressed = false;

  void _set(bool v) {
    if (_pressed != v) setState(() => _pressed = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 56,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: SK.gradient,
            borderRadius: BorderRadius.circular(999),
            boxShadow: SK.pillShadow,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: widget.onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      widget.label,
                      key: ValueKey(widget.label),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
