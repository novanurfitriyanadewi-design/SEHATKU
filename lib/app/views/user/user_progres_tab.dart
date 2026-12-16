import 'package:flutter/material.dart';

import '../../theme/sehatku_ui.dart';
import 'habit_core.dart';

/// Tab Progres: grafik 7 hari + riwayat per hari.
class UserProgresTab extends StatefulWidget {
  const UserProgresTab({super.key});

  @override
  State<UserProgresTab> createState() => _UserProgresTabState();
}

class _UserProgresTabState extends State<UserProgresTab> {
  int _chart = 0; // 0 air, 1 olahraga, 2 tidur

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: HabitBuilder(builder: (context, vm) {
        final days = vm.days.reversed.toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Progres', style: hs(24, w: FontWeight.w800, ls: -0.3)),
            const SizedBox(height: 4),
            Text('Perkembangan kebiasaan sehatmu minggu ini.',
                style: hs(12, color: SK.muted)),
            const SizedBox(height: 16),
            _chartCard(vm),
            const SizedBox(height: 16),
            HabitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Riwayat 7 Hari', style: hs(16, w: FontWeight.w800)),
                  const SizedBox(height: 12),
                  for (var i = 0; i < days.length; i++) ...[
                    _hariRow(vm, days[i], i == 0),
                    if (i != days.length - 1)
                      Divider(
                          height: 18,
                          color: SK.primaryContainer.withValues(alpha: 0.8)),
                  ],
                ],
              ),
            ),
          ],
        );
      }),
    );
  }

  Widget _chartCard(HabitVm vm) {
    const labels = ['Air', 'Olahraga', 'Tidur'];
    final colors = [Habit.cAir, Habit.cOlahraga, Habit.cTidur][_chart];
    final target = _chart == 0
        ? vm.tAir.toDouble()
        : _chart == 1
        ? vm.tOlahraga.toDouble()
        : vm.tTidur;
    double val(HabitDay d) => _chart == 0
        ? d.air.toDouble()
        : _chart == 1
        ? d.olahraga.toDouble()
        : d.tidur;
    String fmt(double v) {
      if (v <= 0) return '0';
      if (_chart == 0) return (v / 1000).toStringAsFixed(1);
      return fmtNum(double.parse(v.toStringAsFixed(1)));
    }

    final unit = _chart == 0 ? 'liter' : _chart == 1 ? 'menit' : 'jam';
    final avg =
        vm.days.fold<double>(0, (s, d) => s + val(d)) / vm.days.length;

    return HabitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Grafik 7 Hari Terakhir', style: hs(16, w: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < labels.length; i++) ...[
                GestureDetector(
                  onTap: () => setState(() => _chart = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: _chart == i
                          ? SK.primary
                          : SK.primaryContainer.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(labels[i],
                        style: hs(11,
                            w: FontWeight.w700,
                            color: _chart == i ? Colors.white : SK.navy)),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 16),
          WeekBars(
            vm: vm,
            valueOf: val,
            target: target,
            colors: colors,
            fmt: fmt,
            height: 150,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Target: ${fmt(target)} $unit/hari',
                  style: hs(11, color: SK.muted)),
              Text('Rata-rata: ${fmt(avg)} $unit',
                  style: hs(11, w: FontWeight.w700, color: colors.first)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _hariRow(HabitVm vm, HabitDay d, bool today) {
    final selesai = [
      d.air >= vm.tAir,
      d.olahraga >= vm.tOlahraga,
      d.tidur >= vm.tTidur,
    ].where((e) => e).length;
    return Row(
      children: [
        SizedBox(
          width: 84,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(today ? 'Hari ini' : Habit.hari[d.date.weekday - 1],
                  style: hs(12, w: FontWeight.w800)),
              Text(
                  '${d.date.day} ${Habit.bulan[d.date.month - 1].substring(0, 3)}',
                  style: hs(10, color: SK.muted)),
            ],
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              _mini(Icons.water_drop_rounded,
                  '${(d.air / 1000).toStringAsFixed(1)} L', Habit.cAir.first),
              _mini(Icons.directions_run_rounded, '${d.olahraga} mnt',
                  Habit.cOlahraga.first),
              _mini(Icons.bedtime_rounded, fmtJam(d.tidur), Habit.cTidur.first),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: selesai == 3
                ? const Color(0xFF15803D).withValues(alpha: 0.12)
                : SK.primaryContainer.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text('$selesai/3',
              style: hs(11,
                  w: FontWeight.w800,
                  color: selesai == 3 ? const Color(0xFF15803D) : SK.primary)),
        ),
      ],
    );
  }

  Widget _mini(IconData icon, String teks, Color c) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: c),
        const SizedBox(width: 3),
        Text(teks, style: hs(11, w: FontWeight.w600)),
      ],
    );
  }
}
