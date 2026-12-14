import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import 'healthy_avatar.dart';

/// Get Started SehatKu: avatar glow di atas, sheet putih di bawah.
class GetStartedView extends StatefulWidget {
  const GetStartedView({super.key});

  @override
  State<GetStartedView> createState() => _GetStartedViewState();
}

class _GetStartedViewState extends State<GetStartedView>
    with TickerProviderStateMixin {
  late final AnimationController _intro; // sekali jalan
  late final AnimationController _loop; // berulang

  late final Animation<double> _avatarFade;
  late final Animation<double> _avatarScale;
  late final Animation<double> _glow;
  late final Animation<Offset> _sheetSlide;
  late final Animation<double> _title;
  late final Animation<double> _desc;
  late final Animation<double> _chips;
  late final Animation<double> _button;

  Animation<double> _iv(double b, double e, [Curve c = Curves.easeOutCubic]) {
    return CurvedAnimation(parent: _intro, curve: Interval(b, e, curve: c));
  }

  @override
  void initState() {
    super.initState();

    _intro = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..forward();
    _loop = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat();

    _avatarFade = _iv(0.0, 0.2, Curves.easeIn);
    _avatarScale = _iv(0.0, 0.35, Curves.elasticOut);
    _glow = _iv(0.15, 0.45);
    _sheetSlide = Tween<Offset>(
      begin: const Offset(0, 0.4),
      end: Offset.zero,
    ).animate(_iv(0.25, 0.60));
    _title = _iv(0.50, 0.70);
    _desc = _iv(0.58, 0.78);
    _chips = _iv(0.66, 0.88, Curves.easeOutBack);
    _button = _iv(0.78, 1.0, Curves.easeOutBack);
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    super.dispose();
  }

  Widget _reveal({
    required Animation<double> animation,
    required Widget child,
    double dy = 20,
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
    final h = MediaQuery.of(context).size.height;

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
            stops: [0.0, 0.45, 1.0],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -60,
              left: -60,
              child: _Orb(color: Color(0xFF5FA0F0), alpha: 0.30, size: 260),
            ),
            const Positioned(
              top: 180,
              right: -80,
              child: _Orb(color: Color(0xFF2DD4BF), alpha: 0.20, size: 240),
            ),

            Column(
              children: [
                // Ilustrasi avatar
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: FadeTransition(
                          opacity: _avatarFade,
                          child: ScaleTransition(
                            scale: _avatarScale,
                            child: GlowAvatarStage(
                              loop: _loop,
                              appear: _glow,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // Sheet putih
                SlideTransition(
                  position: _sheetSlide,
                  child: FadeTransition(
                    opacity: _iv(0.25, 0.5),
                    child: Container(
                      width: double.infinity,
                      constraints: BoxConstraints(maxHeight: h * 0.55),
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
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
                      child: SafeArea(
                        top: false,
                        child: SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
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
                              const SizedBox(height: 22),

                              _reveal(
                                animation: _title,
                                child: const Text.rich(
                                  TextSpan(
                                    text: 'Hidup Sehat Dimulai dari ',
                                    children: [
                                      TextSpan(
                                        text: 'Kebiasaan Kecil',
                                        style: TextStyle(color: SK.primary),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.w800,
                                    color: SK.navy,
                                    height: 1.25,
                                    letterSpacing: -0.4,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              _reveal(
                                animation: _desc,
                                dy: 14,
                                child: const Text(
                                  'Catat air minum dan olahraga harianmu, pantau progres setiap minggu, dan konsultasi dengan ahli kapan saja.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: SK.muted,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),

                              // Chip keunggulan
                              AnimatedBuilder(
                                animation: _chips,
                                builder: (context, child) => Opacity(
                                  opacity: _chips.value.clamp(0.0, 1.0),
                                  child: Transform.scale(
                                    scale: 0.85 + 0.15 * _chips.value,
                                    child: child,
                                  ),
                                ),
                                child: const Wrap(
                                  alignment: WrapAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _FeatureChip(
                                      icon: Icons.water_drop_rounded,
                                      label: 'Air Minum',
                                      color: Colors.lightBlue,
                                    ),
                                    _FeatureChip(
                                      icon: Icons.directions_run_rounded,
                                      label: 'Olahraga',
                                      color: SK.primary,
                                    ),
                                    _FeatureChip(
                                      icon: Icons.chat_bubble_rounded,
                                      label: 'Konsultasi',
                                      color: Color(0xFF2DD4BF),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              _reveal(
                                animation: _button,
                                dy: 30,
                                child: Column(
                                  children: [
                                    _GetStartedButton(
                                      label: 'Mulai Sekarang',
                                      onPressed: () =>
                                          Get.toNamed(AppRoutes.onboarding),
                                    ),
                                    const SizedBox(height: 10),
                                    TextButton(
                                      onPressed: () =>
                                          Get.toNamed(AppRoutes.login),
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
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _FeatureChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: SK.navy,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol gradasi dengan lingkaran panah, mengecil sedikit saat ditekan.
class _GetStartedButton extends StatefulWidget {
  final String label;
  final VoidCallback onPressed;
  const _GetStartedButton({required this.label, required this.onPressed});

  @override
  State<_GetStartedButton> createState() => _GetStartedButtonState();
}

class _GetStartedButtonState extends State<_GetStartedButton> {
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
  const _Orb({required this.color, required this.alpha, required this.size});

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