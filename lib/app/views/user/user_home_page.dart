
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/sehatku_ui.dart';
import 'habit_core.dart';
import 'tracker_air_page.dart';
import 'tracker_olahraga_page.dart';
import 'tracker_tidur_page.dart';
import 'user_progres_tab.dart';
import 'dokter_pages.dart';
import 'profil_page.dart';

// ============================================================
// USER HOME PAGE
// Navigasi: Beranda, Progres, Dokter, Profil
// ============================================================

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SK.canvas,
      extendBody: true,
      bottomNavigationBar: _bottomNav(),
      body: IndexedStack(
        index: _tab,
        children: [
          _Frame(
            child: HabitBuilder(
              builder: (context, vm) => _beranda(vm),
            ),
          ),

          const _Frame(
            child: UserProgresTab(),
          ),

          // Perbaikan: nama class yang benar adalah DokterListPage
          const DokterListPage(),

          const ProfilPage(),
        ],
      ),
    );
  }

  // ============================================================
  // BERANDA
  // ============================================================

  Widget _beranda(HabitVm vm) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(vm),
          const SizedBox(height: 18),
          _heroProgres(vm),
          const SizedBox(height: 22),

          Text(
            'Kebiasaan Sehat',
            style: hs(17, w: FontWeight.w800),
          ),

          const SizedBox(height: 4),

          Text(
            'Ketuk untuk mencatat dan melihat detailnya.',
            style: hs(11, color: SK.muted),
          ),

          const SizedBox(height: 12),

          _habitTile(
            icon: Icons.water_drop_rounded,
            nama: 'Air Minum',
            nilai: '${ribuan(vm.today.air)} ml',
            target: 'dari ${ribuan(vm.tAir)} ml',
            pct: vm.airPct,
            colors: Habit.cAir,
            onTap: () => Get.to(
                  () => const TrackerAirPage(),
            ),
          ),

          const SizedBox(height: 12),

          _habitTile(
            icon: Icons.directions_run_rounded,
            nama: 'Olahraga',
            nilai: '${vm.today.olahraga} menit',
            target: 'target ${vm.tOlahraga} menit',
            pct: vm.olahragaPct,
            colors: Habit.cOlahraga,
            onTap: () => Get.to(
                  () => const TrackerOlahragaPage(),
            ),
          ),

          const SizedBox(height: 12),

          _habitTile(
            icon: Icons.bedtime_rounded,
            nama: 'Tidur',
            nilai: fmtJam(vm.today.tidur),
            target: 'target ${fmtJam(vm.tTidur)}',
            pct: vm.tidurPct,
            colors: Habit.cTidur,
            onTap: () => Get.to(
                  () => const TrackerTidurPage(),
            ),
          ),

          const SizedBox(height: 22),

          _konsultasiCard(),

          const SizedBox(height: 16),

          _motivasiCard(vm),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _header(HabitVm vm) {
    final adaPengingat = _reminders(vm).isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _avatar(vm, 52),

            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Halo, ${vm.first}!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: hs(
                      24,
                      w: FontWeight.w800,
                      ls: -0.4,
                    ),
                  ),

                  const SizedBox(height: 2),

                  Text(
                    'Yuk, jaga kesehatanmu hari ini.',
                    style: hs(12, color: SK.muted),
                  ),
                ],
              ),
            ),

            GestureDetector(
              onTap: () => _showNotif(vm),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: SK.cardShadow,
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: SK.navy,
                      size: 22,
                    ),
                  ),

                  if (adaPengingat)
                    Positioned(
                      right: 11,
                      top: 11,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: SK.primaryContainer,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 14,
                color: SK.primary,
              ),

              const SizedBox(width: 6),

              Text(
                tanggalPanjang(DateTime.now()),
                style: hs(12, w: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // AVATAR
  // ============================================================

  Widget _avatar(HabitVm vm, double size) {
    final huruf = vm.nama.isNotEmpty
        ? vm.nama[0].toUpperCase()
        : '?';

    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            SK.primary,
            SK.primary.withValues(alpha: 0.6),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
      ),
      child: Text(
        huruf,
        style: hs(
          size * 0.4,
          w: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );

    if (vm.foto.isEmpty) {
      return fallback;
    }

    return ClipOval(
      child: Image.network(
        vm.foto,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => fallback,
      ),
    );
  }

  // ============================================================
  // HERO PROGRES
  // ============================================================

  Widget _heroProgres(HabitVm vm) {
    final pesan = _motivasi(vm);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF1F5BC0),
            Color(0xFF2B6ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F5BC0)
                .withValues(alpha: 0.35),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Progres Hari Ini',
                  style: hs(
                    12,
                    w: FontWeight.w600,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '${vm.selesai} dari 3 tercapai',
                  style: hs(
                    21,
                    w: FontWeight.w800,
                    color: Colors.white,
                    ls: -0.3,
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    _dot(Icons.water_drop_rounded, vm.airDone),
                    const SizedBox(width: 8),
                    _dot(
                      Icons.directions_run_rounded,
                      vm.olahragaDone,
                    ),
                    const SizedBox(width: 8),
                    _dot(Icons.bedtime_rounded, vm.tidurDone),
                  ],
                ),

                const SizedBox(height: 12),

                Text(
                  '${pesan.$1} ${pesan.$2}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: hs(
                    12,
                    color: Colors.white,
                  ).copyWith(height: 1.4),
                ),
              ],
            ),
          ),

          const SizedBox(width: 14),

          HabitRing(
            progress: vm.avgPct,
            size: 96,
            stroke: 10,
            track: Colors.white.withValues(alpha: 0.25),
            colors: const [
              Colors.white,
              Colors.white,
            ],
            child: Text(
              '${(vm.avgPct * 100).round()}%',
              style: hs(
                20,
                w: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // DOT PROGRES
  // ============================================================

  Widget _dot(IconData icon, bool done) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done
            ? Colors.white
            : Colors.white.withValues(alpha: 0.2),
      ),
      child: Icon(
        done ? Icons.check_rounded : icon,
        size: 17,
        color: done
            ? const Color(0xFF15803D)
            : Colors.white,
      ),
    );
  }

  // ============================================================
  // KEBIASAAN SEHAT
  // ============================================================

  Widget _habitTile({
    required IconData icon,
    required String nama,
    required String nilai,
    required String target,
    required double pct,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return HabitCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 28,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        nama,
                        style: hs(
                          15,
                          w: FontWeight.w800,
                        ),
                      ),
                    ),

                    Text(
                      '${(pct * 100).round()}%',
                      style: hs(
                        13,
                        w: FontWeight.w800,
                        color: colors.first,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 2),

                Text(
                  '$nilai • $target',
                  style: hs(11, color: SK.muted),
                ),

                const SizedBox(height: 8),

                HabitBar(
                  value: pct,
                  track: colors.first.withValues(alpha: 0.12),
                  fill: colors.first,
                  height: 7,
                ),
              ],
            ),
          ),

          const SizedBox(width: 6),

          const Icon(
            Icons.chevron_right_rounded,
            color: SK.muted,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KONSULTASI DOKTER
  // ============================================================

  Widget _konsultasiCard() {
    return HabitCard(
      onTap: () {
        setState(() {
          _tab = 2;
        });
      },
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: const BoxDecoration(
              color: SK.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.medical_services_rounded,
              color: SK.primary,
              size: 26,
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Konsultasi dengan Ahli',
                  style: hs(
                    14,
                    w: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 2),

                Text(
                  'Chat atau video call bersama dokter dan ahli gizi.',
                  style: hs(11, color: SK.muted),
                ),
              ],
            ),
          ),

          const Icon(
            Icons.chevron_right_rounded,
            color: SK.muted,
          ),
        ],
      ),
    );
  }

  // ============================================================
  // MOTIVASI
  // ============================================================

  Widget _motivasiCard(HabitVm vm) {
    final m = _motivasi(vm);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            SK.primaryContainer,
            SK.primaryContainer.withValues(alpha: 0.5),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: Text(
              m.$1,
              style: const TextStyle(fontSize: 24),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Motivasi Hari Ini',
                  style: hs(
                    12,
                    w: FontWeight.w800,
                    color: SK.primary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  m.$2,
                  style: hs(
                    13,
                    w: FontWeight.w600,
                    color: SK.onPrimaryContainer,
                  ).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOGIKA MOTIVASI DAN PENGINGAT
  // ============================================================

  (String, String) _motivasi(HabitVm vm) {
    final h = DateTime.now().hour;
    final t = vm.today;

    if (vm.selesai == 3) {
      return (
      '🎉',
      'Luar biasa! Semua kebiasaan sehat hari ini sudah tercapai.'
      );
    }

    if (t.air == 0 && t.olahraga == 0 && t.tidur == 0) {
      return (
      '🌱',
      'Mulai harimu dengan segelas air putih dan catat kebiasaan sehatmu.'
      );
    }

    if (!vm.airDone && h >= 12 && vm.airPct < 0.5) {
      return (
      '💧',
      'Jangan lupa minum air putih hari ini!'
      );
    }

    if (!vm.olahragaDone && h >= 16) {
      return (
      '🏃',
      'Luangkan waktu sebentar untuk bergerak, tubuhmu akan berterima kasih.'
      );
    }

    if (!vm.tidurDone && (h >= 20 || h < 5)) {
      return (
      '🌙',
      'Istirahat yang cukup adalah bagian dari hidup sehat.'
      );
    }

    if (vm.selesai == 2) {
      return (
      '💪',
      'Tinggal satu kebiasaan lagi. Kamu pasti bisa!'
      );
    }

    return (
    '✨',
    'Sedikit demi sedikit, kebiasaan sehat akan menjadi bagian dari hidupmu.'
    );
  }

  List<String> _reminders(HabitVm vm) {
    final r = <String>[];
    final t = vm.today;

    if (!vm.airDone) {
      r.add(
        'Air minum baru ${(vm.airPct * 100).round()}%. '
            'Sisa ${ribuan(vm.tAir - t.air)} ml lagi.',
      );
    }

    if (!vm.olahragaDone) {
      r.add(
        t.olahraga == 0
            ? 'Kamu belum olahraga hari ini. Target ${vm.tOlahraga} menit.'
            : 'Olahraga ${t.olahraga} dari ${vm.tOlahraga} menit. Sedikit lagi!',
      );
    }

    if (!vm.tidurDone) {
      r.add(
        t.tidur == 0
            ? 'Belum ada catatan tidur. Target ${fmtJam(vm.tTidur)}.'
            : 'Tidur baru ${fmtJam(t.tidur)} dari target ${fmtJam(vm.tTidur)}.',
      );
    }

    return r;
  }

  // ============================================================
  // NOTIFIKASI
  // ============================================================

  void _showNotif(HabitVm vm) {
    final r = _reminders(vm);

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(28),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: SK.muted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Pengingat',
                style: hs(18, w: FontWeight.w800),
              ),

              const SizedBox(height: 12),

              if (r.isEmpty)
                Text(
                  'Hebat! Tidak ada pengingat, semua target hari ini tercapai. 🎉',
                  style: hs(13, color: SK.muted),
                )
              else
                for (final s in r)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.notifications_active_outlined,
                          size: 18,
                          color: SK.primary,
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: Text(
                            s,
                            style: hs(13),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // NAVIGASI BAWAH
  // ============================================================

  Widget _bottomNav() {
    const items = <(IconData, String)>[
      (Icons.home_rounded, 'Beranda'),
      (Icons.bar_chart_rounded, 'Progres'),
      (Icons.medical_services_outlined, 'Dokter'),
      (Icons.person_outline_rounded, 'Profil'),
    ];

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 8,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(34),
            boxShadow: [
              BoxShadow(
                color: SK.navy.withValues(alpha: 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      setState(() {
                        _tab = i;
                      });
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _tab == i
                                ? SK.primary
                                : Colors.transparent,
                            shape: BoxShape.circle,
                            boxShadow: _tab == i
                                ? [
                              BoxShadow(
                                color: SK.primary.withValues(
                                  alpha: 0.35,
                                ),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                                : null,
                          ),
                          child: Icon(
                            items[i].$1,
                            size: 24,
                            color: _tab == i
                                ? Colors.white
                                : SK.muted,
                          ),
                        ),

                        const SizedBox(height: 2),

                        Text(
                          items[i].$2,
                          style: hs(
                            11,
                            w: _tab == i
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: _tab == i
                                ? SK.primary
                                : SK.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// FRAME HALAMAN SEHATKU
// ============================================================

class _Frame extends StatelessWidget {
  final Widget child;

  const _Frame({
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SkPage(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 520,
          ),
          child: child,
        ),
      ),
    );
  }
}
