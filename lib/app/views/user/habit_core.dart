import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../theme/sehatku_ui.dart';

// =============================================================================
// KONSTANTA
// =============================================================================

class Habit {
  Habit._();

  static const defAir = 2100; // ml
  static const defOlahraga = 30; // menit
  static const defTidur = 8.0; // jam

  static const hari = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];
  static const hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
  static const bulan = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const cAir = [Color(0xFF1F5BC0), Color(0xFF5FA0F0)];
  static const cOlahraga = [Color(0xFF0284C7), Color(0xFF38BDF8)];
  static const cTidur = [Color(0xFF3B3FA8), Color(0xFF6C7CF0)];
}

class JenisOlahraga {
  final String nama;
  final IconData icon;
  final int kkalPerMenit;
  const JenisOlahraga(this.nama, this.icon, this.kkalPerMenit);
}

const kJenisOlahraga = <JenisOlahraga>[
  JenisOlahraga('Jalan Kaki', Icons.directions_walk_rounded, 4),
  JenisOlahraga('Lari', Icons.directions_run_rounded, 10),
  JenisOlahraga('Bersepeda', Icons.pedal_bike_rounded, 7),
  JenisOlahraga('Yoga', Icons.self_improvement_rounded, 3),
  JenisOlahraga('Renang', Icons.pool_rounded, 8),
  JenisOlahraga('Gym', Icons.fitness_center_rounded, 6),
];

int kkalPerMenit(String? nama) {
  for (final j in kJenisOlahraga) {
    if (j.nama == nama) return j.kkalPerMenit;
  }
  return 5;
}

const kKualitasTidur = ['Kurang nyenyak', 'Cukup', 'Nyenyak'];

// =============================================================================
// HELPER FORMAT
// =============================================================================

TextStyle hs(
  double size, {
  FontWeight w = FontWeight.w500,
  Color color = SK.navy,
  double? ls,
}) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: w,
    color: color,
    letterSpacing: ls,
  );
}

String ribuan(int n) {
  final s = n.abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return n < 0 ? '-$b' : b.toString();
}

