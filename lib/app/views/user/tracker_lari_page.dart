import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb, debugPrint, compute;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../controllers/download_helper.dart';
import '../../controllers/izin_service.dart';
import '../../controllers/lokasi_service.dart';
import '../../theme/sehatku_dark.dart';
import '../../theme/sk_latar.dart';

enum _Fase { siap, jalan, selesai }

String? _encodeFotoBase64(Uint8List bytes) {
  final asli = img.decodeImage(bytes);
  if (asli == null) return null;

  var lebar = 640;
  var kualitas = 70;
  List<int> hasil = const [];

  for (var i = 0; i < 4; i++) {
    final kecil =
    asli.width > lebar ? img.copyResize(asli, width: lebar) : asli;
    hasil = img.encodeJpg(kecil, quality: kualitas);
    final b64 = base64Encode(hasil);
    if (b64.length < 500000) return b64;
    lebar = (lebar * 0.75).round().clamp(240, 640);
    kualitas = (kualitas - 12).clamp(35, 70);
  }
  return base64Encode(hasil);
}

class TrackerLariPage extends StatefulWidget {
  final String jenis;

  const TrackerLariPage({
    super.key,
    this.jenis = 'Lari',
  });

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

  final GlobalKey _kartuKey = GlobalKey();

  Future<void> _unduhKartu() async {
    try {
      final context = _kartuKey.currentContext;
      if (context == null) {
        if (_fotoBytes != null) {
          await downloadOrSaveImage(_fotoBytes!, 'SehatKu_Foto_Olahraga.png');
        } else {
          Get.snackbar('Info', 'Tidak ada kartu atau foto untuk diunduh.');
        }
        return;
      }

      RenderRepaintBoundary boundary =
          context.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw Exception('Gagal membuat gambar dari kartu.');
      }
      Uint8List pngBytes = byteData.buffer.asUint8List();

      await downloadOrSaveImage(pngBytes, 'SehatKu_Hasil_Lari.png');
    } catch (e) {
      debugPrint('UNDUH KARTU ERROR: $e');
      Get.snackbar('Gagal', 'Tidak dapat mengunduh/menyimpan gambar.');
    }
  }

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

  double get _kaloriPerKm => switch (widget.jenis) {
    'Jalan' => 45,
    'Bersepeda' => 30,
    _ => 60,
  };

  String get _durasi {
    final h = _detik ~/ 3600;
    final m = (_detik % 3600) ~/ 60;
    final s = _detik % 60;
    String d(int n) => n.toString().padLeft(2, '0');
    return h > 0 ? '${d(h)}:${d(m)}:${d(s)}' : '${d(m)}:${d(s)}';
  }

  String get _pace {
    if (_jarakKm < 0.05 || _detik <= 0) return '--:--';
    final totalDetikPerKm = (_detik / _jarakKm).round();
    final m = totalDetikPerKm ~/ 60;
    final s = totalDetikPerKm % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  int get _kalori => (_jarakKm * _kaloriPerKm).round();

  Future<void> _mulai() async {
    setState(() {
      _error = null;
      _izinDitolak = false;
    });

    final izin = await LokasiService.cekIzinDetail();
    if (!izin.ok) {
      if (!mounted) return;
      setState(() {
        _error = izin.pesan;
        _izinDitolak = izin.permanen;
      });
      return;
    }

    try {
      final awal = await LokasiService.posisiSekarang();
      if (!mounted) return;

      _sub?.cancel();
      _timer?.cancel();

      _rute
        ..clear()
        ..add(awal);
      _jarakM = 0;
      _detik = 0;
      _jeda = false;

      setState(() => _fase = _Fase.jalan);

      LokasiService.alamat(awal.latitude, awal.longitude).then((a) {
        if (mounted) setState(() => _alamat = a);
      });

      _sub = LokasiService.streamPosisi().listen(
            (pos) {
          if (!mounted || _jeda || _rute.isEmpty) return;
          final last = _rute.last;
          final jarak = Geolocator.distanceBetween(
            last.latitude,
            last.longitude,
            pos.latitude,
            pos.longitude,
          );
          if (jarak < 1.5) return;
          setState(() {
            _jarakM += jarak;
            _rute.add(pos);
          });
        },
        onError: (_) {
          if (mounted) {
            setState(() => _error = 'Stream lokasi terganggu.');
          }
        },
      );

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!_jeda && mounted) setState(() => _detik++);
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Gagal membaca lokasi. Coba lagi.');
      }
    }
  }

  void _selesai() {
    _sub?.cancel();
    _timer?.cancel();
    setState(() {
      _jeda = false;
      _fase = _Fase.selesai;
    });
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
    if (_menyimpan) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _menyimpan = true);

    final menit = _detik == 0 ? 0 : (_detik / 60).ceil();
    final now = DateTime.now();
    final tgl =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final userRef =
    FirebaseFirestore.instance.collection('users').doc(user.uid);
    final sesiRef = userRef.collection('olahraga').doc();

    try {
      String? fotoBase64;
      if (_fotoBytes != null) {
        fotoBase64 = await compute(_encodeFotoBase64, _fotoBytes!);
      }

      final langkah = (_rute.length / 200).ceil().clamp(1, 100000);
      final ruteRingkas = [
        for (var i = 0; i < _rute.length; i += langkah)
          {'lat': _rute[i].latitude, 'lng': _rute[i].longitude},
      ];

      await sesiRef.set({
        'jenis': widget.jenis,
        'jarakKm': double.parse(_jarakKm.toStringAsFixed(2)),
        'durasiMenit': menit,
        'durasiDetik': _detik,
        'pace': _pace,
        'kalori': _kalori,
        'alamatMulai': _alamat,
        'rute': ruteRingkas,
        if (fotoBase64 case final foto?) 'fotoBase64': foto,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await userRef.collection('log').doc(tgl).set(
        {'olahraga': FieldValue.increment(menit)},
        SetOptions(merge: true),
      );

      if (!mounted) return;
      Get.back();
      Get.snackbar(
        'Tersimpan',
        'Sesi ${widget.jenis.toLowerCase()} $menit menit berhasil dicatat.',
      );
    } catch (e) {
      debugPrint('SIMPAN OLAHRAGA ERROR: $e');
      if (mounted) setState(() => _menyimpan = false);
      Get.snackbar('Gagal', 'Tidak bisa menyimpan. Coba lagi.');
    }
  }

  // ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);

    final (judul, sub) = switch (_fase) {
      _Fase.siap => (widget.jenis, 'Rekam rute, jarak & pace'),
      _Fase.jalan => (widget.jenis, _jeda ? 'Dijeda' : 'Sedang merekam...'),
      _Fase.selesai => ('Hasil ${widget.jenis}', 'Simpan sesi olahragamu'),
    };

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkLatar(
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: SkHeader(judul: judul, sub: sub),
              ),
              Expanded(
                child: _fase == _Fase.selesai
                    ? _tampilanSelesai(p)
                    : _tampilanUtama(p),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tampilanUtama(Pal p) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        children: [
          Expanded(child: _petaRute(p)),
          const SizedBox(height: 14),
          _statistik(p),
          const SizedBox(height: 14),
          if (_error != null) _kartuError(p),
          _tombol(p),
        ],
      ),
    );
  }

  Widget _tampilanSelesai(Pal p) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      child: Column(
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: RepaintBoundary(
                key: _kartuKey,
                child: KartuHasilLari(
                  foto: _fotoBytes,
                  rute: _rute,
                  jarak: _jarakKm.toStringAsFixed(2),
                  durasi: _durasi,
                  pace: _pace,
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _unduhKartu,
            icon: Icon(Icons.download_rounded, color: p.accent),
            label: Text('Unduh Kartu / Foto ke Galeri', style: p.t(13, w: FontWeight.w700, color: p.accent)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: BorderSide(color: p.accent, width: 1.5),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
            ),
          ),
          const SizedBox(height: 16),
          _statistik(p),
          const SizedBox(height: 14),
          _bagianFoto(p),
          const SizedBox(height: 8),
          _tombol(p),
        ],
      ),
    );
  }

  Widget _chip(Pal p, {required Widget isi}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: isi,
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
            child: CustomPaint(
              painter: _GridPainter(p.accent.withValues(alpha: 0.07)),
            ),
          ),
          Positioned.fill(
            child: _rute.length < 2
                ? _petaKosong(p)
                : Padding(
              padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
              child: CustomPaint(
                painter: _RutePainter(_rute, p.accent),
              ),
            ),
          ),
          if (_fase != _Fase.siap)
            Positioned(
              left: 14,
              top: 14,
              right: 14,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _chip(
                    p,
                    isi: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _jeda ? Colors.orange : Pal.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _jeda ? 'Dijeda' : 'Merekam',
                          style: p.t(11, w: FontWeight.w700, color: p.accent),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.place_rounded, size: 14, color: p.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          _alamat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.t(11, color: p.muted),
                        ),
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

  Widget _petaKosong(Pal p) {
    final siap = _fase == _Fase.siap;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Container(
              margin: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: 0.14),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.directions_run_rounded,
                size: 40,
                color: p.accent,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            siap ? 'Siap mulai?' : 'Menunggu pergerakan...',
            style: p.t(16, w: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            siap
                ? 'Tekan Mulai untuk merekam rute'
                : 'Mulai bergerak, rutemu akan tergambar di sini',
            textAlign: TextAlign.center,
            style: p.t(12, color: p.muted),
          ),
        ],
      ),
    );
  }

  Widget _statistik(Pal p) {
    Widget cell(IconData ikon, String nilai, String label) => Expanded(
      child: Column(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.accent.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(ikon, size: 18, color: p.accent),
          ),
          const SizedBox(height: 8),
          Text(nilai, style: p.t(20, w: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(label, style: p.t(11, color: p.muted)),
        ],
      ),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 18),
      decoration: p.card(r: 24),
      child: Column(
        children: [
          Text(_durasi, style: p.t(40, w: FontWeight.w800, ls: -1.5)),
          Text('Durasi aktif', style: p.t(11, color: p.muted)),
          const SizedBox(height: 16),
          Row(
            children: [
              cell(Icons.straighten_rounded, _jarakKm.toStringAsFixed(2), 'km'),
              cell(Icons.speed_rounded, _pace, 'pace /km'),
              cell(Icons.local_fire_department_rounded, '$_kalori', 'kkal'),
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
              child: Text(
                'Buka Pengaturan',
                style: p.t(12, w: FontWeight.w800, color: p.accent),
              ),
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
              child: Image.memory(
                _fotoBytes!,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
              ),
            )
          else
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.photo_outlined, color: p.accent),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Foto hasil olahraga (opsional)',
              style: p.t(12, w: FontWeight.w700),
            ),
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
        return SkPrimaryButton(label: 'Mulai ${widget.jenis}', onTap: _mulai);
      case _Fase.jalan:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => setState(() => _jeda = !_jeda),
                icon: Icon(
                  _jeda ? Icons.play_arrow_rounded : Icons.pause_rounded,
                  color: p.accent,
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(color: p.accent, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                label: Text(
                  _jeda ? 'Lanjut' : 'Jeda',
                  style: p.t(14, w: FontWeight.w800, color: p.accent),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: _selesai,
                icon: const Icon(Icons.stop_rounded, color: Colors.white),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Pal.danger,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                label: Text(
                  'Selesai',
                  style: p.t(14, w: FontWeight.w800, color: Colors.white),
                ),
              ),
            ),
          ],
        );
      case _Fase.selesai:
        return SkPrimaryButton(
          label: 'Simpan Hasil',
          loading: _menyimpan,
          onTap: _simpan,
        );
    }
  }
}

