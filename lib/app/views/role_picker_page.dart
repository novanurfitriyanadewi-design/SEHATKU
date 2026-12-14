import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';

/// Halaman pilihan pendaftaran: Pengguna (Umum) vs Tenaga Kesehatan (Dokter).
class RolePickerPage extends StatelessWidget {
  const RolePickerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SkPage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SkBackButton(),
            const SizedBox(height: 20),
            const Text(
              'Pendaftaran Akun',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SK.primary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih Peran Akun',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: SK.navy,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pilih jenis akun sesuai kebutuhanmu di Sehatku.',
              style: TextStyle(fontSize: 14, color: SK.muted),
            ),
            const SizedBox(height: 32),

            // Opsi 1: Pengguna / Pasien
            _RoleCard(
              title: 'Pengguna / Pasien',
              subtitle:
                  'Catat kebiasaan minum air, olahraga, dan pola tidur harianmu.',
              icon: Icons.person_outline,
              gradient: SK.gradient,
              onTap: () => Get.toNamed(AppRoutes.register),
            ),

            const SizedBox(height: 16),

            // Opsi 2: Tenaga Kesehatan / Dokter
            _RoleCard(
              title: 'Tenaga Kesehatan / Dokter',
              subtitle:
                  'Daftarkan diri dengan STR untuk memberikan konsultasi kesehatan.',
              icon: Icons.medical_services_outlined,
              gradient: const LinearGradient(
                colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
              ),
              onTap: () => Get.toNamed(AppRoutes.registerDokter),
            ),

            const Spacer(),

            Center(
              child: TextButton(
                onPressed: () => Get.offAllNamed(AppRoutes.login),
                child: const Text.rich(
                  TextSpan(
                    text: 'Sudah punya akun? ',
                    style: TextStyle(color: SK.muted, fontSize: 12),
                    children: [
                      TextSpan(
                        text: 'Masuk',
                        style: TextStyle(color: SK.primary),
                      ),
                    ],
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

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white),
            boxShadow: SK.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gradient,
                ),
                child: Icon(icon, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: SK.navy,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: SK.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: SK.muted),
            ],
          ),
        ),
      ),
    );
  }
}
