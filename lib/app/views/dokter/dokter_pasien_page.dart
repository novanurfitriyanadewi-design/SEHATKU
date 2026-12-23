import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import 'konsultasi_room_page.dart';

class DokterPasienPage extends StatefulWidget {
  const DokterPasienPage({super.key});

  @override
  State<DokterPasienPage> createState() => _DokterPasienPageState();
}

class _DokterPasienPageState extends State<DokterPasienPage> {
  static const Color primary = Color(0xFF1765C0);
  static const Color bg = Color(0xFFF3F7FC);
  static const Color green = Color(0xFF12864B);
  static const Color orange = Color(0xFFC25E0A);
  static const Color border = Color(0xFFE6EDF5);

  static const List<String> _tabs = ['Permintaan', 'Mendatang', 'Selesai'];

  static const List<String> _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  final String _collection = 'konsultasi';

  int _tab = 0;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  TextStyle _text(
      double size, {
        FontWeight weight = FontWeight.normal,
        Color color = const Color(0xFF26364A),
      }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  // =========================
  // HELPER DATA
  // =========================

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _status(Map<String, dynamic> data) =>
      (data['status'] ?? '').toString().toLowerCase();

  bool _inTab(int tab, String status) {
    switch (tab) {
      case 0:
        return ['pending', 'menunggu', 'permintaan_baru'].contains(status);
      case 1:
        return ['terjadwal', 'berlangsung'].contains(status);
      default:
        return status == 'selesai';
    }
  }

  /// Contoh hasil: "Siti, 24 th, Perempuan"
  String _patientTitle(Map<String, dynamic> data) {
    final name =
    (data['pasienNama'] ?? data['namaPasien'] ?? 'Pasien').toString();
    final age = data['pasienUmur'] ?? data['umur'];
    final gender =
    (data['pasienGender'] ?? data['jenisKelamin'] ?? '').toString();

    return [
      name,
      if (age != null && age.toString().isNotEmpty) '$age th',
      if (gender.isNotEmpty) gender,
    ].join(', ');
  }

  String _photo(Map<String, dynamic> data) =>
      (data['pasienFoto'] ?? data['fotoPasien'] ?? '').toString();

  bool _isVideo(Map<String, dynamic> data) {
    final type =
    (data['jenis'] ?? data['jenisKonsultasi'] ?? 'chat').toString();
    return type.toLowerCase().contains('video');
  }

  String _dayLabel(DateTime? d) {
    if (d == null) return '';

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(d.year, d.month, d.day);
    final diff = target.difference(today).inDays;

    if (diff == 0) return 'Hari ini';
    if (diff == 1) return 'Besok';
    if (diff == -1) return 'Kemarin';
    return '${d.day} ${_months[d.month - 1]} ${d.year}';
  }

  /// Contoh hasil: "Hari ini • 13:00 WIB"
  String _schedule(Map<String, dynamic> data) {
    final day = _dayLabel(_date(data['tanggal']));
    final time = (data['waktu'] ?? data['jam'] ?? '').toString();

    return [
      if (day.isNotEmpty) day,
      if (time.isNotEmpty) '$time WIB',
    ].join(' • ');
  }

  // =========================
  // AKSI
  // =========================

  Future<bool> _updateStatus(String id, String status) async {
    try {
      await FirebaseFirestore.instance.collection(_collection).doc(id).update({
        'status': status,
        if (status == 'berlangsung') 'mulaiAt': FieldValue.serverTimestamp(),
      });

      final message = {
        'terjadwal': 'Permintaan konsultasi diterima.',
        'dibatalkan': 'Permintaan konsultasi ditolak.',
        'berlangsung': 'Konsultasi berhasil dimulai.',
      }[status] ??
          'Status konsultasi diperbarui.';

      Get.snackbar(
        'Berhasil',
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: green,
        colorText: Colors.white,
      );
      return true;
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat memperbarui konsultasi: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
      return false;
    }
  }

  // Masuk ke ruang konsultasi (chat & video call)
  Future<void> _masukRoom(String id, String status) async {
    if (status == 'terjadwal' && !await _updateStatus(id, 'berlangsung')) {
      return;
    }
    Get.to(() => KonsultasiRoomPage(konsultasiId: id, isDokter: true));
  }

  Future<void> _confirmReject(String id) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Tolak permintaan?',
          style: _text(15, weight: FontWeight.w700),
        ),
        content: Text(
          'Pasien akan diberi tahu bahwa permintaan konsultasinya ditolak.',
          style: _text(12, color: Colors.grey.shade700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: _text(12, color: Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              'Tolak',
              style: _text(12, weight: FontWeight.w700, color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (yes == true) _updateStatus(id, 'dibatalkan');
  }

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return const Center(child: Text('Silakan login terlebih dahulu.'));
    }

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 16),
                _buildTabs(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  // =========================
  // HEADER
  // =========================

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.medical_services, color: primary, size: 13),
              const SizedBox(width: 5),
              Text('Halaman Dokter', style: _text(10, weight: FontWeight.w600)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text('Konsultasi', style: _text(26, weight: FontWeight.w700)),
        const SizedBox(height: 2),
        Text(
          'Kelola permintaan dan jadwal pasienmu.',
          style: _text(11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  // =========================
  // TAB
  // =========================

  Widget _buildTabs() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: border),
      ),
      child: Row(
        children: List.generate(_tabs.length, (i) {
          final selected = i == _tab;

          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _tab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: Text(
                  _tabs[i],
                  style: _text(
                    11,
                    weight: FontWeight.w600,
                    color: selected ? Colors.white : Colors.grey.shade700,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // =========================
  // DAFTAR KONSULTASI
  // =========================

  Widget _buildList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(_collection)
          .where('dokterId', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Gagal mengambil data konsultasi:\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs
            .where((d) => _inTab(_tab, _status(d.data())))
            .toList();

        // Selesai: terbaru dulu. Lainnya: yang paling dekat dulu.
        docs.sort((a, b) {
          final da = _date(a.data()['tanggal']);
          final db = _date(b.data()['tanggal']);

          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;

          return _tab == 2 ? db.compareTo(da) : da.compareTo(db);
        });

        if (docs.isEmpty) return _buildEmpty();

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          itemCount: docs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => _buildCard(docs[i]),
        );
      },
    );
  }

  Widget _buildEmpty() {
    const messages = [
      'Belum ada permintaan konsultasi.',
      'Belum ada konsultasi mendatang.',
      'Belum ada konsultasi yang selesai.',
    ];
    const icons = [
      Icons.inbox_outlined,
      Icons.event_available_outlined,
      Icons.task_alt_outlined,
    ];

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icons[_tab], size: 44, color: Colors.grey.shade400),
          const SizedBox(height: 10),
          Text(messages[_tab], style: _text(11, color: Colors.grey)),
        ],
      ),
    );
  }

