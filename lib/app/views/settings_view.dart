import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../controllers/theme_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = Get.find<ThemeController>();
    final authController = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan', style: TextStyle(fontWeight: FontWeight.bold))),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Obx(() => Row(
              children: [
                const CircleAvatar(
                  radius: 29,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.person, size: 34, color: AppColors.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authController.userName.value ?? 'Pengguna SehatKu',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      Text(
                        authController.userEmail.value ??
                            'Kelola preferensi aplikasi',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            )),
          ),
          const SizedBox(height: 24),
          const Text('Tampilan Aplikasi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          Obx(() => SwitchListTile(
            tileColor: Theme.of(context).cardColor,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
            secondary: const Icon(Icons.dark_mode_outlined, color: AppColors.primary),
            title: const Text('Mode Gelap'),
            subtitle: const Text('Ubah tampilan aplikasi'),
            value: themeController.isDark.value,
            onChanged: themeController.toggleTheme,
          )),
          const SizedBox(height: 22),
          const Text('Target Kesehatan', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          _tile(Icons.water_drop, 'Target Minum Air', '2 Liter per hari'),
          _tile(Icons.fitness_center, 'Target Olahraga', '30 menit per hari'),
          _tile(Icons.bedtime, 'Target Tidur', '8 jam per hari'),
          const SizedBox(height: 22),
          const Text('Notifikasi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          _tile(Icons.notifications_active_outlined, 'Pengingat Minum Air', 'Pengingat kebiasaan minum'),
          _tile(Icons.alarm, 'Pengingat Tidur', 'Pengingat waktu istirahat'),
          _tile(Icons.directions_run, 'Pengingat Olahraga', 'Pengingat aktivitas'),
          const SizedBox(height: 22),
          const Text('Tentang Aplikasi', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 9),
          _tile(Icons.info_outline, 'Tentang SehatKu', 'Pelacak Kebiasaan Sehat'),
          _tile(Icons.privacy_tip_outlined, 'Kebijakan Privasi', 'Informasi privasi pengguna'),
          _tile(Icons.help_outline, 'Bantuan', 'Pusat bantuan SehatKu'),
          const SizedBox(height: 16),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: authController.logout,
              icon: const Icon(Icons.logout),
              label: const Text('Keluar / Logout'),
            ),
          ),
          const SizedBox(height: 20),
          const Center(child: Text('SehatKu v1.0.0', style: TextStyle(color: AppColors.secondary, fontSize: 12))),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 3,
        onDestinationSelected: (index) {
          if (index == 0) Get.offNamed(AppRoutes.home);
          if (index == 1) Get.toNamed(AppRoutes.activities);
          if (index == 2) Get.toNamed(AppRoutes.detail, arguments: 'Riwayat');
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Kegiatan'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.settings), label: 'Pengaturan'),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String title, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Get.snackbar(title, 'Fitur pengaturan ini merupakan rancangan awal.'),
      ),
    );
  }
}
