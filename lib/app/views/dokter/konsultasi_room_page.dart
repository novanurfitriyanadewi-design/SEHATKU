import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'vidio_call.dart';

/// Room konsultasi, dipakai oleh dokter maupun pasien.
/// Dokter : KonsultasiRoomPage(konsultasiId: id, isDokter: true)
/// Pasien : KonsultasiRoomPage(konsultasiId: id, isDokter: false)
class KonsultasiRoomPage extends StatefulWidget {
  const KonsultasiRoomPage({
    super.key,
    required this.konsultasiId,
    required this.isDokter,
  });

  final String konsultasiId;
  final bool isDokter;

  @override
  State<KonsultasiRoomPage> createState() => _KonsultasiRoomPageState();
}

class _KonsultasiRoomPageState extends State<KonsultasiRoomPage> {
  static const primary = Color(0xFF1765C0);
  static const bg = Color(0xFFF3F7FC);

  static const _balasanCepatDokter = [
    'Berapa banyak minum Anda hari ini?',
    'Bagaimana pola tidur Anda?',
    'Sejak kapan keluhan terasa?',
  ];

  static const _balasanCepatPasien = [
    'Halo Dok, saya sudah siap konsultasi.',
    'Keluhan ini sudah terasa sejak kemarin.',
    'Terima kasih atas sarannya, Dok.',
  ];

  final _input = TextEditingController();
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

