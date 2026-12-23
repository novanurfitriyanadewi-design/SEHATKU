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
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart' show LatLng;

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
    final kecil = asli.width > lebar
        ? img.copyResize(asli, width: lebar)
        : asli;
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

  const TrackerLariPage({super.key, this.jenis = 'Lari'});

  @override
  State<TrackerLariPage> createState() => _TrackerLariPageState();
}

class _TrackerLariPageState extends State<TrackerLariPage> {
  _Fase _fase = _Fase.siap;
  String? _error;
  bool _izinDitolak = false;
  bool _jeda = false;
  bool _memulai = false;
  bool _menyimpan = false;

  final MapController _mapController = MapController();
  bool _mapReady = false;
  bool _ikutiGps = true;
  double _mapZoom = 17;
  Position? _posisiPreview;

  final List<Position> _rute = [];
  double _jarakM = 0;
  int _detik = 0;
  String _alamatMulai = '-';
  String _alamatTerkini = '-';
  Position? _lastGeocodePos;
  DateTime? _lastGeocodeAt;
  bool _updatingAlamat = false;
  int _sesiToken = 0;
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
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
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
  void initState() {
    super.initState();
    _muatLokasiAwalJikaDiizinkan();
  }

  @override
  void dispose() {
    _sesiToken++;
    _sub?.cancel();
    _timer?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _muatLokasiAwalJikaDiizinkan() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return;
      final izin = await Geolocator.checkPermission();
      if (izin != LocationPermission.whileInUse &&
          izin != LocationPermission.always) {
        return;
      }
      final pos = await LokasiService.posisiSekarang();
      if (!mounted || _fase != _Fase.siap) return;
      setState(() => _posisiPreview = pos);
      _geserPetaKe(pos);
      _perbaruiAlamat(pos, awal: true);
    } catch (_) {
      // Abaikan jika lokasi awal belum siap saat halaman baru dibuka.
    }
  }

  void _geserPetaKe(Position pos, {double? zoom}) {
    if (!_mapReady || !mounted) return;
    _mapController.move(
      LatLng(pos.latitude, pos.longitude),
      zoom ?? _mapZoom,
    );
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

  Future<void> _perbaruiAlamat(Position pos, {bool awal = false}) async {
    if (!awal && _updatingAlamat) return;

    if (!awal) {
      final jarak = _lastGeocodePos == null
          ? double.infinity
          : Geolocator.distanceBetween(
              _lastGeocodePos!.latitude,
              _lastGeocodePos!.longitude,
              pos.latitude,
              pos.longitude,
            );
      final jeda = _lastGeocodeAt == null
          ? const Duration(minutes: 1)
          : DateTime.now().difference(_lastGeocodeAt!);
      final belumAdaAlamat =
          _alamatTerkini == '-' || _alamatTerkini == 'Alamat tidak ditemukan';

      final perluUpdate = jarak >= 50 ||
          (jarak >= 10 && jeda.inSeconds >= 15) ||
          (belumAdaAlamat && jeda.inSeconds >= 15);
      if (!perluUpdate) return;
    }

    final token = _sesiToken;
    _updatingAlamat = true;
    _lastGeocodePos = pos;
    _lastGeocodeAt = DateTime.now();

    try {
      final hasil = await LokasiService.alamat(pos.latitude, pos.longitude);
      if (!mounted || token != _sesiToken) return;

      final valid = hasil != 'Alamat tidak ditemukan';
      if (valid || awal) {
        setState(() {
          _alamatTerkini = hasil;
          if (awal ||
              _alamatMulai == '-' ||
              _alamatMulai == 'Alamat tidak ditemukan') {
            _alamatMulai = hasil;
          }
        });
      }
    } finally {
      if (token == _sesiToken) {
        _updatingAlamat = false;
      }
    }
  }

  Future<void> _mulai() async {
    if (_memulai) return;
    setState(() {
      _memulai = true;
      _error = null;
      _izinDitolak = false;
    });

    try {
      final izin = await LokasiService.cekIzinDetail();
      if (!izin.ok) {
        if (!mounted) return;
        setState(() {
          _error = izin.pesan;
          _izinDitolak = izin.permanen;
        });
        return;
      }

      final awal = await LokasiService.posisiSekarang();
      if (!mounted) return;

      _sesiToken++;
      _sub?.cancel();
      _timer?.cancel();

      _rute
        ..clear()
        ..add(awal);
      _posisiPreview = awal;
      _jarakM = 0;
      _detik = 0;
      _jeda = false;
      _ikutiGps = true;
      _mapZoom = 17;
      _alamatMulai = '-';
      _alamatTerkini = 'Mencari alamat...';
      _lastGeocodePos = null;
      _lastGeocodeAt = null;
      _updatingAlamat = false;

      setState(() => _fase = _Fase.jalan);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        _geserPetaKe(awal, zoom: 17);
      });

      _perbaruiAlamat(awal, awal: true);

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
          setState(() {
            _posisiPreview = pos;
            if (jarak >= 1.5) {
              _jarakM += jarak;
              _rute.add(pos);
            }
          });
          if (_ikutiGps) {
            _geserPetaKe(pos);
          }
          if (jarak >= 1.5) {
            _perbaruiAlamat(pos);
          }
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
    } finally {
      if (mounted) setState(() => _memulai = false);
    }
  }

  void _selesai() {
    _sesiToken++;
    _updatingAlamat = false;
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
    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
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
        'alamatMulai': _alamatMulai == '-' ? _alamatTerkini : _alamatMulai,
        'alamatAkhir': _alamatTerkini,
        'rute': ruteRingkas,
        'fotoBase64': ?fotoBase64,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await userRef.collection('log').doc(tgl).set({
        'olahraga': FieldValue.increment(menit),
      }, SetOptions(merge: true));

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
            label: Text(
              'Unduh Kartu / Foto ke Galeri',
              style: p.t(13, w: FontWeight.w700, color: p.accent),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: BorderSide(color: p.accent, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(22),
              ),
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
    final posAktif = _rute.isNotEmpty ? _rute.last : _posisiPreview;
    final titikRute = [
      for (final titik in _rute) LatLng(titik.latitude, titik.longitude),
    ];

    return Container(
      width: double.infinity,
      decoration: p.card(r: 28),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (posAktif == null) ...[
            Positioned.fill(
              child: CustomPaint(
                painter: _GridPainter(p.accent.withValues(alpha: 0.07)),
              ),
            ),
            Positioned.fill(child: _petaKosong(p)),
          ] else
            Positioned.fill(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: LatLng(posAktif.latitude, posAktif.longitude),
                  initialZoom: _mapZoom,
                  minZoom: 5,
                  maxZoom: 19,
                  onMapReady: () {
                    _mapReady = true;
                    _geserPetaKe(posAktif);
                  },
                  onPositionChanged: (cam, hasGesture) {
                    _mapZoom = cam.zoom;
                    if (hasGesture && _ikutiGps) {
                      setState(() => _ikutiGps = false);
                    }
                  },
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.sehatku',
                  ),
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: LatLng(posAktif.latitude, posAktif.longitude),
                        radius: posAktif.accuracy.clamp(4.0, 60.0),
                        useRadiusInMeter: true,
                        color: p.accent.withValues(alpha: 0.16),
                        borderStrokeWidth: 1.5,
                        borderColor: p.accent.withValues(alpha: 0.45),
                      ),
                    ],
                  ),
                  if (titikRute.length >= 2)
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: titikRute,
                          color: p.accent,
                          strokeWidth: 5,
                          borderStrokeWidth: 2,
                          borderColor: Colors.white,
                          strokeCap: StrokeCap.round,
                          strokeJoin: StrokeJoin.round,
                        ),
                      ],
                    ),
                  MarkerLayer(
                    markers: [
                      if (titikRute.isNotEmpty && _fase == _Fase.jalan)
                        Marker(
                          point: titikRute.first,
                          width: 24,
                          height: 24,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Pal.ok,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                      Marker(
                        point: LatLng(posAktif.latitude, posAktif.longitude),
                        width: 26,
                        height: 26,
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3.5),
                            boxShadow: [
                              BoxShadow(
                                color: p.accent.withValues(alpha: 0.45),
                                blurRadius: 10,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          if (posAktif != null || _fase != _Fase.siap)
            Positioned(
              left: 12,
              top: 12,
              right: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: p.surface.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: p.border),
                  boxShadow: p.shadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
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
                                  color: _fase == _Fase.siap
                                      ? Pal.ok
                                      : (_jeda ? Colors.orange : Pal.danger),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _fase == _Fase.siap
                                    ? 'GPS Aktif'
                                    : (_jeda ? 'Dijeda' : 'Merekam Rute'),
                                style: p.t(
                                  11,
                                  w: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (posAktif != null)
                          Text(
                            '±${posAktif.accuracy.round()} m',
                            style: p.t(10, w: FontWeight.w600, color: p.muted),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(Icons.place_rounded, size: 14, color: p.accent),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _alamatTerkini,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: p.t(11, w: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    if (posAktif != null)
                      Padding(
                        padding: const EdgeInsets.only(left: 18, top: 2),
                        child: Text(
                          '${posAktif.latitude.toStringAsFixed(5)}, '
                          '${posAktif.longitude.toStringAsFixed(5)}',
                          style: p.t(10, color: p.muted),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (posAktif != null)
            Positioned(
              right: 12,
              bottom: 12,
              child: GestureDetector(
                onTap: () {
                  setState(() => _ikutiGps = true);
                  _geserPetaKe(posAktif, zoom: 17);
                },
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _ikutiGps ? p.accent : p.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border),
                    boxShadow: p.shadow,
                  ),
                  child: Icon(
                    Icons.my_location_rounded,
                    size: 20,
                    color: _ikutiGps ? Colors.white : p.accent,
                  ),
                ),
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
        return SkPrimaryButton(
          label: 'Mulai ${widget.jenis}',
          loading: _memulai,
          onTap: _mulai,
        );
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
