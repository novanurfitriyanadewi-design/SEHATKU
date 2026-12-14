import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/sehatku_ui.dart';

/// Halaman Menunggu Persetujuan Admin untuk Dokter Pending.
class DokterPendingPage extends StatelessWidget {
  const DokterPendingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return SkPage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: SkDokterBadge(),
            ),
            const SizedBox(height: 20),

            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SK.primaryContainer,
                boxShadow: SK.cardShadow,
              ),
              child: const Icon(Icons.hourglass_top,
                  size: 40, color: SK.primary),
            ),
            const SizedBox(height: 16),

            const Text(
              'Pendaftaran Dokter',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: SK.navy,
                letterSpacing: -0.25,
              ),
            ),
            const SizedBox(height: 8),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Pendaftaran Anda sedang menunggu persetujuan Admin. Setelah diverifikasi, akun Anda akan aktif otomatis.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: SK.muted),
              ),
            ),
            const SizedBox(height: 20),

            // Card Detail Dokter Pending
            Obx(() => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white),
                    boxShadow: SK.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nama Dokter: ${auth.userName.value ?? '-'}',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: SK.navy)),
                      const SizedBox(height: 6),
                      Text('Email: ${auth.userEmail.value ?? '-'}',
                          style: const TextStyle(
                              fontSize: 13, color: SK.navy)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Text('Status: ',
                              style: TextStyle(
                                  fontSize: 13, color: SK.navy)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.orange.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              auth.status.value,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Colors.orange.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )),

            const Spacer(),

            Obx(() => SkGradientButton(
                  label: 'Cek Status Persetujuan',
                  loading: auth.isLoading.value,
                  onPressed: auth.checkDokterStatus,
                )),
            const SizedBox(height: 8),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white.withValues(alpha: 0.8),
                  side: const BorderSide(color: Colors.white),
                  shape: const StadiumBorder(),
                ),
                onPressed: auth.logout,
                icon: const Icon(Icons.logout, color: SK.navy),
                label: const Text('Keluar / Logout',
                    style: TextStyle(
                        color: SK.navy,
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
