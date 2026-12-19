import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'sehatku_dark.dart';

/// Latar gradien halus yang mengikuti palet Sehatku (terang / gelap).
/// Warna diturunkan dari warna kartu + warna aksen, jadi selalu serasi
/// dan tidak pernah hitam polos.
class SkLatar extends StatelessWidget {
  final Widget child;
  const SkLatar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final surface = p.card(r: 0).color ?? Colors.white;
    final atas = Color.lerp(surface, p.accent, 0.16)!;
    final bawah = Color.lerp(surface, p.accent, 0.04)!;

    return Container(
      width: double.infinity,
      height: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [atas, bawah],
        ),
      ),
      child: child,
    );
  }
}

/// Header halaman: tombol kembali bulat + judul + subjudul.
class SkHeader extends StatelessWidget {
  final String judul;
  final String? sub;
  final Widget? trailing;
  const SkHeader({super.key, required this.judul, this.sub, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.back(),
          child: Container(
            width: 44,
            height: 44,
            decoration: p.card(r: 22),
            child: Icon(Icons.arrow_back_rounded, color: p.accent),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(judul, style: p.t(22, w: FontWeight.w800, ls: -0.5)),
              if (sub case final s?)
                Text(s, style: p.t(12, color: p.muted)),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}