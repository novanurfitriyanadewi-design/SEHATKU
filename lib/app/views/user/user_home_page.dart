import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/theme_controller.dart';
import '../../theme/sehatku_dark.dart';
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

const _bgLight = Color(0xFFEFF3F9);
const _bgDark = Color(0xFF0A1222);

const _tips = <(String, String)>[
  ('💧', 'Minum segelas air putih setelah bangun tidur membantu mengaktifkan metabolisme.'),
  ('🚶', 'Berjalan kaki 10 menit setelah makan membantu menjaga gula darah tetap stabil.'),
  ('😴', 'Jauhkan ponsel 30 menit sebelum tidur supaya tidurmu lebih nyenyak.'),
  ('🥗', 'Isi setengah piringmu dengan sayur dan buah di setiap waktu makan.'),
  ('🧘', 'Tarik napas dalam 5 kali saat stres, efeknya menenangkan tubuh dan pikiran.'),
  ('☀️', 'Berjemur 10–15 menit di pagi hari membantu tubuh membentuk vitamin D.'),
  ('🪑', 'Berdiri dan regangkan tubuh setiap 1 jam kalau kamu banyak duduk.'),
];

class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _UserHomePageState extends State<UserHomePage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    // Obx supaya seluruh halaman ikut berubah saat mode gelap di-toggle
    return Obx(() {
      final dark = ThemeController.to.isDark.value;
      final p = Pal.of(context);

      return Scaffold(
        backgroundColor: dark ? _bgDark : _bgLight,
        extendBody: true,
        bottomNavigationBar: _bottomNav(p),
        body: IndexedStack(
          index: _tab,
          children: [
            _Frame(
              child: HabitBuilder(
                builder: (context, vm) => _beranda(p, vm),
              ),
            ),
            const _Frame(child: UserProgresTab()),
            const _Frame(child: DokterListPage()),
            const _Frame(child: ProfilPage()),
          ],
        ),
      );
    });
  }

  // ============================================================
  // BERANDA
  // ============================================================

  Widget _beranda(Pal p, HabitVm vm) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(p, vm),
          const SizedBox(height: 16),
          _heroProgres(p, vm),
          const SizedBox(height: 16),
          _quickActions(p),
          const SizedBox(height: 22),
          Text('Kebiasaan Sehat', style: p.t(17, w: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('Ketuk untuk mencatat dan melihat detailnya.',
              style: p.t(11, color: p.muted)),
          const SizedBox(height: 12),
          _habitTile(
            p,
            icon: Icons.water_drop_rounded,
            nama: 'Air Minum',
            nilai: '${ribuan(vm.today.air)} ml',
            target: 'dari ${ribuan(vm.tAir)} ml',
            pct: vm.airPct,
            colors: Habit.cAir,
            onTap: () => Get.to(() => const TrackerAirPage()),
          ),
          const SizedBox(height: 10),
          _habitTile(
            p,
            icon: Icons.directions_run_rounded,
            nama: 'Olahraga',
            nilai: '${vm.today.olahraga} menit',
            target: 'target ${vm.tOlahraga} menit',
            pct: vm.olahragaPct,
            colors: Habit.cOlahraga,
            onTap: () => Get.to(() => const TrackerOlahragaPage()),
          ),
          const SizedBox(height: 10),
          _habitTile(
            p,
            icon: Icons.bedtime_rounded,
            nama: 'Tidur',
            nilai: fmtJam(vm.today.tidur),
            target: 'target ${fmtJam(vm.tTidur)}',
            pct: vm.tidurPct,
            colors: Habit.cTidur,
            onTap: () => Get.to(() => const TrackerTidurPage()),
          ),
          const SizedBox(height: 22),
          _sisaTarget(p, vm),
          const SizedBox(height: 16),
          _pengingatCard(p, vm),
          const SizedBox(height: 16),
          _tipCard(p),
          const SizedBox(height: 16),
          _konsultasiCard(p),
          const SizedBox(height: 16),
          _motivasiCard(p, vm),
        ],
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  String _sapaan() {
    final h = DateTime.now().hour;
    if (h < 11) return 'Selamat pagi';
    if (h < 15) return 'Selamat siang';
    if (h < 18) return 'Selamat sore';
    return 'Selamat malam';
  }

  Widget _header(Pal p, HabitVm vm) {
    final adaPengingat = _reminders(vm).isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _avatar(p, vm, 50),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${_sapaan()},',
                      style: p.t(12, color: p.muted)),
                  Text(
                    '${vm.first}!',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: p.t(22, w: FontWeight.w800, ls: -0.4),
                  ),
                ],
              ),
            ),
            GestureDetector(
              onTap: () => _showNotif(p, vm),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: p.soft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.notifications_none_rounded,
                        color: p.accent, size: 22),
                  ),
                  if (adaPengingat)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.solid, width: 1.5),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: p.soft,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.calendar_today_rounded, size: 13, color: p.accent),
              const SizedBox(width: 6),
              Text(tanggalPanjang(DateTime.now()),
                  style: p.t(12, w: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatar(Pal p, HabitVm vm, double size) {
    final huruf = vm.nama.isNotEmpty ? vm.nama[0].toUpperCase() : '?';

    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF1F5BC0), Color(0xFF4A90E2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Text(huruf,
          style: p.t(size * 0.4, w: FontWeight.w800, color: Colors.white)),
    );

    if (vm.foto.isEmpty) return fallback;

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

  Widget _heroProgres(Pal p, HabitVm vm) {
    final pesan = _motivasi(vm);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          colors: [Color(0xFF1F5BC0), Color(0xFF2B6ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1F5BC0).withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Progres Hari Ini',
                    style: p.t(12, w: FontWeight.w600, color: Colors.white70)),
                const SizedBox(height: 4),
                Text('${vm.selesai} dari 3 tercapai',
                    style: p.t(20,
                        w: FontWeight.w800, color: Colors.white, ls: -0.3)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _dot(Icons.water_drop_rounded, vm.airDone),
                    const SizedBox(width: 8),
                    _dot(Icons.directions_run_rounded, vm.olahragaDone),
                    const SizedBox(width: 8),
                    _dot(Icons.bedtime_rounded, vm.tidurDone),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${pesan.$1} ${pesan.$2}',
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: p.t(12, color: Colors.white).copyWith(height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          HabitRing(
            progress: vm.avgPct,
            size: 90,
            stroke: 10,
            track: Colors.white.withValues(alpha: 0.25),
            colors: const [Colors.white, Colors.white],
            child: Text(
              '${(vm.avgPct * 100).round()}%',
              style: p.t(19, w: FontWeight.w800, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dot(IconData icon, bool done) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? Colors.white : Colors.white.withValues(alpha: 0.2),
      ),
      child: Icon(
        done ? Icons.check_rounded : icon,
        size: 16,
        color: done ? const Color(0xFF15803D) : Colors.white,
      ),
    );
  }

  // ============================================================
  // AKSI CEPAT
  // ============================================================

  Widget _quickActions(Pal p) {
    Widget item(IconData icon, String label, List<Color> c, VoidCallback onTap) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: p.card(r: 20),
            child: Column(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: c,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Icon(icon, color: Colors.white, size: 20),
                ),
                const SizedBox(height: 6),
                Text(label, style: p.t(11, w: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        item(Icons.add_rounded, 'Catat Air', Habit.cAir,
                () => Get.to(() => const TrackerAirPage())),
        const SizedBox(width: 10),
        item(Icons.add_rounded, 'Olahraga', Habit.cOlahraga,
                () => Get.to(() => const TrackerOlahragaPage())),
        const SizedBox(width: 10),
        item(Icons.add_rounded, 'Tidur', Habit.cTidur,
                () => Get.to(() => const TrackerTidurPage())),
      ],
    );
  }

  // ============================================================
  // KEBIASAAN SEHAT
  // ============================================================

  Widget _habitTile(
      Pal p, {
        required IconData icon,
        required String nama,
        required String nilai,
        required String target,
        required double pct,
        required List<Color> colors,
        required VoidCallback onTap,
      }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: p.card(r: 24),
        child: Row(
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                gradient: LinearGradient(
                  colors: colors,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Icon(icon, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(nama, style: p.t(15, w: FontWeight.w800)),
                      ),
                      Text('${(pct * 100).round()}%',
                          style: p.t(13,
                              w: FontWeight.w800, color: colors.first)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('$nilai • $target', style: p.t(11, color: p.muted)),
                  const SizedBox(height: 8),
                  HabitBar(
                    value: pct,
                    track: colors.first.withValues(alpha: 0.15),
                    fill: colors.first,
                    height: 7,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SISA TARGET
  // ============================================================

  Widget _sisaTarget(Pal p, HabitVm vm) {
    final sisaAir = (vm.tAir - vm.today.air).clamp(0, 999999);
    final sisaOr = (vm.tOlahraga - vm.today.olahraga).clamp(0, 999999);
    final sisaTd = (vm.tTidur - vm.today.tidur).clamp(0, 999999);

    Widget cell(IconData icon, Color c, String nilai, String label) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Icon(icon, color: c, size: 20),
              const SizedBox(height: 6),
              Text(nilai,
                  textAlign: TextAlign.center,
                  style: p.t(13, w: FontWeight.w800, color: c)),
              const SizedBox(height: 2),
              Text(label, style: p.t(10, color: p.muted)),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.card(r: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Sisa Target Hari Ini', style: p.t(15, w: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            children: [
              cell(Icons.water_drop_rounded, Habit.cAir.first,
                  '${ribuan(sisaAir.toInt())} ml', 'lagi minum'),
              const SizedBox(width: 8),
              cell(Icons.directions_run_rounded, Habit.cOlahraga.first,
                  '${sisaOr.toInt()} mnt', 'lagi gerak'),
              const SizedBox(width: 8),
              cell(Icons.bedtime_rounded, Habit.cTidur.first,
                  fmtJam(sisaTd.toDouble()), 'lagi tidur'),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PENGINGAT
  // ============================================================

  Widget _pengingatCard(Pal p, HabitVm vm) {
    final r = _reminders(vm);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.card(r: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active_outlined,
                  size: 18, color: p.accent),
              const SizedBox(width: 8),
              Text('Pengingat', style: p.t(15, w: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 10),
          if (r.isEmpty)
            Text('Hebat! Semua target hari ini sudah tercapai. 🎉',
                style: p.t(12, color: p.muted))
          else
            for (final s in r)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: p.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(s,
                          style: p.t(12).copyWith(height: 1.4)),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  // ============================================================
  // TIPS HARIAN
  // ============================================================

  Widget _tipCard(Pal p) {
    final now = DateTime.now();
    final hariKe = now.difference(DateTime(now.year, 1, 1)).inDays;
    final t = _tips[hariKe % _tips.length];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: p.card(r: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
            child: Text(t.$1, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tips Sehat Hari Ini',
                    style: p.t(12, w: FontWeight.w800, color: p.accent)),
                const SizedBox(height: 4),
                Text(t.$2, style: p.t(12).copyWith(height: 1.45)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // KONSULTASI
  // ============================================================

  Widget _konsultasiCard(Pal p) {
    return GestureDetector(
      onTap: () => setState(() => _tab = 2),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: p.card(r: 24),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
              child: Icon(Icons.medical_services_rounded,
                  color: p.accent, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Konsultasi dengan Ahli',
                      style: p.t(14, w: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text('Chat atau video call bersama dokter dan ahli gizi.',
                      style: p.t(11, color: p.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // MOTIVASI
  // ============================================================

  Widget _motivasiCard(Pal p, HabitVm vm) {
    final m = _motivasi(vm);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            p.accent.withValues(alpha: 0.22),
            p.accent.withValues(alpha: 0.08),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: p.solid, shape: BoxShape.circle),
            child: Text(m.$1, style: const TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Motivasi Hari Ini',
                    style: p.t(12, w: FontWeight.w800, color: p.accent)),
                const SizedBox(height: 4),
                Text(m.$2,
                    style: p.t(13, w: FontWeight.w600).copyWith(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOGIKA MOTIVASI & PENGINGAT
  // ============================================================

  (String, String) _motivasi(HabitVm vm) {
    final h = DateTime.now().hour;
    final t = vm.today;

    if (vm.selesai == 3) {
      return ('🎉', 'Luar biasa! Semua kebiasaan sehat hari ini sudah tercapai.');
    }
    if (t.air == 0 && t.olahraga == 0 && t.tidur == 0) {
      return ('🌱', 'Mulai harimu dengan segelas air putih dan catat kebiasaan sehatmu.');
    }
    if (!vm.airDone && h >= 12 && vm.airPct < 0.5) {
      return ('💧', 'Jangan lupa minum air putih hari ini!');
    }
    if (!vm.olahragaDone && h >= 16) {
      return ('🏃', 'Luangkan waktu sebentar untuk bergerak, tubuhmu akan berterima kasih.');
    }
    if (!vm.tidurDone && (h >= 20 || h < 5)) {
      return ('🌙', 'Istirahat yang cukup adalah bagian dari hidup sehat.');
    }
    if (vm.selesai == 2) {
      return ('💪', 'Tinggal satu kebiasaan lagi. Kamu pasti bisa!');
    }
    return ('✨', 'Sedikit demi sedikit, kebiasaan sehat akan menjadi bagian dari hidupmu.');
  }

  List<String> _reminders(HabitVm vm) {
    final r = <String>[];
    final t = vm.today;

    if (!vm.airDone) {
      r.add('Air minum baru ${(vm.airPct * 100).round()}%. '
          'Sisa ${ribuan(vm.tAir - t.air)} ml lagi.');
    }
    if (!vm.olahragaDone) {
      r.add(t.olahraga == 0
          ? 'Kamu belum olahraga hari ini. Target ${vm.tOlahraga} menit.'
          : 'Olahraga ${t.olahraga} dari ${vm.tOlahraga} menit. Sedikit lagi!');
    }
    if (!vm.tidurDone) {
      r.add(t.tidur == 0
          ? 'Belum ada catatan tidur. Target ${fmtJam(vm.tTidur)}.'
          : 'Tidur baru ${fmtJam(t.tidur)} dari target ${fmtJam(vm.tTidur)}.');
    }
    return r;
  }

  // ============================================================
  // NOTIFIKASI
  // ============================================================

  void _showNotif(Pal p, HabitVm vm) {
    final r = _reminders(vm);

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        decoration: BoxDecoration(
          color: p.solid,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                    color: p.muted.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Pengingat', style: p.t(18, w: FontWeight.w800)),
              const SizedBox(height: 12),
              if (r.isEmpty)
                Text('Hebat! Tidak ada pengingat, semua target hari ini tercapai. 🎉',
                    style: p.t(13, color: p.muted))
              else
                for (final s in r)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.notifications_active_outlined,
                            size: 18, color: p.accent),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s, style: p.t(13))),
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
  // NAVIGASI BAWAH (ramping)
  // ============================================================

  Widget _bottomNav(Pal p) {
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
          constraints: const BoxConstraints(maxWidth: 340),
          margin: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          decoration: BoxDecoration(
            color: p.solid,
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      decoration: BoxDecoration(
                        color: _tab == i
                            ? p.accent.withValues(alpha: 0.16)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            items[i].$1,
                            size: 22,
                            color: _tab == i ? p.accent : p.muted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            items[i].$2,
                            style: p.t(
                              10,
                              w: _tab == i ? FontWeight.w800 : FontWeight.w600,
                              color: _tab == i ? p.accent : p.muted,
                            ),
                          ),
                        ],
                      ),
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
// FRAME HALAMAN (SafeArea + lebar maksimum, tanpa SkPage)
// ============================================================

class _Frame extends StatelessWidget {
  final Widget child;

  const _Frame({required this.child});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: child,
        ),
      ),
    );
  }
}