  late final _doc = FirebaseFirestore.instance
      .collection('konsultasi')
      .doc(widget.konsultasiId);
  late final _room = _doc.snapshots();
  late final _pesan = _doc
      .collection('pesan')
      .orderBy('createdAt', descending: true)
      .snapshots();
  late final _call = _doc.collection('call').doc('aktif').snapshots();
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _input.dispose();
    super.dispose();
  }

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.normal,
    Color color = const Color(0xFF26364A),
  }) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);

  void _error(Object e) => Get.snackbar(
        'Gagal',
        '$e',
        snackPosition: SnackPosition.BOTTOM,
      );

  Future<void> _mulaiSesiDariRoom() async {
    try {
      await _doc.update({
        'status': 'berlangsung',
        'mulaiAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _error(e);
    }
  }

  Future<void> _kirim(String teks, {String tipe = 'teks'}) async {
    if (teks.trim().isEmpty) return;
    try {
      await _doc.collection('pesan').add({
        'senderId': uid,
        'teks': teks.trim(),
        'tipe': tipe,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      _error(e);
    }
  }

  Future<void> _videoCall({bool undang = true, required String namaLawan}) async {
    if (undang) {
      await _kirim(
        'Mengundang bergabung ke video call.',
        tipe: 'video',
      );
    }
    if (!mounted) return;
    Get.to(
      () => VideoCallPage(
        konsultasiId: widget.konsultasiId,
        namaLawan: namaLawan,
      ),
    );
  }

  Future<void> _akhiri() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Akhiri konsultasi?'),
        content: const Text('Pesan tidak bisa dikirim lagi setelah diakhiri.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Akhiri'),
          ),
        ],
      ),
    );
    if (yes != true) return;
    try {
      await _doc.update({'status': 'selesai'});
    } catch (e) {
      _error(e);
    }
  }

  String _durasi(dynamic mulai) {
    if (mulai is! Timestamp) return '00:00';
    final d = DateTime.now().difference(mulai.toDate());
    final s = d.isNegative ? 0 : d.inSeconds;
    return '${(s ~/ 60).toString().padLeft(2, '0')}:'
        '${(s % 60).toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _room,
      builder: (context, snapshot) {
        final data = snapshot.data?.data();
        if (data == null) {
          return Scaffold(
            appBar: AppBar(),
            body: Center(
              child: snapshot.hasError || snapshot.hasData
                  ? const Text('Konsultasi tidak dapat dibuka.')
                  : const CircularProgressIndicator(),
            ),
          );
        }

        final status = (data['status'] ?? 'menunggu').toString().toLowerCase();
        final aktif = status == 'berlangsung';
        final nama = (widget.isDokter
                ? data['pasienNama'] ?? data['namaPasien'] ?? 'Pasien'
                : data['dokterNama'] ?? data['namaDokter'] ?? 'Dokter')
            .toString();

        final subStatus = aktif
            ? 'Berlangsung, ${_durasi(data['mulaiAt'])}'
            : status == 'selesai'
                ? 'Konsultasi selesai'
                : status == 'dibatalkan'
                    ? 'Konsultasi dibatalkan'
                    : (status == 'terjadwal' || status == 'dikonfirmasi')
                        ? 'Menunggu dokter memulai sesi'
                        : 'Menunggu konfirmasi dokter';

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(nama, style: _text(14, weight: FontWeight.w700)),
                Text(subStatus, style: _text(10, color: primary)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Video call',
                onPressed: aktif ? () => _videoCall(namaLawan: nama) : null,
                icon: const Icon(Icons.videocam_outlined),
              ),
              if (widget.isDokter && aktif)
                TextButton(
                  onPressed: _akhiri,
                  child: Text(
                    'Akhiri',
                    style: _text(
                      11,
                      weight: FontWeight.w700,
                      color: Colors.red,
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (!aktif) _bannerStatus(status),
                if (aktif) _bannerVideoCallAktif(nama),
                Expanded(child: _daftarPesan(aktif, nama)),
                if (aktif) _kolomInput(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _bannerStatus(String status) {
    final String pesan;
    if (status == 'selesai') {
      pesan = 'Konsultasi telah selesai. Anda dapat membaca riwayat pesan di bawah.';
    } else if (status == 'dibatalkan') {
      pesan = 'Konsultasi ini telah dibatalkan.';
    } else if (status == 'terjadwal' || status == 'dikonfirmasi') {
      pesan = widget.isDokter
          ? 'Jadwal sudah dikonfirmasi. Mulai sesi agar chat & video call aktif.'
          : 'Jadwal sudah dikonfirmasi. Menunggu dokter memulai sesi konsultasi...';
    } else {
      pesan = 'Menunggu dokter menerima permintaan konsultasi.';
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      color: primary.withValues(alpha: 0.08),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 18, color: primary),
          const SizedBox(width: 10),
          Expanded(child: Text(pesan, style: _text(11, color: primary))),
          if (widget.isDokter &&
              (status == 'terjadwal' || status == 'dikonfirmasi'))
            FilledButton(
              onPressed: _mulaiSesiDariRoom,
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              child: Text(
                'Mulai',
                style: _text(11, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }

  Widget _bannerVideoCallAktif(String namaLawan) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _call,
      builder: (context, snap) {
        final callData = snap.data?.data();
        if (callData == null) return const SizedBox.shrink();
        final statusCall = (callData['status'] ?? '').toString();
        final callerId = (callData['callerId'] ?? '').toString();
        if (callerId.isEmpty ||
            callerId == uid ||
            (statusCall != 'calling' && statusCall != 'connected')) {
          return const SizedBox.shrink();
        }

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 0),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF12864B),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              const Icon(Icons.videocam_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panggilan Video Berlangsung',
                      style: _text(
                        12,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      '$namaLawan mengundang Anda bergabung',
                      style: _text(10, color: Colors.white70),
                    ),
                  ],
                ),
              ),
              ElevatedButton(
                onPressed: () =>
                    _videoCall(undang: false, namaLawan: namaLawan),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF12864B),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: Text(
                  'Gabung',
                  style: _text(
                    11,
                    weight: FontWeight.w700,
                    color: const Color(0xFF12864B),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _daftarPesan(bool aktif, String namaLawan) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _pesan,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Gagal memuat pesan: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;
        if (docs.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                aktif
                    ? 'Ruang konsultasi aktif. Kirim pesan atau tekan ikon kamera untuk video call dengan $namaLawan.'
                    : 'Belum ada pesan.',
                textAlign: TextAlign.center,
                style: _text(11, color: Colors.grey),
              ),
            ),
          );
        }

        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) =>
              _gelembung(docs[i].data(), aktif, namaLawan),
        );
      },
    );
  }

  Widget _gelembung(Map<String, dynamic> m, bool aktif, String namaLawan) {
    final saya = m['senderId'] == uid;
    final waktu = m['createdAt'];
    final jam = waktu is Timestamp
        ? TimeOfDay.fromDateTime(waktu.toDate()).format(context)
        : 'Mengirim...';

    return Align(
      alignment: saya ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
            saya ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.75,
            ),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: saya ? primary : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${m['teks'] ?? ''}',
                  style: _text(
                    12,
                    color: saya ? Colors.white : const Color(0xFF26364A),
                  ),
                ),
                if (m['tipe'] == 'video' && aktif) ...[
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: () =>
                        _videoCall(undang: false, namaLawan: namaLawan),
                    icon: const Icon(Icons.videocam),
                    label: const Text('Gabung Video Call'),
                  ),
                ],
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 3, 4, 10),
            child: Text(jam, style: _text(9, color: Colors.grey)),
          ),
        ],
      ),
    );
  }

  Widget _kolomInput() {
    final saran =
        widget.isDokter ? _balasanCepatDokter : _balasanCepatPasien;

    void kirim() {
      final teks = _input.text;
      _input.clear();
      _kirim(teks);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final t in saran)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      label: Text(t, style: _text(10)),
                      onPressed: () => _kirim(t),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _input,
            minLines: 1,
            maxLines: 4,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => kirim(),
            style: _text(12),
            decoration: InputDecoration(
              hintText: 'Tulis pesan...',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
              suffixIcon: IconButton(
                tooltip: 'Kirim',
                onPressed: kirim,
                icon: const Icon(Icons.send, color: primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
