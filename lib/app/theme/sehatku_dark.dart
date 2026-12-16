import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet SehatKu yang otomatis mengikuti mode terang/gelap.
/// Pakai: final p = Pal.of(context);
class Pal {
  final bool dark;
  const Pal._(this.dark);

  factory Pal.of(BuildContext context) =>
      Pal._(Theme.of(context).brightness == Brightness.dark);

  static const brandA = Color(0xFF1F5BC0);
  static const brandB = Color(0xFF2B6ED8);
  static const brandC = Color(0xFF5FA0F0);
  static const ok = Color(0xFF15803D);
  static const warn = Color(0xFFB45309);
  static const danger = Color(0xFFE5484D);
  static const gradient = [brandA, brandB];

  Color get bgTop => dark ? const Color(0xFF0A1322) : const Color(0xFFDCE8FA);
  Color get bgBottom =>
      dark ? const Color(0xFF0F1A2D) : const Color(0xFFEEF1F6);
  Color get surface => dark ? const Color(0xFF17233A) : Colors.white;
  Color get solid => surface;
  Color get soft => dark ? const Color(0xFF223250) : const Color(0xFFE3ECFB);
  Color get border => dark ? const Color(0xFF263754) : Colors.white;
  Color get text => dark ? const Color(0xFFE8EEF9) : const Color(0xFF1A2233);
  Color get muted => dark ? const Color(0xFF9BAAC4) : const Color(0xFF5A6578);
  Color get accent => dark ? const Color(0xFF7DB2FF) : brandA;
  Color get track => dark ? const Color(0xFF2A3A57) : const Color(0xFFDCE2EC);

  List<BoxShadow> get shadow => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x141A2233),
            blurRadius: 24,
            offset: Offset(0, 10),
          ),
        ];

  BoxDecoration card({double r = 24}) => BoxDecoration(
    color: surface,
    borderRadius: BorderRadius.circular(r),
    border: Border.all(color: border),
    boxShadow: shadow,
  );

  TextStyle t(
    double size, {
    FontWeight w = FontWeight.w500,
    Color? color,
    double? ls,
    double? h,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: w,
    color: color ?? text,
    letterSpacing: ls,
    height: h,
  );
}

/// Pengganti SkPage: background gradasi biru lembut / navy gelap + SafeArea atas.
class SkBackdrop extends StatelessWidget {
  final Widget child;
  const SkBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [p.bgTop, p.bgBottom, p.bgBottom],
            stops: const [0, 0.45, 1],
          ),
        ),
        child: SafeArea(bottom: false, child: child),
      ),
    );
  }
}

class SkRoundButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;
  const SkRoundButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: p.surface,
          shape: BoxShape.circle,
          border: Border.all(color: p.border),
          boxShadow: p.shadow,
        ),
        child: Icon(icon, size: 22, color: color ?? p.text),
      ),
    );
  }
}

class SkAvatar extends StatelessWidget {
  final String foto;
  final String nama;
  final double size;
  final bool circle;
  const SkAvatar({
    super.key,
    required this.foto,
    required this.nama,
    this.size = 56,
    this.circle = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final r = circle ? size / 2 : size * 0.3;
    final huruf = nama.trim().isNotEmpty ? nama.trim()[0].toUpperCase() : '?';
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        gradient: const LinearGradient(
          colors: [Pal.brandA, Pal.brandC],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(
        huruf,
        style: p.t(size * 0.4, w: FontWeight.w800, color: Colors.white),
      ),
    );
    if (foto.isEmpty) return fallback;
    final bytes = _decodeDataUri(foto);
    if (bytes != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(r),
        child: Image.memory(
          bytes,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback,
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(r),
      child: Image.network(
        foto,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  static Uint8List? _decodeDataUri(String uri) {
    if (!uri.startsWith('data:image')) return null;
    final idx = uri.indexOf('base64,');
    if (idx == -1) return null;
    try {
      return base64Decode(uri.substring(idx + 7));
    } catch (_) {
      return null;
    }
  }
}

class SkPrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final IconData? icon;
  const SkPrimaryButton({
    super.key,
    required this.label,
    required this.onTap,
    this.loading = false,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final enabled = onTap != null && !loading;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: onTap == null
              ? null
              : const LinearGradient(colors: Pal.gradient),
          color: onTap == null ? p.track : null,
          borderRadius: BorderRadius.circular(30),
          boxShadow: onTap == null
              ? null
              : [
                  BoxShadow(
                    color: Pal.brandA.withValues(alpha: 0.35),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: Colors.white),
                      const SizedBox(width: 8),
                    ],
                    Text(
                      label,
                      style: p.t(
                        14,
                        w: FontWeight.w800,
                        color: onTap == null ? p.muted : Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
