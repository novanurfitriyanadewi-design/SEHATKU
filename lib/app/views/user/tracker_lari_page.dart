import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../controllers/izin_service.dart';
import '../../controllers/lokasi_service.dart';
import '../../theme/sehatku_dark.dart';

enum _Fase { siap, jalan, selesai }

class TrackerLariPage extends StatefulWidget {
  const TrackerLariPage({super.key});

  @override
  State<TrackerLariPage> createState() => _TrackerLariPageState();
}

class _TrackerLariPageState extends State<TrackerLariPage> {
  _Fase _fase = _Fase.siap;
  String? _error;
  bool _izinDitolak = false;
  bool _jeda = false;
  bool _menyimpan = false;

  final List<Position> _rute = [];
  double _jarakM = 0;
  int _detik = 0;
  String _alamat = '-';
  Uint8List? _fotoBytes;

  StreamSubscription<Position>? _sub;
  Timer? _timer;

  @override
  void dispose() {
    _sub?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  // ---------------- logika ----------------

  double get _jarakKm => _jarakM / 1000;

  String get _durasi {
    final h = _detik ~/ 3600;
    final m = (_detik % 3600) ~/ 60;
    final s = _detik % 60;
    String d(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${d(h)}:${d(m)}:${d(s)}' : '${d(m)}:${d(s)}';
  }

  String get _pace {
    if (_jarakKm < 0.05) return '--:--';
    final menitPerKm = (_detik / 60) / _jarakKm;
    final m = menitPerKm.floor();
    final s = ((menitPerKm - m) * 60).round();
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  int get _kalori => (_jarakKm * 60).round(); // perkiraan kasar

  Future<void> _mulai() async {
    setState(() {
      _error = null;
      _izinDitolak = false;
    });

    final izin = await LokasiService.cekIzinDetail();
    if (!izin.ok) {
      setState(() {
        _error = izin.pesan;
        _izinDitolak = izin.permanen;
      });
      return; // tidak crash, user dapat pesan
    }

    try {
      final awal = await LokasiService.posisiSekarang();
      _rute
        ..clear()
        ..add(awal);
      _jarakM = 0;
      _detik = 0;
      setState(() => _fase = _Fase.jalan);

      LokasiService.alamat(awal.latitude, awal.longitude).then((a) {
        if (mounted) setState(() => _alamat = a);
      });

      _sub = LokasiService.streamPosisi().listen((pos) {
        if (_jeda) return;
        final last = _rute.last;
        final jarak = Geolocator.distanceBetween(
            last.latitude, last.longitude, pos.latitude, pos.longitude);
        setState(() {
          _jarakM += jarak;
          _rute.add(pos);
        });
      });

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_jeda && mounted) setState(() => _detik++);
      });
    } catch (_) {
      setState(() => _error = 'Gagal membaca lokasi. Coba lagi.');
    }
  }

  void _selesai() {
    _sub?.cancel();
    _timer?.cancel();
    setState(() => _fase = _Fase.selesai);
  }

  Future<void> _ambilFoto(ImageSource src) async {
    final media = await MediaService.ambilGambar(
      src,
      context: context,
      imageQuality: 80,
    );
    if (media != null && mounted) {
      setState(() => _fotoBytes = media.bytes);
    }
  }

  Future<void> _simpan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    setState(() => _menyimpan = true);

