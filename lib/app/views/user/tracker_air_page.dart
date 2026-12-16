import 'package:flutter/material.dart';

import '../../theme/sehatku_ui.dart';
import 'habit_core.dart';

/// Halaman sendiri untuk tracker Air Minum.
class TrackerAirPage extends StatefulWidget {
  const TrackerAirPage({super.key});

  @override
  State<TrackerAirPage> createState() => _TrackerAirPageState();
}

class _TrackerAirPageState extends State<TrackerAirPage> {
  static final _takaran = List<int>.generate(20, (i) => (i + 1) * 50);

  int _sel = 250;
  bool _saving = false;
  final _ctrl = FixedExtentScrollController(initialItem: 4); // 250 ml

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _tambah() async {
    setState(() => _saving = true);
    await HabitService.catat('air', _sel);
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    return HabitPage(
      title: 'Air Minum',
      subtitle: 'Catat asupan cairanmu hari ini',
      body: HabitBuilder(builder: (context, vm) => _isi(vm)),
      bottom: AksiButton(
        label: 'Tambah Minum',
        trailing: '+$_sel ml',
        colors: Habit.cAir,
        loading: _saving,
        onTap: _tambah,
      ),
    );
  }

  Widget _isi(HabitVm vm) {
    final air = vm.today.air;
    final sisa = vm.tAir - air;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        HabitCard(
          child: Column(
            children: [
              HabitRing(
                progress: vm.airPct,
                size: 190,
                stroke: 14,
                colors: Habit.cAir,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.water_drop_rounded,
                        color: SK.primary, size: 26),
                    const SizedBox(height: 2),
                    Text('${ribuan(air)} ml',
                        style: hs(24, w: FontWeight.w800, ls: -0.3)),
                    Text('dari ${ribuan(vm.tAir)} ml',
                        style: hs(12, color: SK.muted)),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              HabitPill(
                sisa > 0
                    ? '${(vm.airPct * 100).round()}% • sisa ${ribuan(sisa)} ml lagi'
                    : 'Target air minum tercapai 🎉',
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _pilihTakaran(),
        const SizedBox(height: 14),
        HabitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Minggu Ini', style: hs(15, w: FontWeight.w800)),
              const SizedBox(height: 12),
              WeekBars(
                vm: vm,
                valueOf: (d) => d.air.toDouble(),
                target: vm.tAir.toDouble(),
                colors: Habit.cAir,
                fmt: (v) => v <= 0 ? '0' : (v / 1000).toStringAsFixed(1),
              ),
              const SizedBox(height: 6),
              Text('Dalam liter • target ${(vm.tAir / 1000).toStringAsFixed(1)} L/hari',
                  style: hs(10, color: SK.muted)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        RiwayatList(
          vm: vm,
          jenis: 'air',
          kosong: 'Belum ada catatan minum hari ini.',
        ),
      ],
    );
  }

  Widget _pilihTakaran() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: SK.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          Text('Pilih takaran',
              style: hs(11, w: FontWeight.w700, color: SK.muted)),
          const SizedBox(height: 4),
          SizedBox(
            height: 110,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: SK.primaryContainer),
                  ),
                ),
                ListWheelScrollView.useDelegate(
                  controller: _ctrl,
                  itemExtent: 40,
                  diameterRatio: 1.7,
                  perspective: 0.004,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (i) =>
                      setState(() => _sel = _takaran[i]),
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: _takaran.length,
                    builder: (context, i) {
                      final sel = _takaran[i] == _sel;
                      return Center(
                        child: Text(
                          '${_takaran[i]} ml',
                          style: sel
                              ? hs(24, w: FontWeight.w800, color: SK.primary)
                              : hs(15, w: FontWeight.w600, color: SK.muted),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final v in const [150, 250, 500]) ...[
                GestureDetector(
                  onTap: () {
                    setState(() => _sel = v);
                    _ctrl.animateToItem(
                      v ~/ 50 - 1,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: _sel == v
                          ? SK.primary
                          : Colors.white.withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: _sel == v ? null : SK.cardShadow,
                    ),
                    child: Text('+$v ml',
                        style: hs(12,
                            w: FontWeight.w700,
                            color: _sel == v ? Colors.white : SK.navy)),
                  ),
                ),
                if (v != 500) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}