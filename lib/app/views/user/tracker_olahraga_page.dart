import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/sehatku_ui.dart';
import 'habit_core.dart';
import 'tracker_lari_page.dart';

/// Halaman sendiri untuk tracker Olahraga (mengikuti desain Stitch:
/// pilihan jenis di atas, kartu target, statistik, aktivitas minggu).
class TrackerOlahragaPage extends StatefulWidget {
  const TrackerOlahragaPage({super.key});
  // ... sisanya tetap
  @override
  State<TrackerOlahragaPage> createState() => _TrackerOlahragaPageState();
}

class _TrackerOlahragaPageState extends State<TrackerOlahragaPage> {
  int _jenis = 1; // Lari
  double _durasi = 30;
  bool _saving = false;

  Future<void> _catat() async {
    setState(() => _saving = true);
    await HabitService.catat(
      'olahraga',
      _durasi.round(),
      extra: {'nama': kJenisOlahraga[_jenis].nama},
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return HabitPage(
      title: 'Tracker Olahraga',
      subtitle: 'Gerak sedikit, sehat banyak',
      body: HabitBuilder(builder: (context, vm) => _isi(vm)),
      bottom: AksiButton(
        label: 'Catat Olahraga',
        trailing: '+${_durasi.round()} mnt',
        colors: Habit.cOlahraga,
        loading: _saving,
        onTap: _catat,
      ),
    );
  }

  Widget _isi(HabitVm vm) {
    final jenis = kJenisOlahraga[_jenis];
    final menit = vm.today.olahraga;
    final rata = vm.days.fold<int>(0, (s, d) => s + d.olahraga) /
        vm.days.length;
    final kkalPrediksi = (_durasi * jenis.kkalPerMenit).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Pilihan jenis
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < kJenisOlahraga.length; i++) ...[
                GestureDetector(
                  onTap: () => setState(() => _jenis = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(
                      color: _jenis == i
                          ? Habit.cOlahraga.first
                          : Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: _jenis == i ? null : SK.cardShadow,
                    ),
                    child: Row(
                      children: [
                        Icon(kJenisOlahraga[i].icon,
                            size: 16,
                            color: _jenis == i ? Colors.white : SK.primary),
                        const SizedBox(width: 6),
                        Text(kJenisOlahraga[i].nama,
                            style: hs(12,
                                w: FontWeight.w700,
                                color: _jenis == i ? Colors.white : SK.navy)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Kartu target
        HabitCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 118,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: LinearGradient(
                    colors: [
                      Habit.cOlahraga.last.withValues(alpha: 0.35),
                      Habit.cOlahraga.first.withValues(alpha: 0.55),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      right: -10,
                      bottom: -14,
                      child: Icon(jenis.icon,
                          size: 110,
                          color: Colors.white.withValues(alpha: 0.25)),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Column(
                        key: ValueKey(_jenis),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(jenis.icon,
                                size: 30, color: Habit.cOlahraga.first),
                          ),
                          const SizedBox(height: 6),
                          Text(jenis.nama,
                              style: hs(13,
                                  w: FontWeight.w800, color: Colors.white)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Target hari ini',
                            style: hs(11, color: SK.muted)),
                        const SizedBox(height: 2),
                        Text('$menit / ${vm.tOlahraga} menit',
                            style: hs(22, w: FontWeight.w800, ls: -0.3)),
                        const SizedBox(height: 2),
                        Text(
                          vm.olahragaDone
                              ? 'Target tercapai 🎉'
                              : '${vm.tOlahraga - menit} menit lagi capai target',
                          style: hs(11, color: SK.primary, w: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  HabitRing(
                    progress: vm.olahragaPct,
                    size: 60,
                    stroke: 7,
                    colors: Habit.cOlahraga,
                    child: Text('${(vm.olahragaPct * 100).round()}%',
                        style: hs(12,
                            w: FontWeight.w800, color: Habit.cOlahraga.first)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Lari dengan GPS (Geolocator + Geocoding + Permission Handler + Image Picker)
        GestureDetector(
          onTap: () => Get.to(() => const TrackerLariPage()),
          child: HabitCard(
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: Habit.cOlahraga),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(Icons.gps_fixed_rounded,
                      color: Colors.white, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Rekam Rute Lari (GPS)',
                          style: hs(14, w: FontWeight.w800)),
                      const SizedBox(height: 2),
                      Text(
                        'Lacak jarak, alamat lokasi & foto hasil lari',
                        style: hs(11, color: SK.muted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: SK.primary),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Statistik
        Row(
          children: [
            Expanded(
              child: _stat('Kalori', '${ribuan(vm.kkalHariIni)} kkal',
                  Icons.local_fire_department_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _stat('Sesi', '${vm.sesiOlahragaHariIni}x',
                  Icons.repeat_rounded),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _stat('Rata-rata', '${rata.round()} mnt/hari',
                  Icons.show_chart_rounded),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Durasi
        HabitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Durasi', style: hs(14, w: FontWeight.w800)),
                  Text('${_durasi.round()} menit',
                      style: hs(15,
                          w: FontWeight.w800, color: Habit.cOlahraga.first)),
                ],
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  activeTrackColor: Habit.cOlahraga.first,
                  inactiveTrackColor: const Color(0xFFDCE2EC),
                  thumbColor: Habit.cOlahraga.first,
                  overlayColor: Habit.cOlahraga.first.withValues(alpha: 0.15),
                  trackHeight: 6,
                ),
                child: Slider(
                  value: _durasi,
                  min: 5,
                  max: 120,
                  divisions: 23,
                  onChanged: (v) => setState(() => _durasi = v),
                ),
              ),
              Text('Perkiraan ±$kkalPrediksi kkal terbakar',
                  style: hs(11, color: SK.muted)),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Aktivitas minggu
        HabitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Aktivitas Minggu', style: hs(15, w: FontWeight.w800)),
              const SizedBox(height: 12),
              WeekBars(
                vm: vm,
                valueOf: (d) => d.olahraga.toDouble(),
                target: vm.tOlahraga.toDouble(),
                colors: Habit.cOlahraga,
                fmt: (v) => v <= 0 ? '0' : v.round().toString(),
              ),
              const SizedBox(height: 6),
              Text('Dalam menit • target ${vm.tOlahraga} menit/hari',
                  style: hs(10, color: SK.muted)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        RiwayatList(
          vm: vm,
          jenis: 'olahraga',
          kosong: 'Belum ada catatan olahraga hari ini.',
        ),
      ],
    );
  }

  Widget _stat(String label, String nilai, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        boxShadow: SK.cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, size: 18, color: Habit.cOlahraga.first),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(nilai, style: hs(13, w: FontWeight.w800)),
          ),
          Text(label, style: hs(10, color: SK.muted)),
        ],
      ),
    );
  }
}