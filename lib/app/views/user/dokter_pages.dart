import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/izin_service.dart';
import '../../controllers/lokasi_service.dart';
import '../../theme/sehatku_dark.dart';
import '../dokter/konsultasi_room_page.dart';
import '../dokter/vidio_call.dart';

// ───────────────────────── KONSTANTA & HELPER ─────────────────────────

const _hariPendek = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const _hariPanjang = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const _bulan = [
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
const _slotDefault = ['09:00', '10:00', '11:00', '13:00', '14:00', '15:00'];
const _spesialisList = [
  'Dokter Umum',
  'Ahli Gizi',
  'Dokter Anak',
  'Dokter Olahraga',
  'Geriatri',
];

String _key(DateTime d) =>
    '${d.year}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

String _tglPanjang(DateTime d) =>
    '${_hariPanjang[d.weekday - 1]}, ${d.day} ${_bulan[d.month - 1].substring(0, 3)} ${d.year}';

double _bot(BuildContext c) => MediaQuery.of(c).padding.bottom;

bool _slotMasihAda(DateTime day, String jam) {
  final s = jam.split(':');
  final t = DateTime(
    day.year,
    day.month,
    day.day,
    int.tryParse(s[0]) ?? 0,
    s.length > 1 ? int.tryParse(s[1]) ?? 0 : 0,
  );
  return t.isAfter(DateTime.now());
}

Widget _info(Pal p, IconData icon, String teks) {
  return Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    decoration: p.card(),
    child: Column(
      children: [
        Icon(icon, color: p.muted, size: 30),
        const SizedBox(height: 8),
        Text(
          teks,
          textAlign: TextAlign.center,
          style: p.t(12, color: p.muted),
        ),
      ],
    ),
  );
}

Widget _onlineDot(Pal p, bool online) {
  return Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: online ? Pal.ok : p.muted,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 4),
      Text(
        online ? 'Online' : 'Offline',
        style: p.t(11, w: FontWeight.w600, color: online ? Pal.ok : p.muted),
      ),
    ],
  );
}

// ───────────────────────── MODEL ─────────────────────────

/// Dibaca dari users/{dokterId} (role "dokter", status "active").
/// Field opsional (kalau tidak ada, bagian itu disembunyikan, bukan diisi dummy):
/// fotoUrl, tentang, pengalaman (tahun), pasien, rating, online (bool),
/// bantu (list teks), jadwalHari (list 1..7, 1=Senin), jamPraktik (list "HH:mm"),
/// ulasan (list map: nama, rating, teks).
class DokterModel {
  final String id;
  final String nama;
  final String spesialis;
  final String tempat;
  final String foto;
  final String tentang;
  final int? pengalaman;
  final int? pasien;
  final double? rating;
  final bool? online;
  final List<String> bantu;
  final List<int> hari;
  final List<String> jam;
  final List<Map<String, dynamic>> ulasan;
  final double? lokasiLat;
  final double? lokasiLng;

  const DokterModel({
    required this.id,
    required this.nama,
    required this.spesialis,
    required this.tempat,
    required this.foto,
    required this.tentang,
    required this.pengalaman,
    required this.pasien,
    required this.rating,
    required this.online,
    required this.bantu,
    required this.hari,
    required this.jam,
    required this.ulasan,
    this.lokasiLat,
    this.lokasiLng,
  });

