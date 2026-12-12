import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';

class DetailView extends StatefulWidget {
  const DetailView({super.key});

  @override
  State<DetailView> createState() => _DetailViewState();
}

class _DetailViewState extends State<DetailView> {
  late final String activity;
  final amountController = TextEditingController();
  final noteController = TextEditingController();
  final List<Map<String, String>> history = [];
  int waterMl = 0;
  int durationMinutes = 0;

  @override
  void initState() {
    super.initState();
    activity = (Get.arguments ?? 'Lari').toString();
  }

  IconData get activityIcon {
    switch (activity) {
      case 'Minum Air':
        return Icons.water_drop;
      case 'Tidur':
        return Icons.bedtime;
      case 'Jalan Kaki':
        return Icons.directions_walk;
      case 'Bersepeda':
        return Icons.directions_bike;
      case 'Yoga':
        return Icons.self_improvement;
      case 'Riwayat':
        return Icons.history;
      default:
        return Icons.directions_run;
    }
  }

  void _save() {
    final value = int.tryParse(amountController.text.trim());
    if (value == null || value <= 0) {
      Get.snackbar('Perhatian', 'Masukkan angka lebih dari nol.');
      return;
    }
    setState(() {
      if (activity == 'Minum Air') {
        waterMl += value;
      } else {
        durationMinutes += value;
      }
      history.insert(0, {
        'value': value.toString(),
        'note': noteController.text.trim(),
        'time': TimeOfDay.now().format(context),
      });
      amountController.clear();
      noteController.clear();
    });
    Get.snackbar('Berhasil', 'Catatan $activity ditambahkan.');
  }

  @override
  void dispose() {
    amountController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWater = activity == 'Minum Air';
    final isHistory = activity == 'Riwayat';

    return Scaffold(
      appBar: AppBar(
        title: Text(isHistory ? 'Riwayat Kegiatan' : 'Detail $activity'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 54,
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              child: Icon(activityIcon, color: AppColors.primary, size: 55),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              activity,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 22),
          if (!isHistory) ...[
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Text(
                    isWater ? 'Total Air Diminum' : 'Total Durasi Tercatat',
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isWater ? '$waterMl ml' : '$durationMinutes menit',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: isWater ? 'Jumlah air (ml)' : 'Durasi (menit)',
                prefixIcon: Icon(activityIcon),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Catatan tambahan (opsional)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 15),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                onPressed: _save,
                child: const Text('Simpan Aktivitas'),
              ),
            ),
          ],
          const SizedBox(height: 25),
          const Text(
            'Riwayat Pencatatan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          if (history.isEmpty)
            const Padding(
              padding: EdgeInsets.all(25),
              child: Column(
                children: [
                  Icon(Icons.history, size: 44, color: AppColors.lightBlue),
                  SizedBox(height: 8),
                  Text(
                    'Belum ada aktivitas tercatat.',
                    style: TextStyle(color: AppColors.secondary),
                  ),
                ],
              ),
            )
          else
            ...history.map(
              (item) => Card(
                child: ListTile(
                  leading: Icon(activityIcon, color: AppColors.primary),
                  title: Text(
                    isWater ? '${item['value']} ml' : '${item['value']} menit',
                  ),
                  subtitle: Text('${item['time']} • ${item['note']}'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
