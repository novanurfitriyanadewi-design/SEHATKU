import 'package:flutter/material.dart';

import '../../theme/sehatku_ui.dart';
import 'habit_core.dart';

/// Halaman sendiri untuk tracker Tidur.
class TrackerTidurPage extends StatefulWidget {
  const TrackerTidurPage({super.key});

  @override
  State<TrackerTidurPage> createState() => _TrackerTidurPageState();
}

class _TrackerTidurPageState extends State<TrackerTidurPage> {
  double _jam = 7.5;
  int _kualitas = 1;
  bool _saving = false;

  Future<void> _catat() async {
    setState(() => _saving = true);
    await HabitService.catat(
      'tidur',
      _jam,
      extra: {'kualitas': kKualitasTidur[_kualitas]},
    );
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return HabitPage(
      title: 'Pelacak Tidur',
      subtitle: 'Istirahat cukup, tubuh pulih',
      body: HabitBuilder(builder: (context, vm) => _isi(vm)),
      bottom: AksiButton(
        label: 'Catat Tidur',
        trailing: '+${fmtJam(_jam)}',
        colors: Habit.cTidur,
        loading: _saving,
        onTap: _catat,
      ),
    );
  }

  Widget _isi(HabitVm vm) {
    final jam = vm.today.tidur;
    final kurang = vm.tTidur - jam;
    final c = Habit.cTidur;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Hero gelap
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: c,
            ),
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: c.first.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Tidur hari ini',
                            style: hs(12,
                                w: FontWeight.w600, color: Colors.white70)),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(fmtJam(jam),
                              style: hs(34,
                                  w: FontWeight.w800,
                                  color: Colors.white,
                                  ls: -0.8)),
                        ),
                        Text('Target: ${fmtJam(vm.tTidur)}',
                            style: hs(12, color: Colors.white70)),
                      ],
                    ),
                  ),
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.bedtime_rounded,
                        size: 36, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              HabitBar(
                value: vm.tidurPct,
                track: Colors.white.withValues(alpha: 0.25),
                fill: Colors.white,
                height: 8,
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      vm.tidurDone
                          ? 'Tidurmu sudah cukup 🎉'
                          : 'Kurang ${fmtJam(kurang)} lagi',
                      style: hs(12, w: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                  Text('${(vm.tidurPct * 100).round()}%',
                      style: hs(13, w: FontWeight.w800, color: Colors.white)),
                ],
              ),
              const SizedBox(height: 4),
              Text('Rekomendasi dewasa: 7–9 jam per hari',
                  style: hs(11, color: Colors.white70)),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Durasi
        HabitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Durasi tidur yang dicatat',
                  style: hs(14, w: FontWeight.w800)),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: c.first.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _stepBtn(Icons.remove_rounded, () {
                      if (_jam > 0.5) setState(() => _jam -= 0.5);
                    }),
                    SizedBox(
                      width: 140,
                      child: Column(
                        children: [
                          Text(fmtJam(_jam),
                              style: hs(26, w: FontWeight.w800, color: c.first)),
                          Text('ubah ±30 menit',
                              style: hs(10, color: SK.muted)),
                        ],
                      ),
                    ),
                    _stepBtn(Icons.add_rounded, () {
                      if (_jam < 12) setState(() => _jam += 0.5);
                    }),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text('Kualitas tidur', style: hs(13, w: FontWeight.w700)),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < kKualitasTidur.length; i++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: i == 2 ? 0 : 6),
                        child: GestureDetector(
                          onTap: () => setState(() => _kualitas = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _kualitas == i
                                  ? c.first
                                  : Colors.white.withValues(alpha: 0.9),
                              borderRadius: BorderRadius.circular(18),
                              boxShadow: _kualitas == i ? null : SK.cardShadow,
                            ),
                            child: Text(kKualitasTidur[i],
                                style: hs(11,
                                    w: FontWeight.w700,
                                    color: _kualitas == i
                                        ? Colors.white
                                        : SK.navy)),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Minggu ini
        HabitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Minggu Ini', style: hs(15, w: FontWeight.w800)),
              const SizedBox(height: 12),
              WeekBars(
                vm: vm,
                valueOf: (d) => d.tidur,
                target: vm.tTidur,
                colors: c,
                fmt: (v) => v <= 0 ? '0' : fmtNum(double.parse(v.toStringAsFixed(1))),
              ),
              const SizedBox(height: 6),
              Text('Dalam jam • target ${fmtJam(vm.tTidur)}/hari',
                  style: hs(10, color: SK.muted)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        RiwayatList(
          vm: vm,
          jenis: 'tidur',
          kosong: 'Belum ada catatan tidur hari ini.',
        ),
      ],
    );
  }

  Widget _stepBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: SK.cardShadow,
        ),
        child: Icon(icon, color: Habit.cTidur.first),
      ),
    );
  }
}