  factory DokterModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? <String, dynamic>{};
    List<String> strs(Object? v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    return DokterModel(
      id: d.id,
      nama: (m['nama'] ?? 'Tanpa nama').toString(),
      spesialis: (m['spesialis'] ?? 'Dokter Umum').toString(),
      tempat: (m['tempatPraktik'] ?? '').toString(),
      foto: (m['fotoUrl'] ?? m['foto'] ?? '').toString(),
      tentang: (m['tentang'] ?? '').toString(),
      pengalaman: (m['pengalaman'] as num?)?.toInt(),
      pasien: (m['pasien'] as num?)?.toInt(),
      rating: (m['rating'] as num?)?.toDouble(),
      online: m['online'] is bool ? m['online'] as bool : null,
      bantu: strs(m['bantu']),
      hari: m['jadwalHari'] is List
          ? (m['jadwalHari'] as List)
                .whereType<num>()
                .map((e) => e.toInt())
                .toList()
          : <int>[],
      jam: strs(m['jamPraktik']),
      ulasan: m['ulasan'] is List
          ? (m['ulasan'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : <Map<String, dynamic>>[],
      lokasiLat: (m['lokasiLat'] as num?)?.toDouble(),
      lokasiLng: (m['lokasiLng'] as num?)?.toDouble(),
    );
  }

  bool praktikPada(DateTime d) => hari.isEmpty || hari.contains(d.weekday);

  List<String> get slot {
    if (jam.isEmpty) return _slotDefault;
    final s = [...jam]..sort();
    return s;
  }

  String infoTersedia() {
    final now = DateTime.now();
    for (var i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      if (!praktikPada(day)) continue;
      for (final j in slot) {
        if (!_slotMasihAda(day, j)) continue;
        final label = i == 0
            ? 'hari ini'
            : i == 1
            ? 'besok'
            : _hariPanjang[day.weekday - 1];
        return 'Tersedia $label $j';
      }
    }
    return 'Belum ada jadwal tersedia';
  }
}

// ═════════════════════════ D1 — DAFTAR DOKTER ═════════════════════════

class DokterListPage extends StatefulWidget {
  const DokterListPage({super.key});

  @override
  State<DokterListPage> createState() => _DokterListPageState();
}

class _DokterListPageState extends State<DokterListPage> {
  final _q = TextEditingController();
  String _filter = 'Semua';
  bool _onlineSaja = false;
  double? _userLat;
  double? _userLng;
  String? _userAlamat;
  bool _loadingLokasi = false;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'dokter')
          .where('status', isEqualTo: 'active')
          .snapshots();

  Future<void> _deteksiLokasi() async {
    if (_loadingLokasi) return;
    setState(() => _loadingLokasi = true);
    try {
      final izin = await LokasiService.cekIzinDetail();
      if (!izin.ok) {
        IzinService.tampilkanErrorIzin('Izin Lokasi', izin);
        return;
      }
      final pos = await LokasiService.posisiSekarang();
      final alamat = await LokasiService.alamat(pos.latitude, pos.longitude);
      if (!mounted) return;
      setState(() {
        _userLat = pos.latitude;
        _userLng = pos.longitude;
        _userAlamat = alamat;
      });
    } catch (_) {
      Get.snackbar(
        'Lokasi',
        'Gagal membaca lokasi saat ini.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _loadingLokasi = false);
    }
  }

  double? _jarakKm(DokterModel d) {
    if (_userLat == null ||
        _userLng == null ||
        d.lokasiLat == null ||
        d.lokasiLng == null) {
      return null;
    }
    return LokasiService.hitungJarakKm(
      _userLat!,
      _userLng!,
      d.lokasiLat!,
      d.lokasiLng!,
    );
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final filters = ['Semua', ..._spesialisList];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Konsultasi Sehat',
                      style: p.t(26, w: FontWeight.w800, ls: -0.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Temukan ahli yang tepat untukmu',
                      style: p.t(12, color: p.muted),
                    ),
                  ],
                ),
              ),
              SkRoundButton(
                icon: Icons.calendar_month_outlined,
                onTap: () => Get.to(() => const JadwalSayaPage()),
              ),
            ],
          ),
          _bannerKonsultasiAktif(p),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  decoration: p.card(r: 24),
                  child: TextField(
                    controller: _q,
                    onChanged: (_) => setState(() {}),
                    style: p.t(13),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Cari dokter atau spesialis',
                      hintStyle: p.t(13, color: p.muted),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        size: 20,
                        color: p.muted,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              GestureDetector(
                onTap: () => setState(() => _onlineSaja = !_onlineSaja),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _onlineSaja ? Pal.brandA : p.surface,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: p.border),
                    boxShadow: p.shadow,
                  ),
                  child: Icon(
                    Icons.tune_rounded,
                    size: 20,
                    color: _onlineSaja ? Colors.white : p.text,
                  ),
                ),
              ),
            ],
          ),
          if (_onlineSaja)
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(
                'Hanya menampilkan dokter yang sedang online',
                style: p.t(11, color: p.accent),
              ),
            ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _deteksiLokasi,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: p.card(r: 20),
              child: Row(
                children: [
                  Icon(Icons.my_location_rounded, size: 17, color: p.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _loadingLokasi
                          ? 'Mendeteksi lokasi...'
                          : (_userAlamat ??
                                'Deteksi lokasiku untuk cek jarak praktik'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: p.t(
                        12,
                        w: FontWeight.w600,
                        color: _userAlamat == null ? p.muted : p.text,
                      ),
                    ),
                  ),
                  if (_userLat != null && !_loadingLokasi)
                    Icon(Icons.check_circle_rounded, size: 16, color: Pal.ok),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: filters.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final sel = _filter == filters[i];
                return GestureDetector(
                  onTap: () => setState(() => _filter = filters[i]),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: sel ? Pal.brandA : p.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      filters[i],
                      style: p.t(
                        12,
                        w: FontWeight.w700,
                        color: sel ? Colors.white : p.text,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return _info(
                  p,
                  Icons.error_outline,
                  'Gagal memuat daftar dokter.\n${snap.error}',
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.only(top: 40),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final q = _q.text.trim().toLowerCase();
              final list =
                  snap.data!.docs.map(DokterModel.fromDoc).where((d) {
                    if (_filter != 'Semua' && d.spesialis != _filter) {
                      return false;
                    }
                    if (_onlineSaja && d.online != true) {
                      return false;
                    }
                    if (q.isEmpty) {
                      return true;
                    }
                    return d.nama.toLowerCase().contains(q) ||
                        d.spesialis.toLowerCase().contains(q) ||
                        d.tempat.toLowerCase().contains(q);
                  }).toList()..sort((a, b) {
                    final da = _jarakKm(a);
                    final db = _jarakKm(b);
                    if (da != null && db != null && da != db) {
                      return da.compareTo(db);
                    }
                    if (da != null && db == null) return -1;
                    if (da == null && db != null) return 1;
                    final oa = a.online == true ? 0 : 1;
                    final ob = b.online == true ? 0 : 1;
                    if (oa != ob) return oa.compareTo(ob);
                    return a.nama.toLowerCase().compareTo(b.nama.toLowerCase());
                  });

              if (list.isEmpty) {
                return _info(
                  p,
                  Icons.local_hospital_outlined,
                  'Belum ada tenaga kesehatan yang tersedia.',
                );
              }
              return Column(
                children: [
                  for (final d in list) ...[
                    _card(p, d),
                    const SizedBox(height: 12),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _bannerKonsultasiAktif(Pal p) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('konsultasi')
          .where('pasienId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snap) {
        final docs = snap.data?.docs ?? const [];
        final aktifList = docs.where((d) {
          final s = (d.data()['status'] ?? '').toString().toLowerCase();
          return s == 'berlangsung' ||
              s == 'terjadwal' ||
              s == 'dikonfirmasi';
        }).toList()
          ..sort((a, b) {
            final sa = (a.data()['status'] ?? '').toString().toLowerCase();
            final sb = (b.data()['status'] ?? '').toString().toLowerCase();
            if (sa == 'berlangsung' && sb != 'berlangsung') return -1;
            if (sb == 'berlangsung' && sa != 'berlangsung') return 1;
            final ta = a.data()['jadwal'];
            final tb = b.data()['jadwal'];
            if (ta is Timestamp && tb is Timestamp) return ta.compareTo(tb);
            return 0;
          });

        if (aktifList.isEmpty) return const SizedBox.shrink();
        final top = aktifList.first;
        final m = top.data();
        final status = (m['status'] ?? '').toString().toLowerCase();
        final berlangsung = status == 'berlangsung';
        final dokterNama = (m['dokterNama'] ?? 'Dokter').toString();
        final jam = (m['jam'] ?? '-').toString();
        final jenis = (m['jenis'] ?? 'Chat').toString();

        return GestureDetector(
          onTap: () => Get.to(
            () => KonsultasiRoomPage(konsultasiId: top.id, isDokter: false),
          ),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: berlangsung
                    ? const [Color(0xFF15803D), Color(0xFF16A34A)]
                    : Pal.gradient,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: p.shadow,
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    jenis.toLowerCase().contains('video')
                        ? Icons.videocam_rounded
                        : Icons.chat_rounded,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        berlangsung
                            ? 'Sesi Berlangsung • $dokterNama'
                            : 'Jadwal Dikonfirmasi • $dokterNama',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.t(13, w: FontWeight.w800, color: Colors.white),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        berlangsung
                            ? 'Ketuk untuk masuk ke Ruang Chat & Video Call'
                            : '$jam WIB ($jenis) • Buka Ruang Konsultasi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.t(11, color: Colors.white70),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: Colors.white,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _card(Pal p, DokterModel d) {
    final meta = <Widget>[];
    if (d.rating != null) {
      meta.add(
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star_rounded, size: 14, color: Color(0xFFF59E0B)),
            const SizedBox(width: 2),
            Text(
              d.rating!.toStringAsFixed(1),
              style: p.t(11, w: FontWeight.w700),
            ),
          ],
        ),
      );
    }
    if (d.pengalaman != null) {
      meta.add(Text('${d.pengalaman} tahun', style: p.t(11, color: p.muted)));
    }
    final jarak = _jarakKm(d);
    if (jarak != null) {
      meta.add(
        Text(
          '${jarak.toStringAsFixed(1)} km',
          style: p.t(11, w: FontWeight.w700, color: p.accent),
        ),
      );
    }
    if (d.online != null) meta.add(_onlineDot(p, d.online!));

    final withDots = <Widget>[];
    for (var i = 0; i < meta.length; i++) {
      if (i > 0) withDots.add(Text('•', style: p.t(11, color: p.muted)));
      withDots.add(meta[i]);
    }

    void buka() => Get.to(() => DokterDetailPage(dokter: d));

    return GestureDetector(
      onTap: buka,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: p.card(r: 28),
        child: Column(
          children: [
            Row(
              children: [
                SkAvatar(foto: d.foto, nama: d.nama, size: 64, circle: false),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.nama,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: p.t(15, w: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(d.spesialis, style: p.t(12, color: p.muted)),
                      const SizedBox(height: 6),
                      if (withDots.isNotEmpty)
                        Wrap(
                          spacing: 6,
                          runSpacing: 2,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: withDots,
                        )
                      else if (d.tempat.isNotEmpty)
                        Text(
                          d.tempat,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: p.t(11, color: p.muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: 22, color: p.muted.withValues(alpha: 0.15)),
            Row(
              children: [
                Icon(Icons.schedule_rounded, size: 15, color: p.accent),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    d.infoTersedia(),
                    style: p.t(11, w: FontWeight.w600, color: p.accent),
                  ),
                ),
                GestureDetector(
                  onTap: buka,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: Pal.gradient),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Lihat',
                      style: p.t(12, w: FontWeight.w800, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ═════════════════════════ D2 — DETAIL DOKTER ═════════════════════════

class DokterDetailPage extends StatefulWidget {
  final DokterModel dokter;
  const DokterDetailPage({super.key, required this.dokter});

  @override
  State<DokterDetailPage> createState() => _DokterDetailPageState();
}

class _DokterDetailPageState extends State<DokterDetailPage> {
  bool _tentangOpen = false;

  Future<void> _toggleFav(bool sudah) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'favorit': sudah
            ? FieldValue.arrayRemove([widget.dokter.id])
            : FieldValue.arrayUnion([widget.dokter.id]),
      });
    } catch (_) {
      Get.snackbar(
        'Gagal',
        'Favorit tidak bisa diubah.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  String _pasien(int? n) {
    if (n == null) return '-';
    if (n >= 1000) return '${(n / 1000).toStringAsFixed(1)}K';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final d = widget.dokter;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final tentang = d.tentang.trim();

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkRoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Get.back(),
                      ),
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: uid == null
                            ? null
                            : FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(uid)
                                  .snapshots(),
                        builder: (context, s) {
                          final fav =
                              (s.data?.data()?['favorit'] as List?)?.contains(
                                d.id,
                              ) ??
                              false;
                          return SkRoundButton(
                            icon: fav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: fav ? Pal.danger : null,
                            onTap: () => _toggleFav(fav),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Profil
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: p.card(r: 32),
                          child: Column(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.soft, width: 3),
                                ),
                                child: SkAvatar(
                                  foto: d.foto,
                                  nama: d.nama,
                                  size: 96,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                d.nama,
                                textAlign: TextAlign.center,
                                style: p.t(22, w: FontWeight.w800, ls: -0.3),
                              ),
                              const SizedBox(height: 2),
                              Text(d.spesialis, style: p.t(13, color: p.muted)),
                              if (d.tempat.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  d.tempat,
                                  textAlign: TextAlign.center,
                                  style: p.t(11, color: p.muted),
                                ),
                              ],
                              if (d.online != null) ...[
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.soft,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: _onlineDot(p, d.online!),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        // Statistik
                        Row(
                          children: [
                            Expanded(
                              child: _stat(
                                p,
                                d.pengalaman == null
                                    ? '-'
                                    : '${d.pengalaman} th',
                                'Pengalaman',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _stat(p, _pasien(d.pasien), 'Pasien'),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _stat(
                                p,
                                d.rating == null
                                    ? '-'
                                    : '★ ${d.rating!.toStringAsFixed(1)}',
                                'Rating',
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        // Tentang
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: p.card(r: 24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tentang',
                                style: p.t(15, w: FontWeight.w800),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                tentang.isEmpty
                                    ? 'Belum ada deskripsi dari tenaga kesehatan ini.'
                                    : tentang,
                                maxLines: _tentangOpen ? null : 3,
                                overflow: _tentangOpen
                                    ? TextOverflow.visible
                                    : TextOverflow.ellipsis,
                                style: p.t(12, color: p.muted, h: 1.5),
                              ),
                              if (tentang.length > 120)
                                GestureDetector(
                                  onTap: () => setState(
                                    () => _tentangOpen = !_tentangOpen,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      _tentangOpen ? 'Tutup' : 'Selengkapnya',
                                      style: p.t(
                                        12,
                                        w: FontWeight.w700,
                                        color: p.accent,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Bisa membantu dengan',
                          style: p.t(15, w: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final b
                                in (d.bantu.isEmpty ? [d.spesialis] : d.bantu))
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: p.muted.withValues(alpha: 0.2),
                                  ),
                                ),
                                child: Text(
                                  b,
                                  style: p.t(11, w: FontWeight.w600),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Jadwal praktik',
                          style: p.t(15, w: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (var i = 0; i < 7; i++)
                              Expanded(
                                child: Center(
                                  child: Builder(
                                    builder: (context) {
                                      final aktif =
                                          d.hari.isEmpty ||
                                          d.hari.contains(i + 1);
                                      return Container(
                                        width: 40,
                                        height: 40,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          gradient: aktif
                                              ? const LinearGradient(
                                                  colors: Pal.gradient,
                                                )
                                              : null,
                                          color: aktif ? null : p.surface,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Text(
                                          _hariPendek[i],
                                          style: p.t(
                                            10,
                                            w: FontWeight.w700,
                                            color: aktif
                                                ? Colors.white
                                                : p.muted,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],
                        ),
                        if (d.ulasan.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            'Ulasan pasien',
                            style: p.t(15, w: FontWeight.w800),
                          ),
                          const SizedBox(height: 8),
                          for (final u in d.ulasan.take(5)) _ulasan(p, u),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 16 + _bot(context)),
                  child: SkPrimaryButton(
                    label: 'Booking Konsultasi',
                    onTap: () => Get.to(() => PilihJadwalPage(dokter: d)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stat(Pal p, String nilai, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: p.card(r: 24),
      child: Column(
        children: [
          Text(
            nilai,
            style: p.t(16, w: FontWeight.w800, color: p.accent),
          ),
          const SizedBox(height: 2),
          Text(label, style: p.t(11, color: p.muted)),
        ],
      ),
    );
  }

  Widget _ulasan(Pal p, Map<String, dynamic> u) {
    final nama = (u['nama'] ?? 'Pasien').toString();
    final rating = ((u['rating'] as num?) ?? 5).toInt().clamp(0, 5);
    final teks = (u['teks'] ?? '').toString();
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: p.card(r: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.soft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  nama[0].toUpperCase(),
                  style: p.t(13, w: FontWeight.w800, color: p.accent),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(nama, style: p.t(13, w: FontWeight.w700)),
              ),
              for (var i = 0; i < 5; i++)
                Icon(
                  Icons.star_rounded,
                  size: 14,
                  color: i < rating
                      ? const Color(0xFFF59E0B)
                      : p.muted.withValues(alpha: 0.3),
                ),
            ],
          ),
          if (teks.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(teks, style: p.t(12, color: p.muted, h: 1.5)),
          ],
        ],
      ),
    );
  }
}

// ═════════════════════════ D3 — PILIH JADWAL ═════════════════════════

class PilihJadwalPage extends StatefulWidget {
  final DokterModel dokter;
  const PilihJadwalPage({super.key, required this.dokter});

  @override
  State<PilihJadwalPage> createState() => _PilihJadwalPageState();
}

class _PilihJadwalPageState extends State<PilihJadwalPage> {
  final _keluhan = TextEditingController();

  late final List<DateTime> _days = () {
    final n = DateTime.now();
    return List.generate(14, (i) => DateTime(n.year, n.month, n.day + i));
  }();

  late DateTime _date = _days.firstWhere(
    widget.dokter.praktikPada,
    orElse: () => _days.first,
  );

  String? _jam;
  int _jenis = 0; // 0 chat, 1 video

  @override
  void dispose() {
    _keluhan.dispose();
    super.dispose();
  }

  void _lanjut() {
    if (_jam == null) return;
    Get.to(
      () => KonfirmasiPage(
        dokter: widget.dokter,
        tanggal: _date,
        jam: _jam!,
        jenis: _jenis == 0 ? 'Chat' : 'Video Call',
        keluhan: _keluhan.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final d = widget.dokter;
    final adaHari = _days.any(d.praktikPada);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    children: [
                      SkRoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Get.back(),
                      ),
                      const SizedBox(width: 12),
                      Text('Pilih Jadwal', style: p.t(20, w: FontWeight.w800)),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: p.card(r: 28),
                          child: Row(
                            children: [
                              SkAvatar(foto: d.foto, nama: d.nama, size: 48),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      d.nama,
                                      style: p.t(14, w: FontWeight.w800),
                                    ),
                                    Text(
                                      d.spesialis,
                                      style: p.t(11, color: p.muted),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          '${_bulan[_date.month - 1]} ${_date.year}',
                          style: p.t(12, w: FontWeight.w600, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        if (!adaHari)
                          _info(
                            p,
                            Icons.event_busy_outlined,
                            'Belum ada hari praktik dalam 14 hari ke depan.',
                          )
                        else
                          SizedBox(
                            height: 78,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: _days.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, i) => _dateItem(p, _days[i]),
                            ),
                          ),
                        const SizedBox(height: 18),
                        Text(
                          'Pilih Jam Tersedia',
                          style: p.t(12, w: FontWeight.w600, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          childAspectRatio: 2.3,
                          mainAxisSpacing: 10,
                          crossAxisSpacing: 10,
                          children: [for (final j in d.slot) _slotItem(p, j)],
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Jenis konsultasi',
                          style: p.t(12, w: FontWeight.w600, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: p.card(r: 24),
                          child: Row(
                            children: [
                              _jenisItem(
                                p,
                                0,
                                Icons.chat_bubble_outline_rounded,
                                'Chat',
                              ),
                              _jenisItem(
                                p,
                                1,
                                Icons.videocam_outlined,
                                'Video Call',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Keluhan atau catatan',
                          style: p.t(12, w: FontWeight.w600, color: p.muted),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: p.card(r: 22),
                          child: TextField(
                            controller: _keluhan,
                            maxLines: 4,
                            maxLength: 300,
                            style: p.t(13),
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: 'Ceritakan keluhan atau topik yang ingin dikonsultasikan...',
                              hintStyle: p.t(13, color: p.muted),
                              counterStyle: p.t(10, color: p.muted),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 16 + _bot(context)),
                  child: SkPrimaryButton(
                    label: _jam == null ? 'Pilih jam dulu' : 'Lanjut',
                    onTap: _jam == null ? null : _lanjut,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _dateItem(Pal p, DateTime day) {
    final aktif = widget.dokter.praktikPada(day);
    final sel = _key(day) == _key(_date);
    return GestureDetector(
      onTap: aktif
          ? () => setState(() {
              _date = day;
              if (_jam != null && !_slotMasihAda(day, _jam!)) _jam = null;
            })
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 56,
        decoration: BoxDecoration(
          gradient: sel ? const LinearGradient(colors: Pal.gradient) : null,
          color: sel
              ? null
              : (aktif ? p.surface : p.surface.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: p.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _hariPendek[day.weekday - 1],
              style: p.t(
                11,
                w: FontWeight.w600,
                color: sel
                    ? Colors.white70
                    : (aktif ? p.muted : p.muted.withValues(alpha: 0.5)),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${day.day}',
              style: p.t(
                18,
                w: FontWeight.w800,
                color: sel
                    ? Colors.white
                    : (aktif ? p.text : p.muted.withValues(alpha: 0.5)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotItem(Pal p, String j) {
    final ada = _slotMasihAda(_date, j);
    final sel = _jam == j;
    return GestureDetector(
      onTap: ada ? () => setState(() => _jam = j) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: sel ? const LinearGradient(colors: Pal.gradient) : null,
          color: sel
              ? null
              : (ada ? p.surface : p.surface.withValues(alpha: 0.4)),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: ada ? p.border : p.muted.withValues(alpha: 0.25),
          ),
        ),
        child: Text(
          j,
          style: p.t(
            13,
            w: FontWeight.w800,
            color: sel
                ? Colors.white
                : (ada ? p.text : p.muted.withValues(alpha: 0.5)),
          ),
        ),
      ),
    );
  }

  Widget _jenisItem(Pal p, int i, IconData icon, String label) {
    final sel = _jenis == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _jenis = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: sel ? const LinearGradient(colors: Pal.gradient) : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: sel ? Colors.white : p.muted),
              const SizedBox(width: 6),
              Text(
                label,
                style: p.t(
                  12,
                  w: FontWeight.w700,
                  color: sel ? Colors.white : p.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═════════════════════════ D4 — KONFIRMASI ═════════════════════════

class KonfirmasiPage extends StatefulWidget {
  final DokterModel dokter;
  final DateTime tanggal;
  final String jam;
  final String jenis;
  final String keluhan;

  const KonfirmasiPage({
    super.key,
    required this.dokter,
    required this.tanggal,
    required this.jam,
    required this.jenis,
    required this.keluhan,
  });

  @override
  State<KonfirmasiPage> createState() => _KonfirmasiPageState();
}

class _KonfirmasiPageState extends State<KonfirmasiPage> {
  bool _saving = false;
  bool _sukses = false;

  /// ID dokumen dibuat deterministik (dokter + tanggal + jam). Kalau jam itu sudah
  /// dipesan pasien lain, rules menolak penulisan (permission-denied).
  Future<void> _simpan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _saving) return;
    setState(() => _saving = true);
    try {
      final db = FirebaseFirestore.instance;
      final u = await db.collection('users').doc(user.uid).get();
      final uData = u.data() ?? const <String, dynamic>{};
      final nama = (uData['nama'] ?? user.email ?? 'Pasien').toString();
      final fotoPasien = (uData['fotoUrl'] ?? uData['foto'] ?? '').toString();

      final dk = widget.dokter;
      final t = widget.tanggal;
      final parts = widget.jam.split(':');
      final waktu = DateTime(
        t.year,
        t.month,
        t.day,
        int.parse(parts[0]),
        int.parse(parts[1]),
      );
      final id = '${dk.id}_${_key(t)}_${parts[0]}${parts[1]}';

      await db
          .collection('konsultasi')
          .doc(id)
          .set({
            'pasienId': user.uid,
            'pasienNama': nama,
            if (fotoPasien.isNotEmpty) 'pasienFoto': fotoPasien,
            'dokterId': dk.id,
            'dokterNama': dk.nama,
            'spesialis': dk.spesialis,
            'tanggal': Timestamp.fromDate(DateTime(t.year, t.month, t.day)),
            'jam': widget.jam,
            'jadwal': Timestamp.fromDate(waktu),
            'jenis': widget.jenis,
            'keluhan': widget.keluhan,
            'status': 'menunggu',
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 12));

      if (mounted) setState(() => _sukses = true);
    } on FirebaseException catch (e) {
      Get.snackbar(
        'Booking gagal',
        e.code == 'permission-denied'
            ? 'Jam ini kemungkinan sudah dipesan pasien lain, atau akunmu belum berhak memesan. Coba pilih jam lain.'
            : 'Tidak bisa menyimpan (${e.code}).',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (_) {
      Get.snackbar(
        'Booking gagal',
        'Periksa koneksi internet lalu coba lagi.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final d = widget.dokter;
    final video = widget.jenis == 'Video Call';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkRoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () =>
                            _sukses ? Get.until((r) => r.isFirst) : Get.back(),
                      ),
                      // Indikator langkah: Konfirmasi → Berhasil
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: p.card(r: 20),
                        child: Row(
                          children: [
                            _step(p, 'Konfirmasi', !_sukses),
                            _step(p, 'Berhasil', _sukses),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      crossAxisAlignment: _sukses
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        if (_sukses) ...[
                          Container(
                            width: 84,
                            height: 84,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [Pal.ok, Color(0xFF22C55E)],
                              ),
                            ),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 48,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Jadwal Berhasil Dipesan',
                            textAlign: TextAlign.center,
                            style: p.t(24, w: FontWeight.w800, ls: -0.4),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Menunggu konfirmasi dari ${d.nama}.',
                            textAlign: TextAlign.center,
                            style: p.t(12, color: p.muted),
                          ),
                        ] else ...[
                          Text(
                            'Konfirmasi Jadwal',
                            style: p.t(28, w: FontWeight.w800, ls: -0.5),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Periksa kembali detail konsultasimu sebelum melanjutkan.',
                            style: p.t(12, color: p.muted),
                          ),
                        ],
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(18),
                          decoration: p.card(r: 28),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  SkAvatar(
                                    foto: d.foto,
                                    nama: d.nama,
                                    size: 48,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          d.nama,
                                          style: p.t(14, w: FontWeight.w800),
                                        ),
                                        Text(
                                          d.spesialis,
                                          style: p.t(11, color: p.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Divider(
                                height: 26,
                                color: p.muted.withValues(alpha: 0.15),
                              ),
                              _row(p, 'Tanggal', _tglPanjang(widget.tanggal)),
                              const SizedBox(height: 12),
                              _row(p, 'Jam', '${widget.jam} WIB', mono: true),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Jenis konsultasi',
                                    style: p.t(12, color: p.muted),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.soft,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          video
                                              ? Icons.videocam_outlined
                                              : Icons
                                                    .chat_bubble_outline_rounded,
                                          size: 13,
                                          color: p.accent,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          widget.jenis,
                                          style: p.t(
                                            11,
                                            w: FontWeight.w700,
                                            color: p.accent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              Divider(
                                height: 26,
                                color: p.muted.withValues(alpha: 0.15),
                              ),
                              Text(
                                'Keluhan atau catatan',
                                style: p.t(11, color: p.muted),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                widget.keluhan.isEmpty
                                    ? 'Tidak ada catatan.'
                                    : widget.keluhan,
                                style: p.t(13, h: 1.5),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 4, 20, 16 + _bot(context)),
                  child: _sukses
                      ? Column(
                          children: [
                            SkPrimaryButton(
                              label: 'Lihat Jadwal Saya',
                              onTap: () {
                                Get.until((r) => r.isFirst);
                                Get.to(() => const JadwalSayaPage());
                              },
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () => Get.until((r) => r.isFirst),
                              child: Text(
                                'Kembali ke Beranda',
                                style: p.t(
                                  13,
                                  w: FontWeight.w700,
                                  color: p.accent,
                                ),
                              ),
                            ),
                          ],
                        )
                      : SkPrimaryButton(
                          label: 'Konfirmasi Jadwal',
                          loading: _saving,
                          onTap: _simpan,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _step(Pal p, String label, bool aktif) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: aktif ? const LinearGradient(colors: Pal.gradient) : null,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: p.t(
          11,
          w: FontWeight.w700,
          color: aktif ? Colors.white : p.muted,
        ),
      ),
    );
  }

  Widget _row(Pal p, String k, String v, {bool mono = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(k, style: p.t(12, color: p.muted)),
        Text(
          v,
          style: p.t(13, w: FontWeight.w800, color: mono ? p.accent : p.text),
        ),
      ],
    );
  }
}

// ═════════════════════════ JADWAL KONSULTASI SAYA ═════════════════════════

class JadwalSayaPage extends StatelessWidget {
  const JadwalSayaPage({super.key});

  Color _warna(Pal p, String s) {
    switch (s.toLowerCase()) {
      case 'berlangsung':
      case 'terjadwal':
      case 'dikonfirmasi':
        return Pal.ok;
      case 'selesai':
        return p.accent;
      case 'dibatalkan':
        return Pal.danger;
      default:
        return Pal.warn;
    }
  }

  Future<void> _batal(
    BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> d,
  ) async {
    final p = Pal.of(context);
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.solid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Batalkan konsultasi?', style: p.t(16, w: FontWeight.w800)),
        content: Text(
          'Jadwal ini akan dibatalkan.',
          style: p.t(13, color: p.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Tidak', style: p.t(13, w: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Ya, batalkan',
              style: p.t(13, w: FontWeight.w800, color: Pal.danger),
            ),
          ),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await d.reference.update({'status': 'dibatalkan'});
    } catch (_) {
      Get.snackbar(
        'Gagal',
        'Jadwal tidak bisa dibatalkan.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SkBackdrop(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Row(
                    children: [
                      SkRoundButton(
                        icon: Icons.arrow_back_rounded,
                        onTap: () => Get.back(),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'Jadwal Konsultasi',
                        style: p.t(20, w: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: uid == null
                      ? Center(
                          child: Text(
                            'Sesi berakhir. Silakan masuk kembali.',
                            style: p.t(13, color: p.muted),
                          ),
                        )
                      : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('konsultasi')
                              .where('pasienId', isEqualTo: uid)
                              .snapshots(),
                          builder: (context, snap) {
                            if (snap.hasError) {
                              return Padding(
                                padding: const EdgeInsets.all(20),
                                child: _info(
                                  p,
                                  Icons.error_outline,
                                  'Gagal memuat jadwal.\n${snap.error}',
                                ),
                              );
                            }
                            if (!snap.hasData) {
                              return const Center(
                                child: CircularProgressIndicator(),
                              );
                            }
                            final docs = snap.data!.docs.toList()
                              ..sort((a, b) {
                                final ta = a.data()['jadwal'];
                                final tb = b.data()['jadwal'];
                                if (ta is Timestamp && tb is Timestamp) {
                                  return tb.compareTo(ta);
                                }
                                return 0;
                              });
                            if (docs.isEmpty) {
                              return Padding(
                                padding: const EdgeInsets.all(20),
                                child: _info(
                                  p,
                                  Icons.event_note_outlined,
                                  'Belum ada jadwal konsultasi.\nPilih dokter di tab Dokter untuk mulai.',
                                ),
                              );
                            }
                            return ListView.separated(
                              padding: EdgeInsets.fromLTRB(
                                20,
                                16,
                                20,
                                20 + _bot(context),
                              ),
                              itemCount: docs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (_, i) => _item(context, p, docs[i]),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    Pal p,
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final m = doc.data();
    final status = (m['status'] ?? 'menunggu').toString().toLowerCase();
    final warna = _warna(p, status);
    final tgl = m['tanggal'] is Timestamp
        ? _tglPanjang((m['tanggal'] as Timestamp).toDate())
        : '-';
    final dokterNama = (m['dokterNama'] ?? 'Dokter').toString();
    final video = m['jenis'] == 'Video Call';
    final berlangsung = status == 'berlangsung';
    final bisaMasukRuang =
        berlangsung ||
        status == 'terjadwal' ||
        status == 'dikonfirmasi' ||
        status == 'selesai';
    final bisaBatal =
        status == 'menunggu' ||
        status == 'pending' ||
        status == 'terjadwal' ||
        status == 'dikonfirmasi';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: p.card(r: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SkAvatar(
                foto: '',
                nama: (m['dokterNama'] ?? '?').toString(),
                size: 44,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (m['dokterNama'] ?? '-').toString(),
                      style: p.t(14, w: FontWeight.w800),
                    ),
                    Text(
                      (m['spesialis'] ?? '').toString(),
                      style: p.t(11, color: p.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  status[0].toUpperCase() + status.substring(1),
                  style: p.t(11, w: FontWeight.w800, color: warna),
                ),
              ),
            ],
          ),
          Divider(height: 22, color: p.muted.withValues(alpha: 0.15)),
          Row(
            children: [
              Icon(Icons.event_rounded, size: 15, color: p.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '$tgl • ${m['jam'] ?? '-'} WIB',
                  style: p.t(12, w: FontWeight.w700),
                ),
              ),
              Icon(
                video
                    ? Icons.videocam_outlined
                    : Icons.chat_bubble_outline_rounded,
                size: 15,
                color: p.muted,
              ),
              const SizedBox(width: 4),
              Text(
                (m['jenis'] ?? '-').toString(),
                style: p.t(11, color: p.muted),
              ),
            ],
          ),
          if ((m['keluhan'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              (m['keluhan']).toString(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: p.t(12, color: p.muted, h: 1.4),
            ),
          ],
          if (bisaMasukRuang || bisaBatal) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (bisaBatal)
                  GestureDetector(
                    onTap: () => _batal(context, doc),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Pal.danger.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        'Batalkan',
                        style: p.t(12, w: FontWeight.w700, color: Pal.danger),
                      ),
                    ),
                  ),
                if (bisaMasukRuang) ...[
                  if (bisaBatal) const SizedBox(width: 8),
                  if (berlangsung) ...[
                    GestureDetector(
                      onTap: () => Get.to(
                        () => VideoCallPage(
                          konsultasiId: doc.id,
                          namaLawan: dokterNama,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: p.soft,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.videocam_rounded,
                              size: 16,
                              color: p.accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Video',
                              style: p.t(
                                12,
                                w: FontWeight.w800,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    flex: bisaBatal ? 1 : 0,
                    child: GestureDetector(
                      onTap: () => Get.to(
                        () => KonsultasiRoomPage(
                          konsultasiId: doc.id,
                          isDokter: false,
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: berlangsung
                                ? const [Color(0xFF15803D), Color(0xFF16A34A)]
                                : Pal.gradient,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              status == 'selesai'
                                  ? Icons.history_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                status == 'selesai'
                                    ? 'Riwayat Chat'
                                    : berlangsung
                                    ? 'Masuk Ruang Chat'
                                    : 'Ruang Konsultasi',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: p.t(
                                  12,
                                  w: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}
