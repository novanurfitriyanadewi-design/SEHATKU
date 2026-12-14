import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';

/// Gerbang Login SehatKu — Halaman pilihan Masuk, Daftar, atau Nanti Saja.
class LoginGateView extends StatelessWidget {
  const LoginGateView({super.key});

  @override
  Widget build(BuildContext context) {
    return SkPage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SkBackButton(),
            const SizedBox(height: 24),

            // Logo & Sambutan
            Center(
              child: Container(
                width: 90,
                height: 90,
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
                    size: 44,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Siap Memulai Langkah Sehatmu?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: SK.navy,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),

            const Text(
              'Pilih opsi di bawah ini untuk melanjutkan ke aplikasi SehatKu.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: SK.muted,
                height: 1.4,
              ),
            ),
            const Spacer(),

            // Opsi 1: Masuk
            _ChoiceCard(
              title: 'Masuk ke Akun',
              subtitle: 'Sudah memiliki akun SehatKu? Masuk di sini.',
              icon: Icons.login_rounded,
              gradient: SK.gradient,
              onTap: () => Get.toNamed(AppRoutes.login),
            ),
            const SizedBox(height: 12),

            // Opsi 2: Daftar Akun Baru
            _ChoiceCard(
              title: 'Daftar Akun Baru',
              subtitle: 'Buat akun Pengguna atau Tenaga Kesehatan baru.',
              icon: Icons.person_add_outlined,
              gradient: const LinearGradient(
                colors: [Color(0xFF0D9488), Color(0xFF14B8A6)],
              ),
              onTap: () => Get.toNamed(AppRoutes.rolePicker),
            ),
            const SizedBox(height: 12),

            // Opsi 3: Nanti Saja / Jelajahi
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: 0.8),
                side: const BorderSide(color: Colors.white),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(52),
              ),
              onPressed: () => Get.offAllNamed(AppRoutes.userHome),
              icon: const Icon(Icons.explore_outlined, color: SK.navy, size: 20),
              label: const Text(
                'Nanti Saja (Jelajahi)',
                style: TextStyle(
                  color: SK.navy,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _ChoiceCard({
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
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white),
            boxShadow: SK.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: gradient,
                ),
                child: Icon(icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SK.navy,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: SK.muted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: SK.muted),
            ],
          ),
        ),
      ),
    );
  }
}
