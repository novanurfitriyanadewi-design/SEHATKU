import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/download_helper.dart';
import '../../theme/sehatku_dark.dart';
import '../../theme/sk_latar.dart';
import 'tracker_lari_page.dart';

class TrackerOlahragaPage extends StatefulWidget {
  const TrackerOlahragaPage({super.key});

  @override
  State<TrackerOlahragaPage> createState() => _TrackerOlahragaPageState();
}

class _TrackerOlahragaPageState extends State<TrackerOlahragaPage> {
  static const int target = 30;

  static const hari = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

  static const Map<String, int> kaloriPerMenit = {
    'Lari': 10,
    'Jalan': 4,
    'Bersepeda': 7,
    'Renang': 9,
    'Senam': 6,
    'Gym': 7,
  };

  static const Map<String, IconData> ikon = {
    'Lari': Icons.directions_run_rounded,
    'Jalan': Icons.directions_walk_rounded,
    'Bersepeda': Icons.directions_bike_rounded,
    'Renang': Icons.pool_rounded,
    'Senam': Icons.self_improvement_rounded,
    'Gym': Icons.fitness_center_rounded,
  };

  static const Map<String, Color> warna = {
    'Lari': Color(0xFF3985F7),
    'Jalan': Color(0xFF27AE60),
    'Bersepeda': Color(0xFFF2994A),
    'Renang': Color(0xFF00B8D9),
    'Senam': Color(0xFF9B51E0),
    'Gym': Color(0xFFEB5757),
  };

  late final DateTime today;
  late final DateTime awalMinggu;

  User? user;

  Stream<QuerySnapshot<Map<String, dynamic>>>? logStream;
  Stream<QuerySnapshot<Map<String, dynamic>>>? sesiStream;

  DocumentReference<Map<String, dynamic>> get userRef =>
      FirebaseFirestore.instance.collection('users').doc(user!.uid);