class _GridPainter extends CustomPainter {
  final Color warna;
  _GridPainter(this.warna);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = warna
      ..strokeWidth = 1;
    const jarak = 32.0;
    for (double x = 0; x <= size.width; x += jarak) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y <= size.height; y += jarak) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter old) => old.warna != warna;
}

class KartuHasilLari extends StatelessWidget {
  final Uint8List? foto;
  final List<Position> rute;
  final String jarak;
  final String durasi;
  final String pace;

  const KartuHasilLari({
    super.key,
    this.foto,
    required this.rute,
    required this.jarak,
    required this.durasi,
    required this.pace,
  });

  @override
  Widget build(BuildContext context) {
    const bayang = [Shadow(blurRadius: 8, color: Colors.black54)];

    Widget stat(String label, String nilai) => Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            shadows: bayang,
          ),
        ),
        Text(
          nilai,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.w800,
            shadows: bayang,
          ),
        ),
        const SizedBox(height: 10),
      ],
    );

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            foto != null
                ? Image.memory(foto!, fit: BoxFit.cover)
                : Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF1B2A3A), Color(0xFF0D1620)],
                ),
              ),
            ),
            Container(color: Colors.black.withValues(alpha: 0.25)),
            Align(
              alignment: const Alignment(0, -0.5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  stat('Distance', '$jarak km'),
                  stat('Time', durasi),
                  stat('Pace', '$pace /km'),
                  SizedBox(
                    width: 90,
                    height: 120,
                    child: rute.length < 2
                        ? const SizedBox.shrink()
                        : CustomPaint(
                      painter: _RutePainter(
                        rute,
                        const Color(0xFFFC4C02),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'SEHATKU',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 2,
                      shadows: bayang,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
  bool shouldRepaint(covariant _RutePainter old) =>
      old.rute.length != rute.length || old.warna != warna;
}
