import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../routes/app_routes.dart';
import '../../theme/sehatku_ui.dart';

// Halaman pengguna
import 'dokter_pages.dart';
import 'profil_page.dart';

/// Beranda Pengguna SehatKu — Modern Health Dashboard.
///
/// Firestore (struktur lama dipertahankan):
///  - users/{uid}                  : nama, usia, fotoUrl?, targetAir?, targetOlahraga?, targetTidur?
///  - users/{uid}/log/{yyyy-MM-dd} : air (ml), olahraga (menit), tidur (jam),
///                                   riwayat (array catatan hari itu), updatedAt
class UserHomePage extends StatefulWidget {
  const UserHomePage({super.key});

  @override
  State<UserHomePage> createState() => _UserHomePageState();
}

class _Jenis {
  final String nama;
  final IconData icon;
  final int kkalPerMenit;
  const _Jenis(this.nama, this.icon, this.kkalPerMenit);
}

class _UserHomePageState extends State<UserHomePage> {
  // ── Konstanta ──
  static const _defAir = 2100; // ml
  static const _defOlahraga = 30; // menit
  static const _defTidur = 8.0; // jam

  static const _hari = [
    'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'
  ];
  static const _hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const _bulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli',
    'Agustus', 'September', 'Oktober', 'November', 'Desember'
  ];

  static const _cAir = [Color(0xFF1F5BC0), Color(0xFF5FA0F0)];
  static const _cOlahraga = [Color(0xFF0284C7), Color(0xFF38BDF8)];
  static const _cTidur = [Color(0xFF3B3FA8), Color(0xFF6C7CF0)];

  static const _jenisOlahraga = <_Jenis>[
    _Jenis('Jalan Kaki', Icons.directions_walk_rounded, 4),
    _Jenis('Lari', Icons.directions_run_rounded, 10),
    _Jenis('Bersepeda', Icons.pedal_bike_rounded, 7),
    _Jenis('Yoga', Icons.self_improvement_rounded, 3),
    _Jenis('Renang', Icons.pool_rounded, 8),
    _Jenis('Gym', Icons.fitness_center_rounded, 6),
  ];

  static const _kualitasTidur = ['Kurang nyenyak', 'Cukup', 'Nyenyak'];

  static final _takaran = List<int>.generate(20, (i) => (i + 1) * 50);

  // ── State ──
  int _tab = 0; // bottom nav
  int _habit = 0; // 0 air, 1 olahraga, 2 tidur
  int _chart = 0; // metrik grafik
  bool _saving = false;

  int _selAir = 250;
  int _jenisIdx = 0;
  double _durasi = 30;
  double _tidurJam = 7.5;
  int _kualitas = 1;

  final _airCtrl = FixedExtentScrollController(initialItem: 4);
  final _trackerKey = GlobalKey();

  final _db = FirebaseFirestore.instance;
  User? get _user => FirebaseAuth.instance.currentUser;

  Stream<DocumentSnapshot<Map<String, dynamic>>>? _userStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _weekStream;

  // ───────────────────────── LIFECYCLE ─────────────────────────

  @override
  void initState() {
    super.initState();
    final uid = _user?.uid;
    if (uid != null) {
      final ref = _db.collection('users').doc(uid);
      _userStream = ref.snapshots();
      _weekStream = ref
          .collection('log')
          .where(FieldPath.documentId,
          isGreaterThanOrEqualTo: _key(_dayOffset(-6)))
          .snapshots();
    }
  }

  @override
  void dispose() {
    _airCtrl.dispose();
    super.dispose();
  }

  // ───────────────────────── HELPERS ─────────────────────────

  DateTime _dayOffset(int off) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day + off);
  }

  String _key(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _tanggal(DateTime d) =>
      '${_hari[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1]} ${d.year}';

  String _jam(Timestamp? t) {
    if (t == null) return '--:--';
    final d = t.toDate();
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  String _ribuan(int n) {
    final s = n.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return n < 0 ? '-$b' : b.toString();
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  String _fmtJam(double h) {
    var j = h.floor();
    var m = ((h - j) * 60).round();
    if (m == 60) {
      j++;
      m = 0;
    }
    if (m == 0) return '$j j';
    if (j == 0) return '$m mnt';
    return '$j j $m mnt';
  }

  TextStyle _t(double size,
      {FontWeight w = FontWeight.w500, Color color = SK.navy, double? ls}) {
    return GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: color,
      letterSpacing: ls,
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.85),
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: Colors.white),
    boxShadow: SK.cardShadow,
  );

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed(AppRoutes.login);
  }

  void _soon(String nama) {
    Get.snackbar(nama, 'Fitur ini segera hadir.',
        snackPosition: SnackPosition.BOTTOM);
  }

  void _keTracker(int habit) {
    setState(() => _habit = habit);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final ctx = _trackerKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOut,
          alignment: 0.02,
        );
      }
    });
  }

  // ───────────────────────── DATA ─────────────────────────

  _Vm _buildVm(
      Map<String, dynamic> u, QuerySnapshot<Map<String, dynamic>>? week) {
    final byKey = <String, Map<String, dynamic>>{
      for (final d in week?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[])
        d.id: d.data(),
    };

    final days = List<_Day>.generate(7, (i) {
      final date = _dayOffset(i - 6);
      final m = byKey[_key(date)] ?? const <String, dynamic>{};
      return _Day(
        date: date,
        air: (m['air'] as num?)?.toInt() ?? 0,
        olahraga: (m['olahraga'] as num?)?.toInt() ?? 0,
        tidur: (m['tidur'] as num?)?.toDouble() ?? 0,
      );
    });

    final raw = byKey[_key(DateTime.now())]?['riwayat'];
    final riwayat = <Map<String, dynamic>>[
      if (raw is List)
        for (final e in raw)
          if (e is Map) Map<String, dynamic>.from(e),
    ]..sort((a, b) {
      final ta = a['waktu'] is Timestamp ? a['waktu'] as Timestamp : null;
      final tb = b['waktu'] is Timestamp ? b['waktu'] as Timestamp : null;
      if (ta == null || tb == null) return 0;
      return tb.compareTo(ta);
    });

    final nama = ((u['nama'] as String?) ?? '').trim();
    return _Vm(
      nama: nama.isNotEmpty
          ? nama
          : (_user?.email?.split('@').first ?? 'Pengguna'),
      foto: ((u['fotoUrl'] ?? u['foto'] ?? '') as Object).toString(),
      usia: (u['usia'] as num?)?.toInt(),
      tAir: (u['targetAir'] as num?)?.toInt() ?? _defAir,
      tOlahraga: (u['targetOlahraga'] as num?)?.toInt() ?? _defOlahraga,
      tTidur: (u['targetTidur'] as num?)?.toDouble() ?? _defTidur,
      days: days,
      riwayat: riwayat,
    );
  }

  Future<void> _catat(String jenis, num jumlah,
      {Map<String, dynamic>? extra}) async {
    final uid = _user?.uid;
    if (uid == null || _saving) return;
    setState(() => _saving = true);
    try {
      final entri = <String, dynamic>{
        'jenis': jenis,
        'jumlah': jumlah,
        'waktu': Timestamp.now(),
        ...?extra,
      };
      await _db
          .collection('users')
          .doc(uid)
          .collection('log')
          .doc(_key(DateTime.now()))
          .set({
        jenis: FieldValue.increment(jumlah),
        'riwayat': FieldValue.arrayUnion([entri]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true)).timeout(const Duration(seconds: 10));
      Get.snackbar('Tersimpan', 'Catatan berhasil ditambahkan.',
          snackPosition: SnackPosition.BOTTOM,
          duration: const Duration(seconds: 2));
    } catch (_) {
      Get.snackbar('Gagal menyimpan',
          'Periksa koneksi internet atau aturan Firestore.',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _konfirmasiHapus(Map<String, dynamic> e) {
    Get.defaultDialog(
      title: 'Hapus catatan?',
      middleText: 'Catatan ini akan dihapus dan total hari ini dikurangi.',
      textConfirm: 'Hapus',
      textCancel: 'Batal',
      confirmTextColor: Colors.white,
      buttonColor: Colors.redAccent,
      onConfirm: () {
        Get.back();
        _hapus(e);
      },
    );
  }

  Future<void> _hapus(Map<String, dynamic> e) async {
    final uid = _user?.uid;
    final jenis = e['jenis'] as String?;
    final jumlah = e['jumlah'] as num?;
    if (uid == null || jenis == null || jumlah == null) return;
    try {
      await _db
          .collection('users')
          .doc(uid)
          .collection('log')
          .doc(_key(DateTime.now()))
          .set({
        jenis: FieldValue.increment(-jumlah),
        'riwayat': FieldValue.arrayRemove([e]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      Get.snackbar('Gagal', 'Catatan tidak bisa dihapus.',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  // ───────────────────────── MOTIVASI & NOTIF ─────────────────────────

  (String, String) _motivasi(_Vm vm) {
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

  List<String> _reminders(_Vm vm) {
    final r = <String>[];
    final t = vm.today;
    if (!vm.airDone) {
      r.add(
          'Air minum baru ${(vm.airPct * 100).round()}%. Sisa ${_ribuan(vm.tAir - t.air)} ml lagi.');
    }
    if (!vm.olahragaDone) {
      r.add(t.olahraga == 0
          ? 'Kamu belum olahraga hari ini. Target ${vm.tOlahraga} menit.'
          : 'Olahraga ${t.olahraga} dari ${vm.tOlahraga} menit. Sedikit lagi!');
    }
    if (!vm.tidurDone) {
      r.add(t.tidur == 0
          ? 'Belum ada catatan tidur. Target ${_fmtJam(vm.tTidur)}.'
          : 'Tidur baru ${_fmtJam(t.tidur)} dari target ${_fmtJam(vm.tTidur)}.');
    }
    return r;
  }

  void _showNotif(_Vm vm) {
    final r = _reminders(vm);
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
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
              Text('Pengingat', style: _t(18, w: FontWeight.w800)),
              const SizedBox(height: 12),
              if (r.isEmpty)
                Text('Hebat! Tidak ada pengingat, semua target hari ini tercapai. 🎉',
                    style: _t(13, color: SK.muted))
              else
                for (final s in r)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notifications_active_outlined,
                            size: 18, color: SK.primary),
                        const SizedBox(width: 10),
                        Expanded(child: Text(s, style: _t(13))),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── BUILD ─────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBody: true,
      bottomNavigationBar: _bottomNav(),
      body: SkPage(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _body(),
          ),
        ),
      ),
    );
  }

  Widget _body() {
    if (_userStream == null || _weekStream == null) {
      return Center(
        child: Text('Sesi berakhir. Silakan masuk kembali.',
            style: _t(13, color: SK.muted)),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _userStream,
      builder: (context, userSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _weekStream,
          builder: (context, weekSnap) {
            if (weekSnap.hasError) {
              return _errorBox('${weekSnap.error}');
            }
            if (!userSnap.hasData && !weekSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final vm = _buildVm(
              userSnap.data?.data() ?? <String, dynamic>{},
              weekSnap.data,
            );
            return IndexedStack(
              index: _tab,
              children: [
                _berandaTab(vm),
                _progresTab(vm),
                _placeholderTab(Icons.calendar_month_outlined, 'Jadwal',
                    'Jadwal kegiatan sehatmu akan muncul di sini.'),
                _profilTab(vm),
              ],
            );
          },
        );
      },
    );
  }

  Widget _errorBox(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: _cardDecoration,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 32),
              const SizedBox(height: 8),
              Text('Gagal memuat data', style: _t(15, w: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(msg,
                  textAlign: TextAlign.center,
                  style: _t(11, color: SK.muted)),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────────────────── TAB BERANDA ─────────────────────────

  Widget _berandaTab(_Vm vm) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(vm),
          const SizedBox(height: 20),
          Text('Ringkasan Hari Ini', style: _t(16, w: FontWeight.w800)),
          const SizedBox(height: 10),
          _ringkasanRow(vm),
          const SizedBox(height: 20),
          Container(key: _trackerKey, child: _trackerSection(vm)),
          const SizedBox(height: 16),
          _pencapaianCard(vm),
          const SizedBox(height: 16),
          _chartCard(vm),
          const SizedBox(height: 16),
          _motivasiCard(vm),
        ],
      ),
    );
  }

  Widget _header(_Vm vm) {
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
                  Text('Halo, ${vm.first}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(24, w: FontWeight.w800, ls: -0.4)),
                  const SizedBox(height: 2),
                  Text('Yuk, jaga kesehatanmu hari ini.',
                      style: _t(12, color: SK.muted)),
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
                    child: const Icon(Icons.notifications_none_rounded,
                        color: SK.navy, size: 22),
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
                          border: Border.all(color: Colors.white, width: 1.5),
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
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: SK.primaryContainer),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.calendar_today_rounded,
                  size: 14, color: SK.primary),
              const SizedBox(width: 6),
              Text(_tanggal(DateTime.now()),
                  style: _t(12, w: FontWeight.w700)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _avatar(_Vm vm, double size) {
    final huruf = vm.nama.isNotEmpty ? vm.nama[0].toUpperCase() : '?';
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [SK.primary, SK.primary.withValues(alpha: 0.6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Text(huruf,
          style: _t(size * 0.4, w: FontWeight.w800, color: Colors.white)),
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

  // ── Ringkasan 3 kartu ──

  Widget _ringkasanRow(_Vm vm) {
    final t = vm.today;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _ringkasanCard(
            icon: Icons.water_drop_rounded,
            label: 'Air Minum',
            nilai: '${_ribuan(t.air)} ml',
            sub: 'dari ${_ribuan(vm.tAir)} ml',
            pct: vm.airPct,
            colors: _cAir,
            onDetail: () => _keTracker(0),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ringkasanCard(
            icon: Icons.directions_run_rounded,
            label: 'Olahraga',
            nilai: '${t.olahraga} mnt',
            sub: 'target ${vm.tOlahraga} mnt',
            pct: vm.olahragaPct,
            colors: _cOlahraga,
            onDetail: () => _keTracker(1),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _ringkasanCard(
            icon: Icons.bedtime_rounded,
            label: 'Tidur',
            nilai: _fmtJam(t.tidur),
            sub: 'target ${_fmtJam(vm.tTidur)}',
            pct: vm.tidurPct,
            colors: _cTidur,
            onDetail: () => _keTracker(2),
          ),
        ),
      ],
    );
  }

  Widget _ringkasanCard({
    required IconData icon,
    required String label,
    required String nilai,
    required String sub,
    required double pct,
    required List<Color> colors,
    required VoidCallback onDetail,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white),
        boxShadow: SK.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: colors.first),
              const SizedBox(width: 4),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11, w: FontWeight.w700)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: 62,
            height: 62,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(62, 62),
                  painter: _RingPainter(
                    progress: pct,
                    track: const Color(0xFFDCE2EC),
                    colors: colors,
                    stroke: 7,
                  ),
                ),
                Text('${(pct * 100).round()}%',
                    style: _t(12, w: FontWeight.w800, color: colors.first)),
              ],
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(nilai, style: _t(13, w: FontWeight.w800)),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(sub, style: _t(10, color: SK.muted)),
          ),
          const SizedBox(height: 8),
          GestureDetector(
            onTap: onDetail,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: colors.first.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              alignment: Alignment.center,
              child: Text('Detail',
                  style: _t(11, w: FontWeight.w700, color: colors.first)),
            ),
          ),
        ],
      ),
    );
  }

  // ── Tracker 3 tab ──

  Widget _trackerSection(_Vm vm) {
    const tabs = <(IconData, String)>[
      (Icons.water_drop_rounded, 'Air Minum'),
      (Icons.directions_run_rounded, 'Olahraga'),
      (Icons.bedtime_rounded, 'Tidur'),
    ];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tracker Kebiasaan', style: _t(16, w: FontWeight.w800)),
          const SizedBox(height: 12),
          Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == 2 ? 0 : 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _habit = i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: _habit == i
                              ? SK.primary
                              : SK.primaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(tabs[i].$1,
                                size: 15,
                                color: _habit == i ? Colors.white : SK.primary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                tabs[i].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _t(11,
                                    w: FontWeight.w700,
                                    color: _habit == i
                                        ? Colors.white
                                        : SK.navy),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          // maintainState: posisi wheel & input tidak reset saat pindah tab
          Visibility(
              visible: _habit == 0,
              maintainState: true,
              child: _airTracker(vm)),
          Visibility(
              visible: _habit == 1,
              maintainState: true,
              child: _olahragaTracker(vm)),
          Visibility(
              visible: _habit == 2,
              maintainState: true,
              child: _tidurTracker(vm)),
        ],
      ),
    );
  }

  // ── Tracker AIR ──

  Widget _airTracker(_Vm vm) {
    final air = vm.today.air;
    final sisa = vm.tAir - air;
    return Column(
      children: [
        SizedBox(
          width: 190,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size(190, 190),
                painter: _RingPainter(
                  progress: vm.airPct,
                  track: const Color(0xFFDCE2EC),
                  colors: _cAir,
                  stroke: 14,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.water_drop_rounded,
                      color: SK.primary, size: 26),
                  const SizedBox(height: 2),
                  Text('${_ribuan(air)} ml',
                      style: _t(24, w: FontWeight.w800, ls: -0.3)),
                  Text('dari ${_ribuan(vm.tAir)} ml',
                      style: _t(12, color: SK.muted)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        _pill(
          sisa > 0
              ? '${(vm.airPct * 100).round()}% • sisa ${_ribuan(sisa)} ml lagi'
              : 'Target air minum tercapai 🎉',
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          decoration: BoxDecoration(
            color: SK.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            children: [
              Text('Pilih takaran', style: _t(11, w: FontWeight.w700, color: SK.muted)),
              const SizedBox(height: 4),
              SizedBox(
                height: 120,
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
                      controller: _airCtrl,
                      itemExtent: 40,
                      diameterRatio: 1.7,
                      perspective: 0.004,
                      physics: const FixedExtentScrollPhysics(),
                      onSelectedItemChanged: (i) =>
                          setState(() => _selAir = _takaran[i]),
                      childDelegate: ListWheelChildBuilderDelegate(
                        childCount: _takaran.length,
                        builder: (context, i) {
                          final sel = _takaran[i] == _selAir;
                          return Center(
                            child: Text(
                              '${_takaran[i]} ml',
                              style: sel
                                  ? _t(24, w: FontWeight.w800, color: SK.primary)
                                  : _t(15, w: FontWeight.w600, color: SK.muted),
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
                        setState(() => _selAir = v);
                        _airCtrl.animateToItem(
                          v ~/ 50 - 1,
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        );
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: _selAir == v
                              ? SK.primary
                              : Colors.white.withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: _selAir == v ? null : SK.cardShadow,
                        ),
                        child: Text('+$v ml',
                            style: _t(12,
                                w: FontWeight.w700,
                                color: _selAir == v ? Colors.white : SK.navy)),
                      ),
                    ),
                    if (v != 500) const SizedBox(width: 8),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _aksiButton(
          label: 'Tambah Minum',
          trailing: '+$_selAir ml',
          icon: Icons.add_rounded,
          colors: _cAir,
          onTap: () => _catat('air', _selAir),
        ),
        const SizedBox(height: 16),
        _riwayatHariIni(vm, 'air', 'Belum ada catatan minum hari ini.'),
      ],
    );
  }

  // ── Tracker OLAHRAGA ──

  Widget _olahragaTracker(_Vm vm) {
    final menit = vm.today.olahraga;
    final jenis = _jenisOlahraga[_jenisIdx];
    final kkal = (_durasi * jenis.kkalPerMenit).round();
    final totalKkal = vm.riwayat
        .where((e) => e['jenis'] == 'olahraga')
        .fold<int>(0, (s, e) {
      final n = e['nama'];
      final j = _jenisOlahraga.where((x) => x.nama == n);
      final f = j.isEmpty ? 5 : j.first.kkalPerMenit;
      return s + (((e['jumlah'] as num?) ?? 0) * f).round();
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroCard(
          colors: _cOlahraga,
          icon: Icons.local_fire_department_rounded,
          judul: 'Olahraga hari ini',
          nilai: '$menit menit',
          target: 'Target: ${vm.tOlahraga} menit',
          pct: vm.olahragaPct,
          status: vm.olahragaDone
              ? 'Target tercapai 🎉'
              : 'Sisa ${vm.tOlahraga - menit} menit lagi',
          extra: '≈ $totalKkal kkal terbakar',
        ),
        const SizedBox(height: 16),
        Text('Jenis olahraga', style: _t(13, w: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var i = 0; i < _jenisOlahraga.length; i++)
              GestureDetector(
                onTap: () => setState(() => _jenisIdx = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: _jenisIdx == i
                        ? _cOlahraga.first
                        : Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: _jenisIdx == i ? null : SK.cardShadow,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_jenisOlahraga[i].icon,
                          size: 16,
                          color: _jenisIdx == i ? Colors.white : SK.primary),
                      const SizedBox(width: 6),
                      Text(_jenisOlahraga[i].nama,
                          style: _t(12,
                              w: FontWeight.w700,
                              color:
                              _jenisIdx == i ? Colors.white : SK.navy)),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Durasi', style: _t(13, w: FontWeight.w700)),
            Text('${_durasi.round()} menit',
                style: _t(14, w: FontWeight.w800, color: _cOlahraga.first)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: _cOlahraga.first,
            inactiveTrackColor: const Color(0xFFDCE2EC),
            thumbColor: _cOlahraga.first,
            overlayColor: _cOlahraga.first.withValues(alpha: 0.15),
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
        Text('Perkiraan ±$kkal kkal terbakar',
            style: _t(11, color: SK.muted)),
        const SizedBox(height: 14),
        _aksiButton(
          label: 'Catat Olahraga',
          trailing: '+${_durasi.round()} mnt',
          icon: Icons.add_rounded,
          colors: _cOlahraga,
          onTap: () => _catat('olahraga', _durasi.round(),
              extra: {'nama': jenis.nama}),
        ),
        const SizedBox(height: 16),
        _riwayatHariIni(vm, 'olahraga', 'Belum ada catatan olahraga hari ini.'),
      ],
    );
  }

  // ── Tracker TIDUR ──

  Widget _tidurTracker(_Vm vm) {
    final jam = vm.today.tidur;
    final kurang = vm.tTidur - jam;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heroCard(
          colors: _cTidur,
          icon: Icons.bedtime_rounded,
          judul: 'Tidur hari ini',
          nilai: _fmtJam(jam),
          target: 'Target: ${_fmtJam(vm.tTidur)}',
          pct: vm.tidurPct,
          status: vm.tidurDone
              ? 'Tidurmu sudah cukup 🎉'
              : 'Kurang ${_fmtJam(kurang)} lagi',
          extra: 'Rekomendasi dewasa: 7–9 jam per hari',
        ),
        const SizedBox(height: 16),
        Text('Durasi tidur yang dicatat', style: _t(13, w: FontWeight.w700)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: _cTidur.first.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _stepBtn(Icons.remove_rounded, () {
                if (_tidurJam > 0.5) setState(() => _tidurJam -= 0.5);
              }),
              SizedBox(
                width: 140,
                child: Column(
                  children: [
                    Text(_fmtJam(_tidurJam),
                        style: _t(26,
                            w: FontWeight.w800, color: _cTidur.first)),
                    Text('geser dengan tombol ±30 mnt',
                        style: _t(10, color: SK.muted)),
                  ],
                ),
              ),
              _stepBtn(Icons.add_rounded, () {
                if (_tidurJam < 12) setState(() => _tidurJam += 0.5);
              }),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('Kualitas tidur', style: _t(13, w: FontWeight.w700)),
        const SizedBox(height: 8),
        Row(
          children: [
            for (var i = 0; i < _kualitasTidur.length; i++)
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
                            ? _cTidur.first
                            : Colors.white.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: _kualitas == i ? null : SK.cardShadow,
                      ),
                      child: Text(_kualitasTidur[i],
                          style: _t(11,
                              w: FontWeight.w700,
                              color: _kualitas == i ? Colors.white : SK.navy)),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),
        _aksiButton(
          label: 'Catat Tidur',
          trailing: '+${_fmtJam(_tidurJam)}',
          icon: Icons.add_rounded,
          colors: _cTidur,
          onTap: () => _catat('tidur', _tidurJam,
              extra: {'kualitas': _kualitasTidur[_kualitas]}),
        ),
        const SizedBox(height: 16),
        _riwayatHariIni(vm, 'tidur', 'Belum ada catatan tidur hari ini.'),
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
        child: Icon(icon, color: _cTidur.first),
      ),
    );
  }

  // ── Komponen tracker bersama ──

  Widget _heroCard({
    required List<Color> colors,
    required IconData icon,
    required String judul,
    required String nilai,
    required String target,
    required double pct,
    required String status,
    required String extra,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.3),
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
                    Text(judul,
                        style: _t(12, w: FontWeight.w600, color: Colors.white70)),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(nilai,
                          style: _t(34,
                              w: FontWeight.w800,
                              color: Colors.white,
                              ls: -0.8)),
                    ),
                    Text(target,
                        style: _t(12, w: FontWeight.w500, color: Colors.white70)),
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
                child: Icon(icon, size: 36, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _bar(pct,
              track: Colors.white.withValues(alpha: 0.25),
              fill: Colors.white,
              height: 8),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(status,
                    style: _t(12, w: FontWeight.w700, color: Colors.white)),
              ),
              Text('${(pct * 100).round()}%',
                  style: _t(13, w: FontWeight.w800, color: Colors.white)),
            ],
          ),
          const SizedBox(height: 4),
          Text(extra, style: _t(11, color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _pill(String teks) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: SK.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(teks,
          style: _t(11, w: FontWeight.w700, color: SK.primary)),
    );
  }

  Widget _aksiButton({
    required String label,
    required String trailing,
    required IconData icon,
    required List<Color> colors,
    required VoidCallback onTap,
  }) {
    return Opacity(
      opacity: _saving ? 0.6 : 1,
      child: GestureDetector(
        onTap: _saving ? null : onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(40),
            boxShadow: SK.cardShadow,
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: _saving
                    ? const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                      strokeWidth: 2.5, color: Colors.white),
                )
                    : Icon(icon, color: Colors.white),
              ),
              Expanded(
                child: Center(
                  child: Text(label, style: _t(14, w: FontWeight.w800)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Text(trailing,
                    style: _t(12, w: FontWeight.w700, color: colors.first)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _riwayatHariIni(_Vm vm, String jenis, String kosong) {
    final list = vm.riwayat.where((e) => e['jenis'] == jenis).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Riwayat hari ini', style: _t(14, w: FontWeight.w800)),
            Text('${list.length} catatan',
                style: _t(11, color: SK.muted)),
          ],
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: SK.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(kosong,
                textAlign: TextAlign.center,
                style: _t(12, color: SK.muted)),
          )
        else
          for (final e in list) _riwayatTile(e),
      ],
    );
  }

  Widget _riwayatTile(Map<String, dynamic> e) {
    final jenis = (e['jenis'] ?? '') as String;
    final jumlah = (e['jumlah'] as num?) ?? 0;
    late final IconData icon;
    late final String judul;
    String? sub;
    late final Color warna;
    if (jenis == 'air') {
      icon = Icons.water_drop_rounded;
      judul = '${_ribuan(jumlah.toInt())} ml';
      warna = _cAir.first;
    } else if (jenis == 'olahraga') {
      icon = Icons.directions_run_rounded;
      judul = '${jumlah.toInt()} menit';
      sub = (e['nama'] ?? 'Olahraga').toString();
      warna = _cOlahraga.first;
    } else {
      icon = Icons.bedtime_rounded;
      judul = _fmtJam(jumlah.toDouble());
      sub = e['kualitas']?.toString();
      warna = _cTidur.first;
    }
    final waktu = e['waktu'] is Timestamp ? e['waktu'] as Timestamp : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: SK.primaryContainer.withValues(alpha: 0.6)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: warna),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(judul, style: _t(13, w: FontWeight.w700)),
                  if (sub != null)
                    Text(sub, style: _t(11, color: SK.muted)),
                ],
              ),
            ),
            Text(_jam(waktu), style: _t(12, w: FontWeight.w600, color: SK.muted)),
            const SizedBox(width: 4),
            GestureDetector(
              onTap: () => _konfirmasiHapus(e),
              child: const Padding(
                padding: EdgeInsets.all(4),
                child: Icon(Icons.close_rounded, size: 16, color: SK.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Aktivitas hari ini (pencapaian) ──

  Widget _pencapaianCard(_Vm vm) {
    final items = <(String, bool, IconData)>[
      ('Air minum', vm.airDone, Icons.water_drop_rounded),
      ('Olahraga', vm.olahragaDone, Icons.directions_run_rounded),
      ('Tidur', vm.tidurDone, Icons.bedtime_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: SK.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.task_alt_rounded, color: SK.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Aktivitas Hari Ini',
                        style: _t(15, w: FontWeight.w800)),
                    Text('${vm.selesai} dari 3 kebiasaan tercapai',
                        style: _t(11, color: SK.muted)),
                  ],
                ),
              ),
              Text('${(vm.avgPct * 100).round()}%',
                  style: _t(22, w: FontWeight.w800, color: SK.primary)),
            ],
          ),
          const SizedBox(height: 14),
          _bar(vm.avgPct,
              track: SK.primaryContainer, fill: SK.primary, height: 10, thumb: true),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _statBox('Tercapai', '${vm.selesai}', const Color(0xFF15803D)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _statBox(
                    'Belum tercapai', '${3 - vm.selesai}', const Color(0xFFB45309)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final it in items)
                Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: it.$2
                        ? const Color(0xFF15803D).withValues(alpha: 0.1)
                        : SK.muted.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        it.$2
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: 14,
                        color: it.$2 ? const Color(0xFF15803D) : SK.muted,
                      ),
                      const SizedBox(width: 5),
                      Text(it.$1,
                          style: _t(11,
                              w: FontWeight.w700,
                              color: it.$2
                                  ? const Color(0xFF15803D)
                                  : SK.muted)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBox(String label, String nilai, Color warna) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: warna.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(nilai, style: _t(20, w: FontWeight.w800, color: warna)),
          Text(label, style: _t(11, w: FontWeight.w600, color: SK.muted)),
        ],
      ),
    );
  }

  // ── Grafik 7 hari ──

  Widget _chartCard(_Vm vm) {
    const labels = ['Air', 'Olahraga', 'Tidur'];
    final colors = [_cAir, _cOlahraga, _cTidur][_chart];
    double val(_Day d) =>
        _chart == 0 ? d.air.toDouble() : _chart == 1 ? d.olahraga.toDouble() : d.tidur;
    final target = _chart == 0
        ? vm.tAir.toDouble()
        : _chart == 1
        ? vm.tOlahraga.toDouble()
        : vm.tTidur;
    String fmt(double v) {
      if (v <= 0) return '0';
      if (_chart == 0) return (v / 1000).toStringAsFixed(1);
      return _fmtNum(double.parse(v.toStringAsFixed(1)));
    }

    final unit = _chart == 0 ? 'liter' : _chart == 1 ? 'menit' : 'jam';
    var maxV = target;
    var sum = 0.0;
    for (final d in vm.days) {
      final v = val(d);
      sum += v;
      if (v > maxV) maxV = v;
    }
    final avg = sum / vm.days.length;
    const maxBar = 100.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Grafik 7 Hari Terakhir', style: _t(16, w: FontWeight.w800)),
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
                        style: _t(11,
                            w: FontWeight.w700,
                            color: _chart == i ? Colors.white : SK.navy)),
                  ),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < vm.days.length; i++)
                  Expanded(
                    child: Builder(builder: (context) {
                      final d = vm.days[i];
                      final v = val(d);
                      final isToday = i == vm.days.length - 1;
                      final capai = v >= target && target > 0;
                      final h = maxV <= 0 ? 0.0 : (v / maxV) * maxBar;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(fmt(v),
                              style: _t(10,
                                  w: FontWeight.w700,
                                  color: isToday ? colors.first : SK.muted)),
                          const SizedBox(height: 4),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 400),
                            curve: Curves.easeOutCubic,
                            width: 20,
                            height: h < 4 ? 4 : h,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: capai || isToday
                                    ? [colors.last, colors.first]
                                    : [
                                  colors.last.withValues(alpha: 0.45),
                                  colors.first.withValues(alpha: 0.45)
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _hariPendek[d.date.weekday - 1],
                            style: _t(10,
                                w: isToday ? FontWeight.w800 : FontWeight.w600,
                                color: isToday ? colors.first : SK.muted),
                          ),
                        ],
                      );
                    }),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Target: ${fmt(target)} $unit/hari',
                  style: _t(11, color: SK.muted)),
              Text('Rata-rata: ${fmt(avg)} $unit',
                  style: _t(11, w: FontWeight.w700, color: colors.first)),
            ],
          ),
        ],
      ),
    );
  }

  // ── Motivasi ──

  Widget _motivasiCard(_Vm vm) {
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
            child: Text(m.$1, style: const TextStyle(fontSize: 24)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Motivasi Hari Ini',
                    style: _t(12, w: FontWeight.w800, color: SK.primary)),
                const SizedBox(height: 4),
                Text(m.$2,
                    style: _t(13, w: FontWeight.w600, color: SK.onPrimaryContainer)
                        .copyWith(height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Progress bar; [thumb] = true menambah bulatan di ujung.
  Widget _bar(
      double value, {
        required Color track,
        required Color fill,
        double height = 8,
        bool thumb = false,
      }) {
    final v = value.clamp(0.0, 1.0).toDouble();
    return LayoutBuilder(builder: (context, box) {
      final w = box.maxWidth;
      final x = w * v;
      const thumbSize = 22.0;
      return SizedBox(
        height: thumb ? thumbSize : height,
        child: Stack(
          alignment: Alignment.centerLeft,
          clipBehavior: Clip.none,
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: track,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOutCubic,
              width: x,
              height: height,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(height),
              ),
            ),
            if (thumb)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeOutCubic,
                left: (x - thumbSize / 2).clamp(0.0, w - thumbSize).toDouble(),
                child: Container(
                  width: thumbSize,
                  height: thumbSize,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: fill, width: 4),
                    boxShadow: SK.cardShadow,
                  ),
                ),
              ),
          ],
        ),
      );
    });
  }

  // ───────────────────────── TAB PROGRES ─────────────────────────

  Widget _progresTab(_Vm vm) {
    final days = vm.days.reversed.toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Progres', style: _t(24, w: FontWeight.w800, ls: -0.3)),
          const SizedBox(height: 4),
          Text('Perkembangan kebiasaan sehatmu minggu ini.',
              style: _t(12, color: SK.muted)),
          const SizedBox(height: 16),
          _chartCard(vm),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Riwayat 7 Hari', style: _t(16, w: FontWeight.w800)),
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
      ),
    );
  }

  Widget _hariRow(_Vm vm, _Day d, bool today) {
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
              Text(today ? 'Hari ini' : _hari[d.date.weekday - 1],
                  style: _t(12, w: FontWeight.w800)),
              Text('${d.date.day} ${_bulan[d.date.month - 1].substring(0, 3)}',
                  style: _t(10, color: SK.muted)),
            ],
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 10,
            runSpacing: 2,
            children: [
              _mini(Icons.water_drop_rounded,
                  '${(d.air / 1000).toStringAsFixed(1)} L', _cAir.first),
              _mini(Icons.directions_run_rounded, '${d.olahraga} mnt',
                  _cOlahraga.first),
              _mini(Icons.bedtime_rounded, _fmtJam(d.tidur), _cTidur.first),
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
              style: _t(11,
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
        Text(teks, style: _t(11, w: FontWeight.w600)),
      ],
    );
  }

  // ───────────────────────── TAB LAIN ─────────────────────────

  Widget _placeholderTab(IconData icon, String judul, String sub) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: SK.primaryContainer.withValues(alpha: 0.8),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: SK.primary),
            ),
            const SizedBox(height: 16),
            Text(judul, style: _t(18, w: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(sub,
                textAlign: TextAlign.center, style: _t(13, color: SK.muted)),
          ],
        ),
      ),
    );
  }

  Widget _profilTab(_Vm vm) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Profil', style: _t(24, w: FontWeight.w800, ls: -0.3)),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: _cardDecoration,
            child: Column(
              children: [
                _avatar(vm, 76),
                const SizedBox(height: 12),
                Text(vm.nama, style: _t(18, w: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(_user?.email ?? '-', style: _t(13, color: SK.muted)),
                if (vm.usia != null) ...[
                  const SizedBox(height: 2),
                  Text('${vm.usia} tahun', style: _t(12, color: SK.muted)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: _cardDecoration,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Target Harian', style: _t(15, w: FontWeight.w800)),
                const SizedBox(height: 12),
                _targetRow(Icons.water_drop_rounded, 'Air minum',
                    '${_ribuan(vm.tAir)} ml', _cAir.first),
                const SizedBox(height: 10),
                _targetRow(Icons.directions_run_rounded, 'Olahraga',
                    '${vm.tOlahraga} menit', _cOlahraga.first),
                const SizedBox(height: 10),
                _targetRow(Icons.bedtime_rounded, 'Tidur',
                    _fmtJam(vm.tTidur), _cTidur.first),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout_rounded, size: 18),
              label: Text('Keluar', style: _t(14, w: FontWeight.w700)),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.redAccent,
                side: const BorderSide(color: Colors.redAccent),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _targetRow(IconData icon, String label, String nilai, Color c) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: c.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 18, color: c),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(label, style: _t(13, w: FontWeight.w600))),
        Text(nilai, style: _t(13, w: FontWeight.w800, color: c)),
      ],
    );
  }

  // ───────────────────────── BOTTOM NAV ─────────────────────────

  Widget _bottomNav() {
    const items = <(IconData, String)>[
      (Icons.home_rounded, 'Beranda'),
      (Icons.bar_chart_rounded, 'Progres'),
      (Icons.calendar_month_outlined, 'Jadwal'),
      (Icons.person_outline_rounded, 'Profil'),
    ];

    return SafeArea(
      top: false,
      child: Center(
        heightFactor: 1,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 400),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
                    onTap: () => setState(() => _tab = i),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            color: _tab == i ? SK.primary : Colors.transparent,
                            shape: BoxShape.circle,
                            boxShadow: _tab == i
                                ? [
                              BoxShadow(
                                color: SK.primary.withValues(alpha: 0.35),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ]
                                : null,
                          ),
                          child: Icon(
                            items[i].$1,
                            size: 24,
                            color: _tab == i ? Colors.white : SK.muted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          items[i].$2,
                          style: _t(11,
                              w: _tab == i ? FontWeight.w800 : FontWeight.w600,
                              color: _tab == i ? SK.primary : SK.muted),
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

// ───────────────────────── MODEL TAMPILAN ─────────────────────────

class _Day {
  final DateTime date;
  final int air;
  final int olahraga;
  final double tidur;
  const _Day({
    required this.date,
    required this.air,
    required this.olahraga,
    required this.tidur,
  });
}

class _Vm {
  final String nama;
  final String foto;
  final int? usia;
  final int tAir;
  final int tOlahraga;
  final double tTidur;
  final List<_Day> days; // 7 hari, terakhir = hari ini
  final List<Map<String, dynamic>> riwayat; // catatan hari ini (terbaru dulu)

  const _Vm({
    required this.nama,
    required this.foto,
    required this.usia,
    required this.tAir,
    required this.tOlahraga,
    required this.tTidur,
    required this.days,
    required this.riwayat,
  });

  _Day get today => days.last;

  String get first {
    final n = nama.trim();
    return n.isEmpty ? 'Pengguna' : n.split(' ').first;
  }

  double _p(num v, num t) =>
      t <= 0 ? 0.0 : (v / t).clamp(0.0, 1.0).toDouble();

  double get airPct => _p(today.air, tAir);
  double get olahragaPct => _p(today.olahraga, tOlahraga);
  double get tidurPct => _p(today.tidur, tTidur);

  bool get airDone => today.air >= tAir;
  bool get olahragaDone => today.olahraga >= tOlahraga;
  bool get tidurDone => today.tidur >= tTidur;

  int get selesai =>
      [airDone, olahragaDone, tidurDone].where((e) => e).length;

  double get avgPct => (airPct + olahragaPct + tidurPct) / 3;
}

// ───────────────────────── PAINTER ─────────────────────────

class _RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final List<Color> colors;
  final double stroke;

  _RingPainter({
    required this.progress,
    required this.track,
    required this.colors,
    required this.stroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset(stroke / 2, stroke / 2) &
    Size(size.width - stroke, size.height - stroke);

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, 6.283185307179586, false, trackPaint);

    final p = progress.clamp(0.0, 1.0).toDouble();
    if (p <= 0) return;

    final fillPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: colors,
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(rect);
    canvas.drawArc(rect, -1.5707963267948966, 6.283185307179586 * p, false,
        fillPaint);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
          old.track != track ||
          old.stroke != stroke ||
          old.colors != colors;
}