String fmtNum(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

String fmtJam(double h) {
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

DateTime dayOffset(int off) {
  final n = DateTime.now();
  return DateTime(n.year, n.month, n.day + off);
}

String dayKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String tanggalPanjang(DateTime d) =>
    '${Habit.hari[d.weekday - 1]}, ${d.day} ${Habit.bulan[d.month - 1]} ${d.year}';

String jamDari(Timestamp? t) {
  if (t == null) return '--:--';
  final d = t.toDate();
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

// =============================================================================
// MODEL
// =============================================================================

class HabitDay {
  final DateTime date;
  final int air;
  final int olahraga;
  final double tidur;
  const HabitDay({
    required this.date,
    required this.air,
    required this.olahraga,
    required this.tidur,
  });
}

class HabitVm {
  final String nama;
  final String foto;
  final int? usia;
  final int tAir;
  final int tOlahraga;
  final double tTidur;
  final List<HabitDay> days; // 7 hari, terakhir = hari ini
  final List<Map<String, dynamic>> riwayat; // catatan hari ini (terbaru dulu)

  const HabitVm({
    required this.nama,
    required this.foto,
    required this.usia,
    required this.tAir,
    required this.tOlahraga,
    required this.tTidur,
    required this.days,
    required this.riwayat,
  });

  HabitDay get today => days.last;

  String get first {
    final n = nama.trim();
    return n.isEmpty ? 'Pengguna' : n.split(' ').first;
  }

  double _p(num v, num t) => t <= 0 ? 0.0 : (v / t).clamp(0.0, 1.0).toDouble();

  double get airPct => _p(today.air, tAir);
  double get olahragaPct => _p(today.olahraga, tOlahraga);
  double get tidurPct => _p(today.tidur, tTidur);

  bool get airDone => today.air >= tAir;
  bool get olahragaDone => today.olahraga >= tOlahraga;
  bool get tidurDone => today.tidur >= tTidur;

  int get selesai => [airDone, olahragaDone, tidurDone].where((e) => e).length;
  double get avgPct => (airPct + olahragaPct + tidurPct) / 3;

  /// Perkiraan kalori terbakar dari catatan olahraga hari ini.
  int get kkalHariIni {
    var total = 0;
    for (final e in riwayat) {
      if (e['jenis'] != 'olahraga') continue;
      final menit = (e['jumlah'] as num?) ?? 0;
      total += (menit * kkalPerMenit(e['nama']?.toString())).round();
    }
    return total;
  }

  int get sesiOlahragaHariIni =>
      riwayat.where((e) => e['jenis'] == 'olahraga').length;
}

// =============================================================================
// SERVICE FIRESTORE
//   users/{uid}                  : nama, usia, fotoUrl?, targetAir?, targetOlahraga?, targetTidur?
//   users/{uid}/log/{yyyy-MM-dd} : air, olahraga, tidur, riwayat[], updatedAt
// =============================================================================

class HabitService {
  HabitService._();

  static final _db = FirebaseFirestore.instance;

  static User? get user => FirebaseAuth.instance.currentUser;

  static DocumentReference<Map<String, dynamic>>? get _userRef {
    final uid = user?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  static Stream<DocumentSnapshot<Map<String, dynamic>>>? userStream() =>
      _userRef?.snapshots();

  static Stream<QuerySnapshot<Map<String, dynamic>>>? weekStream() => _userRef
      ?.collection('log')
      .where(
        FieldPath.documentId,
        isGreaterThanOrEqualTo: dayKey(dayOffset(-6)),
      )
      .snapshots();

  static HabitVm buildVm(
    Map<String, dynamic> u,
    QuerySnapshot<Map<String, dynamic>>? week,
  ) {
    final byKey = <String, Map<String, dynamic>>{
      for (final d
          in week?.docs ?? <QueryDocumentSnapshot<Map<String, dynamic>>>[])
        d.id: d.data(),
    };

    final days = List<HabitDay>.generate(7, (i) {
      final date = dayOffset(i - 6);
      final m = byKey[dayKey(date)] ?? const <String, dynamic>{};
      return HabitDay(
        date: date,
        air: (m['air'] as num?)?.toInt() ?? 0,
        olahraga: (m['olahraga'] as num?)?.toInt() ?? 0,
        tidur: (m['tidur'] as num?)?.toDouble() ?? 0,
      );
    });

    final raw = byKey[dayKey(DateTime.now())]?['riwayat'];
    final riwayat =
        <Map<String, dynamic>>[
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
    return HabitVm(
      nama: nama.isNotEmpty
          ? nama
          : (user?.email?.split('@').first ?? 'Pengguna'),
      foto: (u['fotoUrl'] ?? u['foto'] ?? '').toString(),
      usia: (u['usia'] as num?)?.toInt(),
      tAir: (u['targetAir'] as num?)?.toInt() ?? Habit.defAir,
      tOlahraga: (u['targetOlahraga'] as num?)?.toInt() ?? Habit.defOlahraga,
      tTidur: (u['targetTidur'] as num?)?.toDouble() ?? Habit.defTidur,
      days: days,
      riwayat: riwayat,
    );
  }

  /// Tambah catatan ke log hari ini. Mengembalikan true jika berhasil.
  static Future<bool> catat(
    String jenis,
    num jumlah, {
    Map<String, dynamic>? extra,
  }) async {
    final ref = _userRef;
    if (ref == null) return false;
    try {
      final entri = <String, dynamic>{
        'jenis': jenis,
        'jumlah': jumlah,
        'waktu': Timestamp.now(),
        ...?extra,
      };
      await ref
          .collection('log')
          .doc(dayKey(DateTime.now()))
          .set({
            jenis: FieldValue.increment(jumlah),
            'riwayat': FieldValue.arrayUnion([entri]),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 10));
      Get.snackbar(
        'Tersimpan',
        'Catatan berhasil ditambahkan.',
        snackPosition: SnackPosition.BOTTOM,
        duration: const Duration(seconds: 2),
      );
      return true;
    } catch (_) {
      Get.snackbar(
        'Gagal menyimpan',
        'Periksa koneksi internet atau aturan Firestore.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  static Future<void> hapus(Map<String, dynamic> e) async {
    final ref = _userRef;
    final jenis = e['jenis'] as String?;
    final jumlah = e['jumlah'] as num?;
    if (ref == null || jenis == null || jumlah == null) return;
    try {
      await ref.collection('log').doc(dayKey(DateTime.now())).set({
        jenis: FieldValue.increment(-jumlah),
        'riwayat': FieldValue.arrayRemove([e]),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      Get.snackbar(
        'Gagal',
        'Catatan tidak bisa dihapus.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

// =============================================================================
// WIDGET BERSAMA
// =============================================================================

/// Membangun UI dari data Firestore (user + log 7 hari) secara realtime.
class HabitBuilder extends StatefulWidget {
  final Widget Function(BuildContext context, HabitVm vm) builder;

  const HabitBuilder({super.key, required this.builder});

  @override
  State<HabitBuilder> createState() => _HabitBuilderState();
}

class _HabitBuilderState extends State<HabitBuilder> {
  late final Stream<DocumentSnapshot<Map<String, dynamic>>>? _u =
      HabitService.userStream();
  late final Stream<QuerySnapshot<Map<String, dynamic>>>? _w =
      HabitService.weekStream();

  Widget _tengah(Widget child) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 24),
    child: Center(child: child),
  );

  @override
  Widget build(BuildContext context) {
    if (_u == null || _w == null) {
      return _tengah(
        Text(
          'Sesi berakhir. Silakan masuk kembali.',
          textAlign: TextAlign.center,
          style: hs(13, color: SK.muted),
        ),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _u,
      builder: (context, userSnap) {
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _w,
          builder: (context, weekSnap) {
            if (weekSnap.hasError) {
              return _tengah(
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Gagal memuat data',
                      style: hs(15, w: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${weekSnap.error}',
                      textAlign: TextAlign.center,
                      style: hs(11, color: SK.muted),
                    ),
                  ],
                ),
              );
            }
            if (!userSnap.hasData && !weekSnap.hasData) {
              return _tengah(const CircularProgressIndicator());
            }
            final vm = HabitService.buildVm(
              userSnap.data?.data() ?? <String, dynamic>{},
              weekSnap.data,
            );
            return widget.builder(context, vm);
          },
        );
      },
    );
  }
}

/// Kerangka halaman tracker: header (kembali + judul), isi bergulir,
/// dan tombol aksi yang menempel di bawah.
class HabitPage extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget body;
  final Widget? bottom;

  const HabitPage({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.body,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SK.canvas,
      body: SkPage(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Get.back(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            shape: BoxShape.circle,
                            boxShadow: SK.cardShadow,
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: SK.navy,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: hs(20, w: FontWeight.w800, ls: -0.3),
                            ),
                            if (subtitle.isNotEmpty)
                              Text(subtitle, style: hs(11, color: SK.muted)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                    child: body,
                  ),
                ),
                if (bottom != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                    child: bottom,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class HabitCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const HabitCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white),
        boxShadow: SK.cardShadow,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return GestureDetector(onTap: onTap, child: box);
  }
}

class HabitPill extends StatelessWidget {
  final String text;
  final Color? color;

  const HabitPill(this.text, {super.key, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? SK.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: hs(11, w: FontWeight.w700, color: c),
      ),
    );
  }
}

class HabitBar extends StatelessWidget {
  final double value;
  final Color track;
  final Color fill;
  final double height;

  const HabitBar({
    super.key,
    required this.value,
    required this.track,
    required this.fill,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0).toDouble(),
        minHeight: height,
        backgroundColor: track,
        valueColor: AlwaysStoppedAnimation<Color>(fill),
      ),
    );
  }
}

class HabitRing extends StatelessWidget {
  final double progress;
  final double size;
  final double stroke;
  final List<Color> colors;
  final Color track;
  final Widget? child;

  const HabitRing({
    super.key,
    required this.progress,
    required this.size,
    required this.colors,
    this.stroke = 10,
    this.track = const Color(0xFFDCE2EC),
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: RingPainter(
              progress: progress,
              track: track,
              colors: colors,
              stroke: stroke,
            ),
          ),
          ?child,
        ],
      ),
    );
  }
}

class RingPainter extends CustomPainter {
  final double progress;
  final Color track;
  final List<Color> colors;
  final double stroke;

  RingPainter({
    required this.progress,
    required this.track,
    required this.colors,
    required this.stroke,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Offset(stroke / 2, stroke / 2) &
        Size(size.width - stroke, size.height - stroke);

    canvas.drawArc(
      rect,
      0,
      6.283185307179586,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = track,
    );

    final p = progress.clamp(0.0, 1.0).toDouble();
    if (p <= 0) return;

    canvas.drawArc(
      rect,
      -1.5707963267948966,
      6.283185307179586 * p,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: colors.length == 1 ? [colors.first, colors.first] : colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant RingPainter old) =>
      old.progress != progress ||
      old.track != track ||
      old.stroke != stroke ||
      old.colors != colors;
}

/// Tombol aksi utama di dasar halaman tracker.
class AksiButton extends StatelessWidget {
  final String label;
  final String trailing;
  final IconData icon;
  final List<Color> colors;
  final bool loading;
  final VoidCallback onTap;

  const AksiButton({
    super.key,
    required this.label,
    required this.trailing,
    required this.colors,
    required this.onTap,
    this.icon = Icons.add_rounded,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: loading ? 0.6 : 1,
      child: GestureDetector(
        onTap: loading ? null : onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(40),
            boxShadow: SK.cardShadow,
            border: Border.all(color: Colors.white),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: loading
                    ? const Padding(
                        padding: EdgeInsets.all(13),
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Icon(icon, color: Colors.white),
              ),
              Expanded(
                child: Center(
                  child: Text(label, style: hs(15, w: FontWeight.w800)),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Text(
                  trailing,
                  style: hs(12, w: FontWeight.w700, color: colors.first),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grafik batang 7 hari.
class WeekBars extends StatelessWidget {
  final HabitVm vm;
  final double Function(HabitDay) valueOf;
  final double target;
  final List<Color> colors;
  final String Function(double) fmt;
  final double height;

  const WeekBars({
    super.key,
    required this.vm,
    required this.valueOf,
    required this.target,
    required this.colors,
    required this.fmt,
    this.height = 130,
  });

  @override
  Widget build(BuildContext context) {
    var maxV = target;
    for (final d in vm.days) {
      final v = valueOf(d);
      if (v > maxV) maxV = v;
    }
    final maxBar = height - 44;

    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < vm.days.length; i++)
            Expanded(
              child: Builder(
                builder: (context) {
                  final d = vm.days[i];
                  final v = valueOf(d);
                  final isToday = i == vm.days.length - 1;
                  final capai = v >= target && target > 0;
                  final h = maxV <= 0 ? 0.0 : (v / maxV) * maxBar;
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        fmt(v),
                        style: hs(
                          10,
                          w: FontWeight.w700,
                          color: isToday ? colors.first : SK.muted,
                        ),
                      ),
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
                                    colors.first.withValues(alpha: 0.45),
                                  ],
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Habit.hariPendek[d.date.weekday - 1],
                        style: hs(
                          10,
                          w: isToday ? FontWeight.w800 : FontWeight.w600,
                          color: isToday ? colors.first : SK.muted,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Daftar catatan hari ini untuk satu jenis (air / olahraga / tidur).
class RiwayatList extends StatelessWidget {
  final HabitVm vm;
  final String jenis;
  final String kosong;

  const RiwayatList({
    super.key,
    required this.vm,
    required this.jenis,
    required this.kosong,
  });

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
        HabitService.hapus(e);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final list = vm.riwayat.where((e) => e['jenis'] == jenis).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Riwayat hari ini', style: hs(14, w: FontWeight.w800)),
            Text('${list.length} catatan', style: hs(11, color: SK.muted)),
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
            child: Text(
              kosong,
              textAlign: TextAlign.center,
              style: hs(12, color: SK.muted),
            ),
          )
        else
          for (final e in list) _tile(e),
      ],
    );
  }

  Widget _tile(Map<String, dynamic> e) {
    final j = (e['jenis'] ?? '').toString();
    final jumlah = (e['jumlah'] as num?) ?? 0;
    final IconData icon;
    final String judul;
    final String? sub;
    final Color warna;
    if (j == 'air') {
      icon = Icons.water_drop_rounded;
      judul = '${ribuan(jumlah.toInt())} ml';
      sub = null;
      warna = Habit.cAir.first;
    } else if (j == 'olahraga') {
      icon = Icons.directions_run_rounded;
      judul = '${jumlah.toInt()} menit';
      final nama = (e['nama'] ?? 'Olahraga').toString();
      sub = '$nama • ≈ ${(jumlah * kkalPerMenit(nama)).round()} kkal';
      warna = Habit.cOlahraga.first;
    } else {
      icon = Icons.bedtime_rounded;
      judul = fmtJam(jumlah.toDouble());
      sub = e['kualitas']?.toString();
      warna = Habit.cTidur.first;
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
                  Text(judul, style: hs(13, w: FontWeight.w700)),
                  if (sub != null) Text(sub, style: hs(11, color: SK.muted)),
                ],
              ),
            ),
            Text(
              jamDari(waktu),
              style: hs(12, w: FontWeight.w600, color: SK.muted),
            ),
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
}