    final menit = (_detik / 60).ceil();
    final now = DateTime.now();
    final tgl =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);

    try {
      // 1) detail sesi olahraga
      await userRef.collection('olahraga').add({
        'jenis': 'Lari',
        'jarakKm': double.parse(_jarakKm.toStringAsFixed(2)),
        'durasiMenit': menit,
        'durasiDetik': _detik,
        'pace': _pace,
        'kalori': _kalori,
        'alamatMulai': _alamat,
        'rute': [
          for (final p in _rute) {'lat': p.latitude, 'lng': p.longitude}
        ],
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 2) tambahkan ke log harian supaya progres Beranda ikut naik
      //    (pastikan nama field 'olahraga' sama dengan yang dipakai tracker lama)
      await userRef.collection('log').doc(tgl).set(
        {'olahraga': FieldValue.increment(menit)},
        SetOptions(merge: true),
      );

      Get.back();
      Get.snackbar('Tersimpan', 'Sesi lari $menit menit berhasil dicatat.');
    } catch (_) {
      setState(() => _menyimpan = false);
      Get.snackbar('Gagal', 'Tidak bisa menyimpan. Coba lagi.');
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      backgroundColor: p.soft.withValues(alpha: 0.0),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: p.accent,
        title: Text('Lari', style: p.t(17, w: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            children: [
              Expanded(child: _petaRute(p)),
              const SizedBox(height: 14),
              _statistik(p),
              const SizedBox(height: 14),
              if (_error != null) _kartuError(p),
              if (_fase == _Fase.selesai) _bagianFoto(p),
              const SizedBox(height: 8),
              _tombol(p),
            ],
          ),
        ),
      ),
    );
  }

  Widget _petaRute(Pal p) {
    return Container(
      width: double.infinity,
      decoration: p.card(r: 28),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: _rute.length < 2
                ? Center(
              child: Text(
                _fase == _Fase.siap
                    ? 'Tekan Mulai untuk merekam rute'
                    : 'Menunggu pergerakan...',
                style: p.t(12, color: p.muted),
              ),
            )
                : Padding(
              padding: const EdgeInsets.all(16),
              child: CustomPaint(
                painter: _RutePainter(_rute, p.accent),
              ),
            ),
          ),
          if (_fase != _Fase.siap)
            Positioned(
              left: 14,
              top: 12,
              right: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.place_rounded, size: 14, color: p.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(_alamat,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: p.t(11, color: p.muted)),
                      ),
                    ],
                  ),
                  if (_rute.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 18, top: 2),
                      child: Text(
                        '${_rute.last.latitude.toStringAsFixed(5)}, '
                        '${_rute.last.longitude.toStringAsFixed(5)}',
                        style: p.t(10, color: p.muted),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _statistik(Pal p) {
    Widget cell(String nilai, String label) => Expanded(
      child: Column(
        children: [
          Text(nilai, style: p.t(20, w: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: p.t(11, color: p.muted)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: p.card(r: 24),
      child: Column(
        children: [
          Text(_durasi, style: p.t(34, w: FontWeight.w800, ls: -1)),
          Text('Durasi aktif', style: p.t(11, color: p.muted)),
          const SizedBox(height: 14),
          Row(
            children: [
              cell(_jarakKm.toStringAsFixed(2), 'km'),
              cell(_pace, 'pace /km'),
              cell('$_kalori', 'kkal'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _kartuError(Pal p) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Pal.danger.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_error!, style: p.t(12, color: Pal.danger)),
          if (_izinDitolak && !kIsWeb)
            TextButton(
              onPressed: IzinService.bukaPengaturan,
              child: Text('Buka Pengaturan',
                  style: p.t(12, w: FontWeight.w800, color: p.accent)),
            ),
        ],
      ),
    );
  }

  Widget _bagianFoto(Pal p) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.all(12),
      decoration: p.card(r: 20),
      child: Row(
        children: [
          if (_fotoBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(_fotoBytes!,
                  width: 56, height: 56, fit: BoxFit.cover),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: p.soft, borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.photo_outlined, color: p.muted),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text('Foto hasil olahraga (opsional)',
                style: p.t(12, w: FontWeight.w700)),
          ),
          IconButton(
            onPressed: () => _ambilFoto(ImageSource.camera),
            icon: Icon(Icons.photo_camera_outlined, color: p.accent),
          ),
          IconButton(
            onPressed: () => _ambilFoto(ImageSource.gallery),
            icon: Icon(Icons.photo_library_outlined, color: p.accent),
          ),
        ],
      ),
    );
  }

  Widget _tombol(Pal p) {
    switch (_fase) {
      case _Fase.siap:
        return SkPrimaryButton(label: 'Mulai Lari', onTap: _mulai);
      case _Fase.jalan:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => setState(() => _jeda = !_jeda),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: p.accent),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                ),
                child: Text(_jeda ? 'Lanjut' : 'Jeda',
                    style: p.t(14, w: FontWeight.w800, color: p.accent)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _selesai,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pal.danger,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(22)),
                ),
                child: Text('Selesai',
                    style: p.t(14, w: FontWeight.w800, color: Colors.white)),
              ),
            ),
          ],
        );
      case _Fase.selesai:
        return SkPrimaryButton(
            label: 'Simpan Hasil', loading: _menyimpan, onTap: _simpan);
    }
  }
}

// ---------------- gambar rute ----------------

class _RutePainter extends CustomPainter {
  final List<Position> rute;
  final Color warna;
  _RutePainter(this.rute, this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    if (rute.length < 2) return;

    final lats = rute.map((e) => e.latitude);
    final lngs = rute.map((e) => e.longitude);
    final minLat = lats.reduce(math.min), maxLat = lats.reduce(math.max);
    final minLng = lngs.reduce(math.min), maxLng = lngs.reduce(math.max);

    // koreksi lebar longitude supaya bentuk rute tidak gepeng
    final kLng = math.cos(((minLat + maxLat) / 2) * math.pi / 180);
    final w = math.max((maxLng - minLng) * kLng, 1e-9);
    final h = math.max(maxLat - minLat, 1e-9);
    final skala = math.min(size.width / w, size.height / h);
    final offX = (size.width - w * skala) / 2;
    final offY = (size.height - h * skala) / 2;

    Offset titik(Position p) => Offset(
      offX + (p.longitude - minLng) * kLng * skala,
      offY + (maxLat - p.latitude) * skala,
    );

    final path = Path()..moveTo(titik(rute.first).dx, titik(rute.first).dy);
    for (final p in rute.skip(1)) {
      final o = titik(p);
      path.lineTo(o.dx, o.dy);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = warna
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawCircle(titik(rute.first), 7, Paint()..color = Colors.white);
    canvas.drawCircle(titik(rute.first), 5, Paint()..color = warna);
    canvas.drawCircle(titik(rute.last), 7, Paint()..color = Colors.white);
    canvas.drawCircle(titik(rute.last), 5, Paint()..color = Colors.redAccent);
  }

  @override
  bool shouldRepaint(covariant _RutePainter old) => true;
}