
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

// ======================================================
// WARNA
// ======================================================

class _C {
  static const bg = Color(0xFFF3F6FB);
  static const navy = Color(0xFF14264A);
  static const blue = Color(0xFF2563EB);
  static const blueDark = Color(0xFF1E40AF);
  static const teal = Color(0xFF0F766E);
  static const grey = Color(0xFF6B7280);
  static const border = Color(0xFFE5E9F0);
  static const red = Color(0xFFDC2626);
  static const orange = Color(0xFFF59E0B);
}

// ======================================================
// TEXT STYLE
// ======================================================

TextStyle _t(
    double size, {
      FontWeight w = FontWeight.w500,
      Color color = _C.navy,
      double? height,
    }) {
  return GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: w,
    color: color,
    height: height,
  );
}

// ======================================================
// HALAMAN MANAJEMEN DOKTER
// ======================================================

class AdminDokterPage extends StatefulWidget {
  const AdminDokterPage({super.key});

  @override
  State<AdminDokterPage> createState() => _AdminDokterPageState();
}

class _AdminDokterPageState extends State<AdminDokterPage> {
  final TextEditingController _searchCtrl = TextEditingController();

  String _query = '';
  String _selectedFilter = 'all';

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _dokterStream =
  FirebaseFirestore.instance
      .collection('users')
      .where('role', isEqualTo: 'dokter')
      .snapshots();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ====================================================
  // UPDATE STATUS DOKTER
  // ====================================================

  Future<void> _setStatus(
      String uid,
      String status, {
        String? alasan,
      }) async {
    try {
      final Map<String, dynamic> updateData = {
        'status': status,
      };

      if (status == 'rejected') {
        updateData['alasanPenolakan'] =
        (alasan == null || alasan.trim().isEmpty)
            ? 'Dokumen tidak memenuhi syarat'
            : alasan.trim();
      } else if (status == 'active') {
        updateData['alasanPenolakan'] = FieldValue.delete();
      }

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update(updateData);

      Get.snackbar(
        status == 'active' ? 'Disetujui' : 'Ditolak',
        status == 'active'
            ? 'Dokter berhasil disetujui. Akun sekarang aktif.'
            : 'Pendaftaran dokter telah ditolak.',
        backgroundColor: Colors.white,
        colorText: _C.navy,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Terjadi kesalahan: $e',
        backgroundColor: Colors.white,
        colorText: _C.red,
        margin: const EdgeInsets.all(16),
      );
    }
  }

  // ====================================================
  // DIALOG PENOLAKAN
  // ====================================================

