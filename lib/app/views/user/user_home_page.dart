import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/sehatku_ui.dart';

/// Halaman Placeholder Dashboard User SehatKu.
class UserHomePage extends StatelessWidget {
  const UserHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return SkPage(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info & Logout
            Row(
              children: [
                const Text(
                  'Dashboard User SehatKu',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SK.navy,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Keluar / Logout',
                  onPressed: auth.logout,
                  icon: const Icon(Icons.logout, color: SK.navy),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Card Profil User Placeholder
            Obx(() => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white),
                    boxShadow: SK.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Selamat Datang di SehatKu, ${auth.userName.value ?? ''}! 👋',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: SK.navy,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text('Nama: ${auth.userName.value ?? '-'}',
                          style: const TextStyle(fontSize: 14, color: SK.navy)),
                      const SizedBox(height: 4),
                      Text('Email: ${auth.userEmail.value ?? '-'}',
                          style: const TextStyle(fontSize: 14, color: SK.navy)),
                      const SizedBox(height: 4),
                      Text('Usia: ${auth.userUsia.value != null ? "${auth.userUsia.value} tahun" : "-"}',
                          style: const TextStyle(fontSize: 14, color: SK.navy)),
                      const SizedBox(height: 4),
                      Text('Role: ${auth.role.value}',
                          style: const TextStyle(fontSize: 14, color: SK.navy)),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Text('Status: ',
                              style: TextStyle(fontSize: 14, color: SK.navy)),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: SK.success.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              auth.status.value,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: SK.success,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                )),

            const Spacer(),

            Center(
              child: SizedBox(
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
            ),
          ],
        ),
      ),
    );
  }
}
