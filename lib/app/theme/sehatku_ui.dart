import 'package:flutter/material.dart';

/// Design token Sehatku (diambil dari config Tailwind di Stitch).
class SK {
  static const blueStart = Color(0xFF1F5BC0);
  static const blueEnd = Color(0xFF2B6ED8);
  static const canvas = Color(0xFFEEF1F6);
  static const wash = Color(0xFFDCE8FA);
  static const navy = Color(0xFF1A2233);
  static const muted = Color(0xFF4F5B6E);
  static const primary = Color(0xFF005AB5);
  static const primaryContainer = Color(0xFFD7E3FF);
  static const onPrimaryContainer = Color(0xFF001B3E);
  static const outline = Color(0xFFD0D7E3);
  static const success = Color(0xFF15803D);

  static const gradient = LinearGradient(colors: [blueStart, blueEnd]);

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: navy.withValues(alpha: 0.08),
          blurRadius: 32,
          offset: const Offset(0, 12),
          spreadRadius: -8,
        ),
      ];

  static List<BoxShadow> get pillShadow => [
        BoxShadow(
          color: blueStart.withValues(alpha: 0.40),
          blurRadius: 24,
          offset: const Offset(0, 10),
          spreadRadius: -6,
        ),
      ];

  /// Dekorasi input bentuk pill seperti di desain.
  static InputDecoration inputDecoration(String hint, {Widget? suffix}) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: muted, fontSize: 14),
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.9),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      suffixIcon: suffix,
      enabledBorder: border(outline),
      focusedBorder: border(primary),
      errorBorder: border(Colors.red.shade400),
      focusedErrorBorder: border(Colors.red.shade400),
    );
  }
}

/// Background gradient + SafeArea untuk semua halaman auth.
class SkPage extends StatelessWidget {
  final Widget child;
  const SkPage({super.key, required this.child});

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
            colors: [SK.wash, SK.canvas, SK.canvas],
          ),
        ),
        child: SafeArea(child: child),
      ),
    );
  }
}

class SkBackButton extends StatelessWidget {
  final VoidCallback? onTap;
  const SkBackButton({super.key, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap ?? () => Navigator.of(context).maybePop(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.85),
          boxShadow: SK.cardShadow,
        ),
        child: const Icon(Icons.arrow_back, color: SK.navy, size: 22),
      ),
    );
  }
}

/// Badge kecil "Halaman Dokter".
class SkDokterBadge extends StatelessWidget {
  const SkDokterBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: SK.primaryContainer,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.medical_services_outlined,
              size: 15, color: SK.onPrimaryContainer),
          SizedBox(width: 4),
          Text('Halaman Dokter',
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SK.onPrimaryContainer)),
        ],
      ),
    );
  }
}

class SkGradientButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  const SkGradientButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final disabled = onPressed == null || loading;
    return Container(
      height: 52,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: disabled ? null : SK.gradient,
        color: disabled ? SK.muted.withValues(alpha: 0.3) : null,
        borderRadius: BorderRadius.circular(999),
        boxShadow: disabled ? null : SK.pillShadow,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: EdgeInsets.zero,
        ),
        onPressed: disabled ? null : onPressed,
        child: Center(
          child: loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
        ),
      ),
    );
  }
}

/// Label di atas + TextFormField pill.
class SkField extends StatelessWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final String? Function(String?)? validator;
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;

  const SkField({
    super.key,
    required this.label,
    required this.hint,
    required this.controller,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.validator,
    this.suffix,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SK.navy,
            ),
          ),
        ),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          onFieldSubmitted: onSubmitted,
          style: const TextStyle(fontSize: 14, color: SK.navy),
          decoration: SK.inputDecoration(hint, suffix: suffix).copyWith(
            labelText: label,
          ),
        ),
      ],
    );
  }
}