  String idTanggal(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();

    final now = DateTime.now();
    today = DateTime(now.year, now.month, now.day);
    awalMinggu = today.subtract(Duration(days: today.weekday % 7));

    user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      final akhir = awalMinggu.add(const Duration(days: 6));

      logStream = userRef
          .collection('log')
          .where(
        FieldPath.documentId,
        isGreaterThanOrEqualTo: idTanggal(awalMinggu),
      )
          .where(
        FieldPath.documentId,
        isLessThanOrEqualTo: idTanggal(akhir),
      )
          .snapshots();

      sesiStream = userRef
          .collection('olahraga')
          .where(
        'createdAt',
        isGreaterThanOrEqualTo: Timestamp.fromDate(today),
      )
          .orderBy('createdAt', descending: true)
          .snapshots();
    }
  }

  int streak(List<int> data, int index) {
    int total = 0;
    int i = data[index] > 0 ? index : index - 1;

    while (i >= 0 && data[i] > 0) {
      total++;
      i--;
    }

    return total;
  }

  Future<void> catatManual(String jenis, int menit) async {
    if (user == null) return;

    try {
      final kalori = menit * (kaloriPerMenit[jenis] ?? 5);

      await userRef.collection('olahraga').add({
        'jenis': jenis,
        'durasiMenit': menit,
        'kalori': kalori,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await userRef.collection('log').doc(idTanggal(DateTime.now())).set({
        'olahraga': FieldValue.increment(menit),
      }, SetOptions(merge: true));

      Get.snackbar(
        'Berhasil',
        '$jenis selama $menit menit berhasil dicatat.',
      );
    } catch (e) {
      debugPrint('CATAT MANUAL ERROR: $e');
      Get.snackbar('Gagal', 'Tidak dapat menyimpan aktivitas.');
    }
  }

  void _bukaDetailRiwayat(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data();
    final p = Pal.of(context);
    final jenis = d['jenis'] as String? ?? 'Olahraga';
    final menit = (d['durasiMenit'] as num?)?.toInt() ?? 0;
    final detik = (d['durasiDetik'] as num?)?.toInt();
    final kalori = (d['kalori'] as num?)?.toInt() ?? 0;
    final jarak = (d['jarakKm'] as num?)?.toDouble();
    final pace = d['pace'] as String?;
    final alamat = d['alamatMulai'] as String?;
    final fotoBase64 = d['fotoBase64'] as String?;
    final waktu = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    Uint8List? fotoBytes;
    if (fotoBase64 != null && fotoBase64.isNotEmpty) {
      try {
        fotoBytes = base64Decode(fotoBase64);
      } catch (e) {
        debugPrint('DECODE FOTO BASE64 ERROR: $e');
      }
    }

    showDialog(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Icon(ikon[jenis] ?? Icons.fitness_center_rounded, color: warna[jenis] ?? p.accent),
            const SizedBox(width: 10),
            Expanded(child: Text(jenis, style: p.t(18, w: FontWeight.w800))),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Tanggal: ${waktu.day}/${waktu.month}/${waktu.year} ${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}',
                style: p.t(12, color: p.muted),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Durasi:', style: p.t(12, color: p.muted)),
                  Text(detik != null ? '${detik ~/ 60}m ${detik % 60}s' : '$menit menit', style: p.t(13, w: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Kalori:', style: p.t(12, color: p.muted)),
                  Text('$kalori kkal', style: p.t(13, w: FontWeight.w700)),
                ],
              ),
              if (jarak != null && jarak > 0) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Jarak:', style: p.t(12, color: p.muted)),
                    Text('${jarak.toStringAsFixed(2)} km', style: p.t(13, w: FontWeight.w700)),
                  ],
                ),
              ],
              if (pace != null && pace.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Pace:', style: p.t(12, color: p.muted)),
                    Text('$pace /km', style: p.t(13, w: FontWeight.w700)),
                  ],
                ),
              ],
              if (alamat != null && alamat.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Lokasi: $alamat', style: p.t(11, color: p.muted)),
              ],
              if (fotoBytes != null) ...[
                const SizedBox(height: 16),
                Text('Foto Aktivitas:', style: p.t(13, w: FontWeight.w800)),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    fotoBytes,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await downloadOrSaveImage(fotoBytes!, 'SehatKu_Foto_Olahraga.png');
                    },
                    icon: Icon(Icons.download_rounded, color: p.accent),
                    label: Text('Unduh Foto ke Galeri', style: p.t(13, w: FontWeight.w700, color: p.accent)),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: p.accent, width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Tutup', style: p.t(14, w: FontWeight.w700, color: p.accent)),
          ),
        ],
      ),
    );
  }

  Future<void> hapus(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
  try {
  final data = doc.data();

  final menit = (data['durasiMenit'] as num?)?.toInt() ?? 0;

  final waktu =
  (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

  final logRef = userRef.collection('log').doc(idTanggal(waktu));

  final logSnap = await logRef.get();

  final total = (logSnap.data()?['olahraga'] as num?)?.toInt() ?? 0;

  final batch = FirebaseFirestore.instance.batch();

  batch.delete(doc.reference);

  if (logSnap.exists) {
  batch.set(
  logRef,
  {'olahraga': math.max(0, total - menit)},
  SetOptions(merge: true),
  );
  }

  await batch.commit();
  } catch (e) {
  debugPrint('HAPUS ERROR: $e');
  Get.snackbar('Gagal', 'Catatan tidak dapat dihapus.');
  }
  }

  Future<void> konfirmasiHapus(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
  final ya = await showDialog<bool>(
  context: context,
  builder: (c) => AlertDialog(
  title: const Text('Hapus aktivitas?'),
  content: const Text('Riwayat olahraga ini akan dihapus.'),
  actions: [
  TextButton(
  onPressed: () => Navigator.pop(c, false),
  child: const Text('Batal'),
  ),
  TextButton(
  onPressed: () => Navigator.pop(c, true),
  child: const Text('Hapus'),
  ),
  ],
  ),
  );

  if (ya == true) await hapus(doc);
  }

  Future<void> bukaCatatManual() async {
  final p = Pal.of(context);

  String jenis = 'Jalan';
  int menit = 30;

  final hasil = await showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (c) => StatefulBuilder(
  builder: (c, setSheet) {
  final color = warna[jenis]!;

  return Container(
  margin: const EdgeInsets.all(10),
  padding: const EdgeInsets.all(20),
  decoration: p.card(r: 28),
  child: SafeArea(
  child: SingleChildScrollView(
  child: Column(
  mainAxisSize: MainAxisSize.min,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
  Center(
  child: Container(
  width: 40,
  height: 4,
  decoration: BoxDecoration(
  color: p.muted.withValues(alpha: .4),
  borderRadius: BorderRadius.circular(10),
  ),
  ),
  ),
  const SizedBox(height: 20),
  Text(
  'Catat Olahraga',
  style: p.t(21, w: FontWeight.w800),
  ),
  Text(
  'Masukkan aktivitas olahraga kamu.',
  style: p.t(12, color: p.muted),
  ),
  const SizedBox(height: 24),
  Center(
  child: Text(
  '$menit menit',
  style: p.t(42, w: FontWeight.w900, color: color),
  ),
  ),
  Slider(
  value: menit.toDouble(),
  min: 5,
  max: 240,
  divisions: 47,
  activeColor: color,
  onChanged: (v) {
  setSheet(() => menit = v.round());
  },
  ),
  const SizedBox(height: 15),
  Text(
  'Jenis olahraga',
  style: p.t(14, w: FontWeight.w800),
  ),
  const SizedBox(height: 12),
  GridView.count(
  crossAxisCount: 3,
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
  mainAxisSpacing: 10,
  crossAxisSpacing: 10,
  childAspectRatio: 1.15,
  children: [
  for (final j in kaloriPerMenit.keys)
  GestureDetector(
  onTap: () {
  setSheet(() => jenis = j);
  },
  child: AnimatedContainer(
  duration: const Duration(milliseconds: 180),
  decoration: BoxDecoration(
  color: jenis == j
  ? warna[j]!.withValues(alpha: .15)
      : p.accent.withValues(alpha: .05),
  borderRadius: BorderRadius.circular(18),
  border: Border.all(
  color: jenis == j
  ? warna[j]!
      : Colors.transparent,
  width: 1.5,
  ),
  ),
  child: Column(
  mainAxisAlignment: MainAxisAlignment.center,
  children: [
  Icon(ikon[j], color: warna[j], size: 26),
  const SizedBox(height: 7),
  Text(j, style: p.t(11, w: FontWeight.w700)),
  ],
  ),
  ),
  ),
  ],
  ),
  const SizedBox(height: 20),
  SkPrimaryButton(
  label: 'Simpan Aktivitas',
  onTap: () => Navigator.pop(c, true),
  ),
  ],
  ),
  ),
  ),
  );
  },
  ),
  );

  if (hasil == true) {
  await catatManual(jenis, menit);
  }
  }

  void bukaGps(String jenis) {
  Get.to(() => TrackerLariPage(jenis: jenis));
  }

  @override
  Widget build(BuildContext context) {
  final p = Pal.of(context);

  return Scaffold(
  backgroundColor: Colors.transparent,
  body: SkLatar(
  child: SafeArea(
  child: Column(
  children: [
  const Padding(
  padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
  child: SkHeader(
  judul: 'Tracker Olahraga',
  sub: 'Jaga tubuh tetap aktif setiap hari',
  ),
  ),
  Expanded(
  child: user == null
  ? Center(
  child: Text(
  'Silakan login terlebih dahulu.',
  style: p.t(13, color: p.muted),
  ),
  )
      : Padding(
  padding: const EdgeInsets.symmetric(horizontal: 20),
  child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: logStream,
  builder: (context, logSnap) {
  final perHari = List<int>.filled(7, 0);

  for (final d in logSnap.data?.docs ?? []) {
  final tanggal = DateTime.tryParse(d.id);
  if (tanggal == null) continue;

  final index = tanggal.difference(awalMinggu).inDays;
  if (index >= 0 && index < 7) {
  perHari[index] =
  (d.data()['olahraga'] as num?)?.toInt() ??
  0;
  }
  }

  final indexHari = today.difference(awalMinggu).inDays;

  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: sesiStream,
  builder: (context, sesiSnap) {
  final sesi = sesiSnap.data?.docs ?? [];

  final kalori = sesi.fold<int>(
  0,
  (total, d) =>
  total +
  ((d.data()['kalori'] as num?)?.toInt() ??
  0),
  );

  return ListView(
  padding: const EdgeInsets.only(bottom: 25),
  children: [
  hero(
  p,
  perHari[indexHari],
  kalori,
  streak(perHari, indexHari),
  ),
  const SizedBox(height: 18),
  statistik(p, perHari),
  const SizedBox(height: 24),
  Row(
  children: [
  Expanded(
  child: Text(
  'Mulai Aktivitas GPS',
  style: p.t(17, w: FontWeight.w800),
  ),
  ),
  Icon(
  Icons.gps_fixed_rounded,
  color: p.accent,
  ),
  ],
  ),
  const SizedBox(height: 5),
  Text(
  'Pilih aktivitas untuk merekam perjalananmu.',
  style: p.t(12, color: p.muted),
  ),
  const SizedBox(height: 14),
  kartuGps(
  p,
  'Lari',
  'Rekam rute dan pace lari',
  Icons.directions_run_rounded,
  const Color(0xFF3985F7),
  ),
  const SizedBox(height: 10),
  kartuGps(
  p,
  'Jalan',
  'Pantau jarak dan perjalanan kaki',
  Icons.directions_walk_rounded,
  const Color(0xFF27AE60),
  ),
  const SizedBox(height: 10),
  kartuGps(
  p,
  'Bersepeda',
  'Rekam rute dan kecepatan sepeda',
  Icons.directions_bike_rounded,
  const Color(0xFFF2994A),
  ),
  const SizedBox(height: 22),
  Row(
  children: [
  Expanded(
  child: Text(
  'Aktivitas Minggu Ini',
  style: p.t(17, w: FontWeight.w800),
  ),
  ),
  Text(
  'Menit',
  style: p.t(11, color: p.muted),
  ),
  ],
  ),
  const SizedBox(height: 12),
  grafik(p, perHari, indexHari),
  const SizedBox(height: 22),
  Row(
  children: [
  Expanded(
  child: Text(
  'Riwayat Hari Ini',
  style: p.t(17, w: FontWeight.w800),
  ),
  ),
  Text(
  '${sesi.length} aktivitas',
  style: p.t(11, color: p.accent),
  ),
  ],
  ),
  const SizedBox(height: 12),
  if (sesiSnap.hasError)
  Text(
  'Gagal memuat riwayat.',
  style: p.t(12, color: Pal.danger),
  )
  else if (sesi.isEmpty)
  kosong(p)
  else
  for (final d in sesi) itemRiwayat(p, d),
  ],
  );
  },
  );
  },
  ),
  ),
  ),
  if (user != null)
  Padding(
  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
  child: SkPrimaryButton(
  label: '＋  Catat Olahraga Manual',
  onTap: bukaCatatManual,
  ),
  ),
  ],
  ),
  ),
  ),
  );
  }

  Widget hero(Pal p, int menit, int kalori, int streakHari) {
  final progress = (menit / target).clamp(0.0, 1.0);

  return Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
  gradient: LinearGradient(
  colors: [
  Color.lerp(p.accent, Colors.black, .15)!,
  Color.lerp(p.accent, Colors.white, .25)!,
  ],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  ),
  borderRadius: BorderRadius.circular(28),
  boxShadow: [
  BoxShadow(
  color: p.accent.withValues(alpha: .22),
  blurRadius: 20,
  offset: const Offset(0, 8),
  ),
  ],
  ),
  child: Row(
  children: [
  SizedBox(
  width: 88,
  height: 88,
  child: Stack(
  alignment: Alignment.center,
  children: [
  SizedBox.expand(
  child: CircularProgressIndicator(
  value: progress,
  strokeWidth: 9,
  backgroundColor: Colors.white.withValues(alpha: .2),
  color: Colors.white,
  strokeCap: StrokeCap.round,
  ),
  ),
  Text(
  '${(progress * 100).round()}%',
  style: p.t(20, w: FontWeight.w900, color: Colors.white),
  ),
  ],
  ),
  ),
  const SizedBox(width: 18),
  Expanded(
  child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
  Text('Progres Hari Ini', style: p.t(12, color: Colors.white70)),
  const SizedBox(height: 4),
  Text(
  '$menit / $target menit',
  style: p.t(23, w: FontWeight.w900, color: Colors.white),
  ),
  Text(
  menit >= target
  ? 'Target harian tercapai!'
      : menit == 0
  ? 'Yuk mulai bergerak hari ini'
      : 'Tinggal ${target - menit} menit lagi',
  style: p.t(11, color: Colors.white),
  ),
  const SizedBox(height: 12),
  Wrap(
  spacing: 8,
  children: [
  Text(
  '🔥 $kalori kkal',
  style: p.t(11, w: FontWeight.w700, color: Colors.white),
  ),
  if (streakHari > 0)
  Text(
  '⚡ $streakHari hari',
  style: p.t(11, w: FontWeight.w700, color: Colors.white),
  ),
  ],
  ),
  ],
  ),
  ),
  ],
  ),
  );
  }

  Widget statistik(Pal p, List<int> data) {
  final total = data.fold<int>(0, (a, b) => a + b);
  final aktif = data.where((e) => e > 0).length;
  final rekor = data.reduce(math.max);

  Widget kartu(IconData icon, String nilai, String label) {
  return Expanded(
  child: Container(
  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 5),
  decoration: p.card(r: 20),
  child: Column(
  children: [
  Icon(icon, color: p.accent, size: 22),
  const SizedBox(height: 9),
  Text(nilai, style: p.t(16, w: FontWeight.w900)),
  Text(
  label,
  textAlign: TextAlign.center,
  style: p.t(10, color: p.muted),
  ),
  ],
  ),
  ),
  );
  }

  return Row(
  children: [
  kartu(Icons.timer_outlined, '$total', 'Total menit'),
  const SizedBox(width: 9),
  kartu(Icons.calendar_today_rounded, '$aktif/7', 'Hari aktif'),
  const SizedBox(width: 9),
  kartu(Icons.emoji_events_rounded, '$rekor', 'Rekor menit'),
  ],
  );
  }

  Widget kartuGps(
  Pal p,
  String jenis,
  String deskripsi,
  IconData icon,
  Color color,
  ) {
  return InkWell(
  onTap: () => bukaGps(jenis),
  borderRadius: BorderRadius.circular(22),
  child: Container(
  padding: const EdgeInsets.all(15),
  decoration: p.card(r: 22),
  child: Row(
  children: [
  Container(
  width: 52,
  height: 52,
  decoration: BoxDecoration(
  color: color.withValues(alpha: .13),
  borderRadius: BorderRadius.circular(17),
  ),
  child: Icon(icon, color: color, size: 27),
  ),
  const SizedBox(width: 14),
  Expanded(
  child: Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
  Text(jenis, style: p.t(15, w: FontWeight.w800)),
  const SizedBox(height: 4),
  Text(deskripsi, style: p.t(11, color: p.muted)),
  ],
  ),
  ),
  Container(
  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
  decoration: BoxDecoration(
  color: color.withValues(alpha: .12),
  borderRadius: BorderRadius.circular(14),
  ),
  child: Row(
  children: [
  Icon(Icons.gps_fixed_rounded, size: 13, color: color),
  const SizedBox(width: 4),
  Text(
  'Mulai',
  style: p.t(11, w: FontWeight.w800, color: color),
  ),
  ],
  ),
  ),
  ],
  ),
  ),
  );
  }

  Widget grafik(Pal p, List<int> data, int indexHari) {
  final maksimum = math.max(target, data.reduce(math.max));

  return Container(
  padding: const EdgeInsets.all(18),
  decoration: p.card(r: 24),
  child: Row(
  crossAxisAlignment: CrossAxisAlignment.end,
  children: [
  for (int i = 0; i < 7; i++)
  Expanded(
  child: Column(
  children: [
  Text(
  '${data[i]}',
  style: p.t(
  10,
  w: FontWeight.w700,
  color: i == indexHari ? p.accent : p.muted,
  ),
  ),
  const SizedBox(height: 9),
  Container(
  height: 110 * data[i] / maksimum + 5,
  width: 23,
  decoration: BoxDecoration(
  color: i == indexHari
  ? p.accent
      : p.accent.withValues(alpha: .25),
  borderRadius: BorderRadius.circular(10),
  ),
  ),
  const SizedBox(height: 9),
  Text(
  hari[i],
  style: p.t(
  10,
  w: i == indexHari ? FontWeight.w900 : FontWeight.w500,
  color: i == indexHari ? p.accent : p.muted,
  ),
  ),
  ],
  ),
  ),
  ],
  ),
  );
  }

  Widget kosong(Pal p) {
  return Container(
  padding: const EdgeInsets.all(25),
  decoration: p.card(r: 22),
  child: Column(
  children: [
  Icon(Icons.directions_walk_rounded, size: 40, color: p.accent),
  const SizedBox(height: 10),
  Text(
  'Belum ada aktivitas hari ini',
  style: p.t(14, w: FontWeight.w800),
  ),
  const SizedBox(height: 5),
  Text(
  'Mulai olahraga atau catat aktivitasmu secara manual.',
  textAlign: TextAlign.center,
  style: p.t(11, color: p.muted),
  ),
  ],
  ),
  );
  }

  Widget itemRiwayat(
    Pal p,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final d = doc.data();

    final jenis = d['jenis'] as String? ?? 'Olahraga';
    final menit = (d['durasiMenit'] as num?)?.toInt() ?? 0;
    final kalori = (d['kalori'] as num?)?.toInt() ?? 0;
    final jarak = (d['jarakKm'] as num?)?.toDouble();

    final waktu = (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();

    final color = warna[jenis] ?? p.accent;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: p.card(r: 20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _bukaDetailRiwayat(doc),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  ikon[jenis] ?? Icons.fitness_center_rounded,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(jenis, style: p.t(14, w: FontWeight.w800)),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 8,
                      children: [
                        Text('$menit menit', style: p.t(11, color: p.muted)),
                        Text('$kalori kkal', style: p.t(11, color: p.muted)),
                        if (jarak != null && jarak > 0)
                          Text(
                            '${jarak.toStringAsFixed(2)} km',
                            style: p.t(11, color: p.muted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}',
                      style: p.t(10, color: p.muted),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => konfirmasiHapus(doc),
                icon: Icon(Icons.delete_outline_rounded, color: p.muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