  // =========================
  // KARTU PASIEN
  // =========================

  Widget _buildCard(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final photo = _photo(data);
    final status = _status(data);
    final video = _isVideo(data);

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: bg,
                backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? const Icon(Icons.person, color: primary)
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _patientTitle(data),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text(13, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _schedule(data),
                      style: _text(10, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [_typeChip(video), _statusChip(status)],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            (data['keluhan'] ?? 'Tidak ada keterangan keluhan.').toString(),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _text(10, color: Colors.grey.shade700),
          ),
          ..._buildActions(doc.id, status),
        ],
      ),
    );
  }

  // Chip "Chat" / "Video Call"
  Widget _typeChip(bool video) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            video ? Icons.videocam_outlined : Icons.chat_bubble_outline,
            size: 11,
            color: primary,
          ),
          const SizedBox(width: 4),
          Text(
            video ? 'Video Call' : 'Chat',
            style: _text(9, weight: FontWeight.w600, color: primary),
          ),
        ],
      ),
    );
  }

  // Chip status: Menunggu / Terjadwal / Berlangsung / Selesai
  Widget _statusChip(String status) {
    late final String label;
    late final Color color;

    switch (status) {
      case 'terjadwal':
        label = 'Terjadwal';
        color = primary;
        break;
      case 'berlangsung':
        label = 'Berlangsung';
        color = green;
        break;
      case 'selesai':
        label = 'Selesai';
        color = green;
        break;
      default:
        label = 'Menunggu';
        color = orange;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: _text(9, weight: FontWeight.w600, color: Colors.white),
      ),
    );
  }

  // Tombol aksi sesuai status
  List<Widget> _buildActions(String id, String status) {
    // Permintaan baru: Tolak / Terima
    if (_inTab(0, status)) {
      return [
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _confirmReject(id),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: Color(0xFFE7A7A7)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Tolak',
                  style: _text(11, weight: FontWeight.w600, color: Colors.red),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _updateStatus(id, 'terjadwal'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: green,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Terima',
                  style: _text(
                    11,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ];
    }

    // Mendatang: Mulai / Masuk Ruang Konsultasi
    if (status == 'terjadwal' || status == 'berlangsung') {
      final starting = status == 'terjadwal';

      return [
        const SizedBox(height: 14),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _masukRoom(id, status),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
            ),
            child: Text(
              starting ? 'Mulai Konsultasi' : 'Masuk Ruang Konsultasi',
              style: _text(11, weight: FontWeight.w600, color: Colors.white),
            ),
          ),
        ),
      ];
    }

    // Selesai: tidak ada tombol
    return const [];
  }
}