  void _showRejectDialog(String uid, String nama) {
    final reasonCtrl = TextEditingController();

    Get.dialog(
      AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEE2E2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.cancel_outlined,
                color: _C.red,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Tolak Pendaftaran',
                style: _t(16, w: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Berikan alasan penolakan untuk $nama agar tenaga medis dapat memperbaikinya:',
              style: _t(12.5, color: _C.grey, height: 1.4),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              style: _t(13),
              decoration: InputDecoration(
                hintText: 'Contoh: Nomor STR tidak valid atau kedaluwarsa',
                hintStyle: _t(12, color: _C.grey),
                filled: true,
                fillColor: _C.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: _C.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: _C.red,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Batal',
              style: _t(
                13,
                w: FontWeight.w600,
                color: _C.grey,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final alasan = reasonCtrl.text.trim();
              Get.back();

              _setStatus(
                uid,
                'rejected',
                alasan: alasan.isEmpty
                    ? 'Dokumen tidak memenuhi syarat'
                    : alasan,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _C.red,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: Text(
              'Konfirmasi Tolak',
              style: _t(
                12.5,
                w: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    ).whenComplete(() => reasonCtrl.dispose());
  }

  // ====================================================
  // DIALOG DETAIL DOKTER
  // ====================================================

  void _showDetail(String uid, Map<String, dynamic> d) {
    String v(String key) => (d[key] ?? '-').toString();

    final nama = v('nama');
    final status = (d['status'] ?? 'pending').toString();
    final foto = d['fotoUrl']?.toString();

    Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _buildAvatar(nama, foto, radius: 28),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama,
                              style: _t(16.5, w: FontWeight.w800),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              v('spesialis'),
                              style: _t(
                                12.5,
                                w: FontWeight.w600,
                                color: _C.teal,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildStatusBadge(status),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Divider(color: _C.border, height: 1),
                  const SizedBox(height: 16),

                  _detailRow(
                    Icons.email_outlined,
                    'Email',
                    v('email'),
                  ),
                  _detailRow(
                    Icons.badge_outlined,
                    'Nomor STR',
                    v('nomorStr'),
                  ),
                  _detailRow(
                    Icons.local_hospital_outlined,
                    'Tempat Praktik',
                    v('tempatPraktik'),
                  ),
                  _detailRow(
                    Icons.chat_bubble_outline_rounded,
                    'Total Konsultasi',
                    '${d['totalKonsultasi'] ?? 0} sesi selesai',
                  ),

                  if (status == 'rejected' &&
                      d['alasanPenolakan'] != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFFECACA),
                        ),
                      ),
                      child: Text(
                        'Alasan Penolakan: ${v('alasanPenolakan')}',
                        style: _t(
                          12,
                          w: FontWeight.w600,
                          color: _C.red,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      if (status == 'pending') ...[
                        Expanded(
                          child: _actionButton(
                            'Tolak',
                            bg: const Color(0xFFFDE8EA),
                            fg: _C.red,
                            onTap: () {
                              Get.back();
                              _showRejectDialog(uid, nama);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _actionButton(
                            'Setujui Akun',
                            bg: _C.teal,
                            fg: Colors.white,
                            onTap: () {
                              Get.back();
                              _setStatus(uid, 'active');
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: _actionButton(
                          'Tutup',
                          bg: _C.bg,
                          fg: _C.navy,
                          border: _C.border,
                          onTap: () => Get.back(),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: _C.blue),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: _t(11, color: _C.grey)),
                Text(
                  value,
                  style: _t(13, w: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // BUILD UTAMA
  // ====================================================

  @override
  Widget build(BuildContext context) {
    final sw = MediaQuery.of(context).size.width;
    final horizontalPadding =
    sw >= 1100 ? 32.0 : (sw >= 700 ? 24.0 : 16.0);

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _dokterStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'Gagal memuat data dokter:\n${snap.error}',
              textAlign: TextAlign.center,
              style: _t(13, color: _C.grey),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final allDocs = snap.data!.docs;

        int countPending = 0;
        int countActive = 0;
        int countRejected = 0;

        for (final doc in allDocs) {
          final status = doc.data()['status']?.toString();

          if (status == 'pending') countPending++;
          if (status == 'active') countActive++;
          if (status == 'rejected') countRejected++;
        }

        final filtered = allDocs.where((doc) {
          final d = doc.data();
          final status = d['status']?.toString() ?? '';

          if (_selectedFilter != 'all' &&
              status != _selectedFilter) {
            return false;
          }

          if (_query.isNotEmpty) {
            final q = _query.toLowerCase();
            final nama = (d['nama'] ?? '').toString().toLowerCase();
            final spesialis =
            (d['spesialis'] ?? '').toString().toLowerCase();
            final str =
            (d['nomorStr'] ?? '').toString().toLowerCase();
            final tempat =
            (d['tempatPraktik'] ?? '').toString().toLowerCase();

            return nama.contains(q) ||
                spesialis.contains(q) ||
                str.contains(q) ||
                tempat.contains(q);
          }

          return true;
        }).toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            16,
            horizontalPadding,
            28,
          ),
          children: [
            _buildTopBanner(
              total: allDocs.length,
              pending: countPending,
              active: countActive,
              rejected: countRejected,
            ),
            const SizedBox(height: 18),

            // Search dan filter
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth >= 850) {
                  return Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildSearchBar(),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        flex: 6,
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: _buildFilterChips(
                            all: allDocs.length,
                            pending: countPending,
                            active: countActive,
                            rejected: countRejected,
                          ),
                        ),
                      ),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchBar(),
                    const SizedBox(height: 12),
                    _buildFilterChips(
                      all: allDocs.length,
                      pending: countPending,
                      active: countActive,
                      rejected: countRejected,
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 18),

            // Header daftar dokter
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Daftar Tenaga Medis',
                  style: _t(15.5, w: FontWeight.w800),
                ),
                Flexible(
                  child: Text(
                    'Menampilkan ${filtered.length} dari ${allDocs.length} dokter',
                    textAlign: TextAlign.end,
                    style: _t(11.5, color: _C.grey),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Daftar kartu dokter
            if (filtered.isEmpty)
              _buildEmptyState()
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth >= 1100
                      ? 3
                      : (constraints.maxWidth >= 680 ? 2 : 1);

                  final cardWidth =
                      (constraints.maxWidth - 14 * (cols - 1)) /
                          cols;

                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: filtered.map((doc) {
                      return SizedBox(
                        width: cardWidth,
                        child: _buildDoctorItemCard(
                          doc.id,
                          doc.data(),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
          ],
        );
      },
    );
  }

  // ====================================================
  // EMPTY STATE
  // ====================================================

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 48,
        horizontal: 20,
      ),
      alignment: Alignment.center,
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: const BoxDecoration(
              color: _C.bg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.medical_services_outlined,
              size: 30,
              color: _C.grey,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Tidak ada data dokter ditemukan',
            style: _t(14, w: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Coba ubah kata kunci pencarian atau pilih filter status lainnya.',
            textAlign: TextAlign.center,
            style: _t(12, color: _C.grey),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // BANNER HEADER DAN STATISTIK
  // ====================================================

  Widget _buildTopBanner({
    required int total,
    required int pending,
    required int active,
    required int rejected,
  }) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [_C.blue, _C.blueDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: _C.blue.withValues(alpha: 0.24),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -25,
            top: -25,
            child: Container(
              width: 130,
              height: 130,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.08),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.medical_services_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Manajemen Dokter',
                            style: _t(
                              19,
                              w: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Verifikasi STR, kelola pendaftaran, dan pantau status aktif tenaga medis.',
                            style: _t(
                              12,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                LayoutBuilder(
                  builder: (context, constraints) {
                    final stats = [
                      _miniStat(
                        'Total Dokter',
                        '$total',
                        Icons.groups_rounded,
                      ),
                      _miniStat(
                        'Menunggu',
                        '$pending',
                        Icons.hourglass_top_rounded,
                      ),
                      _miniStat(
                        'Dokter Aktif',
                        '$active',
                        Icons.verified_rounded,
                      ),
                      _miniStat(
                        'Ditolak',
                        '$rejected',
                        Icons.block_rounded,
                      ),
                    ];

                    if (constraints.maxWidth >= 600) {
                      return Row(
                        children: stats.map((item) {
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: item,
                            ),
                          );
                        }).toList(),
                      );
                    }

                    return GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics:
                      const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      mainAxisExtent: 58,
                      children: stats,
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(
      String label,
      String value,
      IconData icon,
      ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.white, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: _t(
                    15,
                    w: FontWeight.w800,
                    color: Colors.white,
                    height: 1.1,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(10.5, color: Colors.white70),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ====================================================
  // SEARCH BAR
  // ====================================================

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _C.border),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14264A).withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (val) {
          setState(() => _query = val.trim());
        },
        style: _t(13),
        decoration: InputDecoration(
          hintText:
          'Cari nama dokter, spesialisasi, rumah sakit, atau STR...',
          hintStyle: _t(12.5, color: _C.grey),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _C.blue,
            size: 20,
          ),
          suffixIcon: _query.isNotEmpty
              ? IconButton(
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: _C.grey,
            ),
            onPressed: () {
              _searchCtrl.clear();
              setState(() => _query = '');
            },
          )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
        ),
      ),
    );
  }

  // ====================================================
  // FILTER STATUS
  // ====================================================

  Widget _buildFilterChips({
    required int all,
    required int pending,
    required int active,
    required int rejected,
  }) {
    final items = [
      ('all', 'Semua ($all)'),
      ('pending', 'Pending ($pending)'),
      ('active', 'Aktif ($active)'),
      ('rejected', 'Ditolak ($rejected)'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((item) {
          final key = item.$1;
          final label = item.$2;
          final isSelected = _selectedFilter == key;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() => _selectedFilter = key);
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 15,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected ? _C.blue : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? _C.blue : _C.border,
                    ),
                    boxShadow: isSelected
                        ? [
                      BoxShadow(
                        color: _C.blue.withValues(alpha: 0.25),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ]
                        : null,
                  ),
                  child: Text(
                    label,
                    style: _t(
                      12,
                      w: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: isSelected ? Colors.white : _C.navy,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ====================================================
  // KARTU DOKTER
  // ====================================================

  Widget _buildDoctorItemCard(
      String uid,
      Map<String, dynamic> d,
      ) {
    String v(String key) => (d[key] ?? '-').toString();

    final nama = v('nama');
    final spesialis = v('spesialis');
    final tempat = v('tempatPraktik');
    final nomorStr = v('nomorStr');
    final status = (d['status'] ?? 'pending').toString();
    final foto = d['fotoUrl']?.toString();
    final totalKonsultasi = d['totalKonsultasi'] ?? 0;
    final alasan =
    (d['alasanPenolakan'] ?? 'Dokumen STR kedaluwarsa')
        .toString();

    final accentColor = status == 'active'
        ? _C.teal
        : (status == 'rejected' ? _C.red : _C.orange);

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4.5, color: accentColor),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header kartu
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAvatar(nama, foto),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment:
                            CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Text(
                                      nama,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(
                                        15,
                                        w: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  _buildStatusBadge(status),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.medical_information_outlined,
                                    size: 13.5,
                                    color: _C.teal,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      spesialis,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: _t(
                                        12,
                                        w: FontWeight.w600,
                                        color: _C.teal,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Informasi STR dan tempat praktik
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: _C.bg,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _infoColumn(
                              'Nomor STR',
                              nomorStr,
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 28,
                            color: _C.border,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _infoColumn(
                              'Tempat Praktik',
                              tempat,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Tombol berdasarkan status
                    if (status == 'pending')
                      Row(
                        children: [
                          Expanded(
                            child: _actionButton(
                              'Detail',
                              bg: Colors.white,
                              fg: _C.navy,
                              border: _C.border,
                              onTap: () => _showDetail(uid, d),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _actionButton(
                              'Setujui',
                              bg: _C.teal,
                              fg: Colors.white,
                              onTap: () => _setStatus(uid, 'active'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _actionButton(
                              'Tolak',
                              bg: const Color(0xFFFDE8EA),
                              fg: _C.red,
                              onTap: () => _showRejectDialog(uid, nama),
                            ),
                          ),
                        ],
                      )
                    else if (status == 'active')
                      Row(
                        mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.check_circle_outline_rounded,
                                size: 15,
                                color: _C.teal,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                '$totalKonsultasi konsultasi selesai',
                                style: _t(
                                  12,
                                  w: FontWeight.w600,
                                  color: _C.grey,
                                ),
                              ),
                            ],
                          ),
                          _detailLinkButton(
                                () => _showDetail(uid, d),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            size: 15,
                            color: _C.red,
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              'Alasan: $alasan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _t(
                                11.5,
                                w: FontWeight.w600,
                                color: _C.red,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _detailLinkButton(
                                () => _showDetail(uid, d),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _t(10.5, color: _C.grey)),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _t(12, w: FontWeight.w700),
        ),
      ],
    );
  }

  // ====================================================
  // TOMBOL LIHAT DETAIL DENGAN EFEK RIPPLE
  // ====================================================

  Widget _detailLinkButton(VoidCallback onTap) {
    return Material(
      color: _C.blue.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 6,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Lihat Detail',
                style: _t(
                  11.5,
                  w: FontWeight.w700,
                  color: _C.blue,
                ),
              ),
              const SizedBox(width: 3),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: _C.blue,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ====================================================
  // AVATAR DOKTER
  // ====================================================

  Widget _buildAvatar(
      String nama,
      String? foto, {
        double radius = 24,
      }) {
    final clean = nama
        .replaceAll(
      RegExp(r'^dr\.\s*', caseSensitive: false),
      '',
    )
        .trim();

    final parts = clean.split(' ');
    String initials = 'D';

    if (parts.isNotEmpty && parts[0].isNotEmpty) {
      initials = parts[0][0].toUpperCase();

      if (parts.length > 1 && parts[1].isNotEmpty) {
        initials += parts[1][0].toUpperCase();
      }
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: _C.blue.withValues(alpha: 0.12),
      backgroundImage:
      foto != null && foto.isNotEmpty ? NetworkImage(foto) : null,
      child: foto == null || foto.isEmpty
          ? Text(
        initials,
        style: _t(
          radius * 0.62,
          w: FontWeight.w800,
          color: _C.blue,
        ),
      )
          : null,
    );
  }

  // ====================================================
  // BADGE STATUS
  // ====================================================

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;
    String label;

    switch (status) {
      case 'active':
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF047857);
        label = 'Aktif';
        break;

      case 'rejected':
        bg = const Color(0xFFFEE2E2);
        fg = _C.red;
        label = 'Ditolak';
        break;

      default:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: _t(
          10.5,
          w: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }

  // ====================================================
  // TOMBOL AKSI
  // ====================================================

  Widget _actionButton(
      String text, {
        required Color bg,
        required Color fg,
        required VoidCallback onTap,
        Color? border,
      }) {
    return SizedBox(
      height: 36,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: border != null
                ? BorderSide(color: border)
                : BorderSide.none,
          ),
        ),
        child: Text(
          text,
          style: _t(
            11.5,
            w: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }

  // ====================================================
  // DEKORASI KARTU
  // ====================================================

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _C.border),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF14264A).withValues(alpha: 0.04),
          blurRadius: 14,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
