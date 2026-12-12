import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class HomeView extends StatelessWidget {
  const HomeView({super.key});

  void _openDetail(String name) {
    Get.toNamed(AppRoutes.detail, arguments: name);
  }

  Widget _trackerCard({
    required BuildContext context,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required double progress,
    required Color color,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: 158,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.035),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.13),
                child: Icon(icon, color: color),
              ),
              const SizedBox(height: 13),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(value, style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: color)),
              Text(subtitle, style: const TextStyle(fontSize: 11, color: AppColors.secondary)),
              const Spacer(),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  color: color,
                  backgroundColor: color.withValues(alpha: 0.12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activities = [
      ('Lari', 'Aktivitas kardio untuk kebugaran tubuh.', Icons.directions_run),
      ('Jalan Kaki', 'Aktivitas ringan setiap hari.', Icons.directions_walk),
      ('Bersepeda', 'Latih stamina dan otot kaki.', Icons.directions_bike),
      ('Yoga', 'Latih kelenturan dan pernapasan.', Icons.self_improvement),
      ('Tidur', 'Catat kebiasaan tidur harian.', Icons.bedtime),
      ('Minum Air', 'Pantau konsumsi air putih.', Icons.water_drop),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('SehatKu', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Daftar Catatan',
            onPressed: () => Get.toNamed(AppRoutes.catatan),
            icon: const Icon(Icons.note_alt_outlined),
          ),
          IconButton(
            onPressed: () => Get.toNamed(AppRoutes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Halo, Selamat Datang! 👋', style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold)),
            const SizedBox(height: 7),
            const Text('Sudah siap menjalani hari yang lebih sehat?', style: TextStyle(color: AppColors.secondary)),
            const SizedBox(height: 24),
            const Text('Ringkasan Kesehatan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 13),
            SizedBox(
              height: 205,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _trackerCard(
                    context: context, title: 'Minum Air', value: '0 / 2 L',
                    subtitle: 'Target harian', icon: Icons.water_drop,
                    progress: 0, color: AppColors.primary,
                    onTap: () => _openDetail('Minum Air'),
                  ),
                  const SizedBox(width: 12),
                  _trackerCard(
                    context: context, title: 'Olahraga', value: '0 Menit',
                    subtitle: 'Target harian', icon: Icons.fitness_center,
                    progress: 0, color: Colors.orange,
                    onTap: () => _openDetail('Lari'),
                  ),
                  const SizedBox(width: 12),
                  _trackerCard(
                    context: context, title: 'Tidur', value: 'Belum ada',
                    subtitle: 'Catat tidurmu', icon: Icons.bedtime,
                    progress: 0, color: Colors.deepPurple,
                    onTap: () => _openDetail('Tidur'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 25),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Aktivitas Sehat', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton(
                  onPressed: () => Get.toNamed(AppRoutes.activities),
                  child: const Text('Lihat Semua'),
                ),
              ],
            ),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: activities.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.55,
              ),
              itemBuilder: (context, index) {
                final item = activities[index];
                return InkWell(
                  onTap: () => _openDetail(item.$1),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Icon(item.$3, color: AppColors.primary, size: 27),
                        const SizedBox(width: 9),
                        Expanded(child: Text(item.$1, style: const TextStyle(fontWeight: FontWeight.bold))),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 24),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.primary, AppColors.lightBlue]),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.medical_services_outlined, color: Colors.white, size: 34),
                  const SizedBox(height: 10),
                  const Text('Butuh Saran Kesehatan?', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  const Text('Atur jadwal konsultasi sederhana bersama SehatKu.', style: TextStyle(color: Colors.white)),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => _showBooking(context),
                    child: const Text('Booking Konsultasi'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        onDestinationSelected: (index) {
          if (index == 1) Get.toNamed(AppRoutes.activities);
          if (index == 2) Get.toNamed(AppRoutes.detail, arguments: 'Riwayat');
          if (index == 3) Get.toNamed(AppRoutes.settings);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Kegiatan'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(icon: Icon(Icons.settings_outlined), label: 'Pengaturan'),
        ],
      ),
    );
  }

  void _showBooking(BuildContext context) {
    final name = TextEditingController();
    final topic = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Booking Konsultasi', style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama pengguna', border: OutlineInputBorder())),
              const SizedBox(height: 12),
              TextField(controller: topic, decoration: const InputDecoration(labelText: 'Topik konsultasi', border: OutlineInputBorder())),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (name.text.trim().isEmpty || topic.text.trim().isEmpty) {
                      Get.snackbar('Perhatian', 'Lengkapi nama dan topik konsultasi.');
                      return;
                    }
                    Navigator.pop(sheetContext);
                    Get.snackbar('Berhasil', 'Permintaan booking berhasil dicatat sebagai contoh.');
                    name.dispose();
                    topic.dispose();
                  },
                  child: const Text('Konfirmasi Booking'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
