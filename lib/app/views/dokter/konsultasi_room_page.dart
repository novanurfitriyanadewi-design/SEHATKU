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

  static const _balasanCepat = [
    'Berapa banyak minum Anda hari ini?',
    'Bagaimana pola tidur Anda?',
    'Sejak kapan keluhan terasa?',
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
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    // Memperbarui penghitung durasi setiap detik
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    _input.dispose();
    super.dispose();
  }

  TextStyle _text(double size,
      {FontWeight weight = FontWeight.normal,
        Color color = const Color(0xFF26364A)}) =>
      GoogleFonts.poppins(fontSize: size, fontWeight: weight, color: color);

  void _error(Object e) => Get.snackbar('Gagal', '$e',
      snackPosition: SnackPosition.BOTTOM);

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

  Future<void> _videoCall({bool undang = true}) async {
    if (undang) {
      await _kirim(
        'Ayo bergabung ke video call.',
        tipe: 'video',
      );
    }

    Get.to(
          () => VideoCallPage(
        konsultasiId: widget.konsultasiId,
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
              child: const Text('Batal')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Akhiri')),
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

        final aktif = data['status'] == 'berlangsung';
        final nama = widget.isDokter
            ? data['pasienNama'] ?? data['namaPasien'] ?? 'Pasien'
            : data['dokterNama'] ?? data['namaDokter'] ?? 'Dokter';

        return Scaffold(
          backgroundColor: bg,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            titleSpacing: 0,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$nama', style: _text(14, weight: FontWeight.w700)),
                Text(
                  aktif
                      ? 'Berlangsung, ${_durasi(data['mulaiAt'])}'
                      : data['status'] == 'selesai'
                      ? 'Konsultasi selesai'
                      : 'Menunggu dokter memulai',
                  style: _text(10, color: primary),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: 'Video call',
                onPressed: aktif ? _videoCall : null,
                icon: const Icon(Icons.videocam_outlined),
              ),
              if (widget.isDokter && aktif)
                TextButton(
                  onPressed: _akhiri,
                  child: Text('Akhiri',
                      style: _text(11,
                          weight: FontWeight.w700, color: Colors.red)),
                ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(child: _daftarPesan(aktif)),
                if (aktif) _kolomInput(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _daftarPesan(bool aktif) {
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
              child: Text('Belum ada pesan.',
                  style: _text(11, color: Colors.grey)));
        }

        return ListView.builder(
          reverse: true,
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, i) => _gelembung(docs[i].data(), aktif),
        );
      },
    );
  }

  Widget _gelembung(Map<String, dynamic> m, bool aktif) {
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
                maxWidth: MediaQuery.sizeOf(context).width * 0.75),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: saya ? primary : Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${m['teks'] ?? ''}',
                    style: _text(12,
                        color: saya ? Colors.white : const Color(0xFF26364A))),
                if (m['tipe'] == 'video' && aktif)
                  FilledButton.tonalIcon(
                    onPressed: () => _videoCall(undang: false),
                    icon: const Icon(Icons.videocam),
                    label: const Text('Gabung'),
                  ),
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
    void kirim() {
      final teks = _input.text;
      _input.clear();
      _kirim(teks);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      child: Column(
        children: [
          if (widget.isDokter)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final t in _balasanCepat)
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