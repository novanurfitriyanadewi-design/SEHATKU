import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import 'healthy_avatar.dart';

// Supaya onboarding_view.dart yang import HealthyAvatar dari sini tetap jalan.
export 'healthy_avatar.dart' show HealthyAvatar;

/// Splash SehatKu: animasi bertahap ~4,8 detik, lalu pindah halaman.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with TickerProviderStateMixin {
  // ===== PENGATURAN DURASI =====
  static const _introDuration = Duration(milliseconds: 4200);
  static const _navigateAfter = Duration(milliseconds: 4800);
  // =============================

  late final AnimationController _intro; // sekali jalan
  late final AnimationController _loop; // berulang (glow, ripple, melayang)

  late final Animation<double> _avatarScale;
  late final Animation<double> _avatarFade;
  late final Animation<double> _glow;
  late final Animation<double> _title;
  late final Animation<double> _tagline;
  late final Animation<double> _bubble;
  late final Animation<double> _bottom;

  Timer? _timer;

  Animation<double> _iv(double b, double e, [Curve c = Curves.easeOutCubic]) {
    return CurvedAnimation(parent: _intro, curve: Interval(b, e, curve: c));
  }

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(vsync: this, duration: _introDuration)
      ..forward();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _avatarFade = _iv(0.0, 0.15, Curves.easeIn);
    _avatarScale = _iv(0.0, 0.30, Curves.elasticOut);
    _glow = _iv(0.20, 0.50);
    _title = _iv(0.42, 0.65);
    _tagline = _iv(0.52, 0.75);
    _bubble = _iv(0.68, 0.85, Curves.easeOutBack);
    _bottom = _iv(0.75, 1.0, Curves.easeIn);

    _timer = Timer(_navigateAfter, _checkInitialRoute);
  }

  void _checkInitialRoute() {
    if (!mounted) return;
    final auth = Get.find<AuthController>();
    if (auth.isLoggedIn.value) {
      Get.offAllNamed(auth.homeRoute);
    } else {
      Get.offAllNamed(AppRoutes.getStarted);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Widget _reveal({
    required Animation<double> animation,
    required Widget child,
    double dy = 22,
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
      backgroundColor: SK.canvas,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFDCEBFF), SK.wash, SK.canvas],
            stops: [0.0, 0.5, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Blob dekoratif yang bergerak pelan
            AnimatedBuilder(
              animation: _loop,
              builder: (context, _) {
                final s = math.sin(_loop.value * 2 * math.pi) * 14;
                return Stack(
                  children: [
                    Positioned(
                      top: -70 + s,
                      left: -70,
                      child: const _Orb(color: Color(0xFF5FA0F0), size: 280),
                    ),
                    Positioned(
                      bottom: 60 - s,
                      right: -90,
                      child: const _Orb(color: Color(0xFF2DD4BF), size: 260),
                    ),
                  ],
                );
              },
            ),

            SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Bubble sapaan
                            AnimatedBuilder(
                              animation: _bubble,
                              builder: (context, child) => Opacity(
                                opacity: _bubble.value.clamp(0.0, 1.0),
                                child: Transform.scale(
                                  scale: 0.6 + 0.4 * _bubble.value,
                                  child: child,
                                ),
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 18, vertical: 9),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: SK.cardShadow,
                                ),
                                child: const Text(
                                  'Hai! Yuk hidup sehat 👋',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: SK.navy,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),

                            // Avatar + glow
                            FadeTransition(
                              opacity: _avatarFade,
                              child: ScaleTransition(
                                scale: _avatarScale,
                                child: GlowAvatarStage(
                                  loop: _loop,
                                  appear: _glow,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Judul
                            _reveal(
                              animation: _title,
                              child: const Text(
                                'SehatKu',
                                style: TextStyle(
                                  fontSize: 34,
                                  fontWeight: FontWeight.w900,
                                  color: SK.navy,
                                  letterSpacing: -0.6,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            _reveal(
                              animation: _tagline,
                              dy: 14,
                              child: const Text(
                                'Langkah Kecil untuk Hidup Sehat',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: SK.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Progress + versi
                  FadeTransition(
                    opacity: _bottom,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 150,
                            child: AnimatedBuilder(
                              animation: _intro,
                              builder: (context, _) => ClipRRect(
                                borderRadius: BorderRadius.circular(99),
                                child: LinearProgressIndicator(
                                  value: _intro.value,
                                  minHeight: 5,
                                  backgroundColor: SK.outline,
                                  valueColor:
                                  const AlwaysStoppedAnimation<Color>(
                                      SK.primary),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'v1.0.0',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: SK.muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final Color color;
  final double size;
  const _Orb({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withValues(alpha: 0.28),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.7],
          ),
        ),
      ),
    );
  }
}