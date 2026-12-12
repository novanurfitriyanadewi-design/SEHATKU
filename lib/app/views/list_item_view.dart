import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../theme/app_colors.dart';

class ListItemView extends StatelessWidget {
  const ListItemView({super.key});

  @override
  Widget build(BuildContext context) {
    final activities = [
      (
        'Lari',
        'Aktivitas kardio untuk menjaga kebugaran tubuh.',
        Icons.directions_run,
      ),
      (
        'Jalan Kaki',
        'Aktivitas ringan untuk menjaga kesehatan tubuh.',
        Icons.directions_walk,
      ),
      ('Bersepeda', 'Melatih stamina dan otot kaki.', Icons.directions_bike),
      ('Yoga', 'Latihan kelenturan dan pernapasan.', Icons.self_improvement),
      ('Tidur', 'Catat dan pantau kebiasaan tidur harian.', Icons.bedtime),
      ('Minum Air', 'Pantau kebiasaan minum air putih.', Icons.water_drop),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Daftar Kegiatan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(18),
        itemCount: activities.length,
        itemBuilder: (context, index) {
          final item = activities[index];
          return Card(
            elevation: 1,
            margin: const EdgeInsets.only(bottom: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(19),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 9,
              ),
              leading: CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Icon(item.$3, color: AppColors.primary),
              ),
              title: Text(
                item.$1,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(item.$2),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Get.toNamed(AppRoutes.detail, arguments: item.$1),
            ),
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 1,
        onDestinationSelected: (index) {
          if (index == 0) Get.offNamed(AppRoutes.home);
          if (index == 2) Get.toNamed(AppRoutes.detail, arguments: 'Riwayat');
          if (index == 3) Get.toNamed(AppRoutes.settings);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            label: 'Beranda',
          ),
          NavigationDestination(icon: Icon(Icons.checklist), label: 'Kegiatan'),
          NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat'),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
