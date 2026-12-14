import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';

/// Halaman Get Started SehatKu — Halaman sambutan pertama sebelum pengguna masuk/daftar.
class GetStartedView extends StatefulWidget {
  const GetStartedView({super.key});

  @override
  State<GetStartedView> createState() => _GetStartedViewState();
}

class _GetStartedViewState extends State<GetStartedView>
    with TickerProviderStateMixin {
  late final AnimationController _logoController;
  late final AnimationController _sheetController;

  late final Animation<double> _logoFade;
  late final Animation<double> _logoScale;
  late final Animation<Offset> _sheetSlide;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _sheetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _logoFade = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeIn,
    );

    _logoScale = CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeOutBack,
    );

    _sheetSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _sheetController,
      curve: Curves.easeOutCubic,
    ));

    _logoController.forward().then((_) {
      if (mounted) _sheetController.forward();
    });
  }

  @override
  void dispose() {
    _logoController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);

    return Scaffold(
      backgroundColor: SK.canvas,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFDCEBFF),
              SK.wash,
              SK.canvas,
            ],
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: Stack(
          children: [
            // Ambient Orbs di Latar Belakang
            Positioned(
              top: -60,
              left: -60,
              child: _Orb(
                color: const Color(0xFF5FA0F0),
                alpha: 0.30,
                size: 260,
              ),
            ),
            Positioned(
              top: 180,
              right: -80,
              child: _Orb(
                color: const Color(0xFF2DD4BF),
                alpha: 0.20,
                size: 240,
              ),
            ),

            // Logo & Header di Bagian Atas
            SafeArea(
              child: Align(
                alignment: Alignment.topCenter,
                child: Padding(
                  padding: const EdgeInsets.only(top: 40),
                  child: FadeTransition(
                    opacity: _logoFade,
                    child: ScaleTransition(
                      scale: _logoScale,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 100,
                            height: 100,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: SK.cardShadow,
                            ),
                            child: Image.asset(
                              'assets/logo.jpeg',
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) => const Icon(
                                Icons.favorite,
                                color: SK.primary,
                                size: 48,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white),
                            ),
                            child: const Text(
                              'SehatKu App',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: SK.primary,
                                letterSpacing: 0.5,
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

            // Bottom Sheet Putih Melengkung di Bagian Bawah
            Align(
              alignment: Alignment.bottomCenter,
              child: SlideTransition(
                position: _sheetSlide,
                child: Container(
                  width: double.infinity,
                  constraints: BoxConstraints(
                    maxHeight: mediaQuery.size.height * 0.52,
                  ),
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(36),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: SK.navy.withValues(alpha: 0.12),
                        blurRadius: 40,
                        offset: const Offset(0, -10),
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Garis Kecil Indikator Bottom Sheet
                        Center(
                          child: Container(
                            width: 44,
                            height: 5,
                            decoration: BoxDecoration(
                              color: SK.outline,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Judul
                        const Text(
                          'Hidup Sehat Dimulai dari Kebiasaan Kecil',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: SK.navy,
                            height: 1.25,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Deskripsi
                        const Text(
                          'Catat air minum dan olahraga harianmu. Pantau progres setiap minggu. Konsultasi dengan ahli kapan saja.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w400,
                            color: SK.muted,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Tombol Utama "Mulai Sekarang" dengan Ikon Panah
                        _GetStartedButton(
                          label: 'Mulai Sekarang',
                          onPressed: () {
                            Get.toNamed(AppRoutes.onboarding);
                          },
                        ),
                        const SizedBox(height: 14),

                        // Tautan ke Halaman Login
                        Center(
                          child: TextButton(
                            onPressed: () {
                              Get.toNamed(AppRoutes.login);
                            },
                            child: const Text.rich(
                              TextSpan(
                                text: 'Sudah punya akun? ',
                                style: TextStyle(
                                  color: SK.muted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                                children: [
                                  TextSpan(
                                    text: 'Masuk',
                                    style: TextStyle(
                                      color: SK.primary,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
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
          ],
        ),
      ),
    );
  }
}

/// Tombol Gradasi "Mulai Sekarang" dengan Lingkaran Panah di Sisi Kanan.
///
/// ElevatedButton tidak punya onPressedDown / onPressedCancel, jadi efek
/// mengecil saat ditekan dibuat dengan Listener (menangkap sentuhan)
/// dan AnimatedScale (animasi ukuran).
class _GetStartedButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;

  const _GetStartedButton({
    required this.label,
    required this.onPressed,
  });

  @override
  State<_GetStartedButton> createState() => _GetStartedButtonState();
}

class _GetStartedButtonState extends State<_GetStartedButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed != value) {
      setState(() => _pressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: SK.gradient,
            borderRadius: BorderRadius.circular(999),
            boxShadow: SK.pillShadow,
          ),
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
              padding: const EdgeInsets.fromLTRB(28, 4, 6, 4),
            ),
            onPressed: widget.onPressed,
            child: Row(
              children: [
                const Spacer(),
                Text(
                  widget.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    letterSpacing: 0.2,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                  ),
                  child: const Icon(
                    Icons.arrow_forward_rounded,
                    size: 20,
                    color: SK.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final Color color;
  final double alpha;
  final double size;

  const _Orb({
    required this.color,
    required this.alpha,
    required this.size,
  });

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
              color.withValues(alpha: alpha),
              color.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.7],
          ),
        ),
      ),
    );
  }
}