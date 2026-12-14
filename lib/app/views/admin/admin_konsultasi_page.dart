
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
  static const teal = Color(0xFF0F766E);
  static const grey = Color(0xFF6B7280);
  static const border = Color(0xFFE5E9F0);
  static const red = Color(0xFFDC2626);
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
// HALAMAN MANAJEMEN KONSULTASI
// TAB NAVBAR INDEX 3
// ======================================================

class AdminKonsultasiPage extends StatefulWidget {
  const AdminKonsultasiPage({super.key});

  @override
  State<AdminKonsultasiPage> createState() =>
      _AdminKonsultasiPageState();
}

class _AdminKonsultasiPageState
    extends State<AdminKonsultasiPage> {
  final TextEditingController _searchCtrl =
  TextEditingController();

  String _query = '';
  String _selectedFilter = 'all';

  // ====================================================
  // FIRESTORE STREAM
  // ====================================================

  late final Stream<
      QuerySnapshot<Map<String, dynamic>>> _konsultasiStream =
  FirebaseFirestore.instance
      .collection('konsultasi')
      .orderBy('tanggal', descending: true)
      .snapshots();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  // ====================================================
  // UPDATE STATUS KONSULTASI
  // ====================================================

  Future<void> _updateStatus(
      String docId,
      String newStatus,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('konsultasi')
          .doc(docId)
          .update({
        'status': newStatus,
      });

      Get.snackbar(
        'Status Diperbarui',
        'Status konsultasi diubah menjadi '
            '${_statusLabel(newStatus)}.',
        backgroundColor: Colors.white,
        colorText: _C.navy,
        margin: const EdgeInsets.all(16),
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        e.toString(),
      );
    }
  }

  // ====================================================
  // DIALOG DETAIL KONSULTASI
  // ====================================================

  void _showDetail(
      String docId,
      Map<String, dynamic> d,
      ) {
    String v(String key, [String fallback = '-']) {
      return (d[key] ?? fallback).toString();
    }

    final status =
    (d['status'] ?? 'terjadwal').toString().toLowerCase();

    Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: 420,
          ),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Detail Konsultasi',
                      style: _t(
                        17,
                        w: FontWeight.w800,
                      ),
                    ),
                    _buildStatusBadge(status),
                  ],
                ),

                const SizedBox(height: 16),
                const Divider(
                  color: _C.border,
                  height: 1,
                ),
                const SizedBox(height: 16),

                _detailRow(
                  Icons.person_outline_rounded,
                  'Nama Pasien',
                  v('pasienNama', v('namaPasien')),
                ),

                _detailRow(
                  Icons.medical_services_outlined,
                  'Dokter Pemeriksa',
                  v('dokterNama', v('namaDokter')),
                ),

                _detailRow(
                  Icons.calendar_today_outlined,
                  'Tanggal Sesi',
                  v('tanggal'),
                ),

                _detailRow(
                  Icons.access_time_rounded,
                  'Waktu Konsultasi',
                  v('waktu', v('jam')),
                ),

                if (d['keluhan'] != null)
                  _detailRow(
                    Icons.notes_rounded,
                    'Keluhan Awal',
                    v('keluhan'),
                  ),

                const SizedBox(height: 18),

                Row(
                  children: [
                    if (status == 'terjadwal' ||
                        status == 'berlangsung') ...[
                      Expanded(
                        child: _actionButton(
                          'Batalkan',
                          bg: const Color(0xFFFEE2E2),
                          fg: _C.red,
                          onTap: () {
                            Get.back();
                            _updateStatus(
                              docId,
                              'dibatalkan',
                            );
                          },
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: _actionButton(
                          'Tandai Selesai',
                          bg: _C.teal,
                          fg: Colors.white,
                          onTap: () {
                            Get.back();
                            _updateStatus(
                              docId,
                              'selesai',
                            );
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
    );
  }

  // ====================================================
  // DETAIL ROW
  // ====================================================

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 17,
              color: _C.blue,
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: _t(
                    11,
                    color: _C.grey,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  style: _t(
                    13,
                    w: FontWeight.w700,
                  ),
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

    final h = sw >= 1100
        ? 32.0
        : (sw >= 700 ? 24.0 : 16.0);

    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _konsultasiStream,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(
            child: Text(
              'Gagal memuat data konsultasi:\n${snap.error}',
              textAlign: TextAlign.center,
              style: _t(
                13,
                color: _C.grey,
              ),
            ),
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        final allDocs = snap.data!.docs;

        // Hitung jumlah berdasarkan status.
        int countBerlangsung = 0;
        int countTerjadwal = 0;
        int countSelesai = 0;
        int countDibatalkan = 0;

        for (final doc in allDocs) {
          final st = (doc.data()['status'] ?? '')
              .toString()
              .toLowerCase();

          if (st == 'berlangsung') countBerlangsung++;
          if (st == 'terjadwal') countTerjadwal++;
          if (st == 'selesai') countSelesai++;
          if (st == 'dibatalkan') countDibatalkan++;
        }

        // Filter status dan pencarian.
        final filtered = allDocs.where((doc) {
          final d = doc.data();

          final st = (d['status'] ?? '')
              .toString()
              .toLowerCase();

          if (_selectedFilter != 'all' &&
              st != _selectedFilter) {
            return false;
          }

          if (_query.isNotEmpty) {
            final q = _query.toLowerCase();

            final pasien =
            (d['pasienNama'] ?? d['namaPasien'] ?? '')
                .toString()
                .toLowerCase();

            final dokter =
            (d['dokterNama'] ?? d['namaDokter'] ?? '')
                .toString()
                .toLowerCase();

            final tanggal = (d['tanggal'] ?? '')
                .toString()
                .toLowerCase();

            return pasien.contains(q) ||
                dokter.contains(q) ||
                tanggal.contains(q);
          }

          return true;
        }).toList();

        return ListView(
          padding: EdgeInsets.fromLTRB(
            h,
            16,
            h,
            28,
          ),
          children: [
            _buildHeader(),

            const SizedBox(height: 14),

            _buildSearchBar(),

            const SizedBox(height: 14),

            _buildFilterChips(
              all: allDocs.length,
              berlangsung: countBerlangsung,
              terjadwal: countTerjadwal,
              selesai: countSelesai,
              dibatalkan: countDibatalkan,
            ),

            const SizedBox(height: 16),

            if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 40,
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
                        Icons.event_note_outlined,
                        size: 28,
                        color: _C.grey,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Belum ada jadwal konsultasi',
                      style: _t(
                        13.5,
                        w: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      'Tidak ada data yang sesuai dengan '
                          'filter atau pencarian saat ini.',
                      textAlign: TextAlign.center,
                      style: _t(
                        12,
                        color: _C.grey,
                      ),
                    ),
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final cols =
                  constraints.maxWidth >= 1100
                      ? 3
                      : (constraints.maxWidth >= 680
                      ? 2
                      : 1);

                  final cardWidth =
                      (constraints.maxWidth -
                          14 * (cols - 1)) /
                          cols;

                  return Wrap(
                    spacing: 14,
                    runSpacing: 14,
                    children: filtered.map((doc) {
                      return SizedBox(
                        width: cardWidth,
                        child: _buildConsultationCard(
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
  // HEADER
  // ====================================================

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Manajemen Konsultasi',
          style: _t(
            20,
            w: FontWeight.w800,
            height: 1.2,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          'Pantau seluruh jadwal konsultasi pasien dan dokter.',
          style: _t(
            12,
            color: _C.grey,
            height: 1.35,
          ),
        ),
      ],
    );
  }

  // ====================================================
  // SEARCH BAR
  // ====================================================

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _C.border,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF14264A)
                .withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: TextField(
        controller: _searchCtrl,
        onChanged: (val) {
          setState(() {
            _query = val.trim();
          });
        },
        style: _t(13),
        decoration: InputDecoration(
          hintText: 'Cari nama pasien, dokter, atau tanggal...',
          hintStyle: _t(
            12.5,
            color: _C.grey,
          ),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _C.grey,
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
              setState(() {
                _query = '';
              });
            },
          )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  // ====================================================
  // FILTER CHIPS
  // ====================================================

  Widget _buildFilterChips({
    required int all,
    required int berlangsung,
    required int terjadwal,
    required int selesai,
    required int dibatalkan,
  }) {
    final items = [
      ('all', 'Semua ($all)'),
      (
      'berlangsung',
      berlangsung > 0
          ? 'Berlangsung ($berlangsung)'
          : 'Berlangsung',
      ),
      (
      'terjadwal',
      terjadwal > 0
          ? 'Terjadwal ($terjadwal)'
          : 'Terjadwal',
      ),
      (
      'selesai',
      selesai > 0 ? 'Selesai ($selesai)' : 'Selesai',
      ),
      (
      'dibatalkan',
      dibatalkan > 0
          ? 'Dibatalkan ($dibatalkan)'
          : 'Dibatalkan',
      ),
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
            child: InkWell(
              onTap: () {
                setState(() {
                  _selectedFilter = key;
                });
              },
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(
                  milliseconds: 200,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? _C.blue
                      : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isSelected
                        ? _C.blue
                        : _C.border,
                  ),
                ),
                child: Text(
                  label,
                  style: _t(
                    11.5,
                    w: isSelected
                        ? FontWeight.w700
                        : FontWeight.w600,
                    color: isSelected
                        ? Colors.white
                        : _C.navy,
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
  // KARTU KONSULTASI
  // ====================================================

  Widget _buildConsultationCard(
      String docId,
      Map<String, dynamic> d,
      ) {
    final pasien =
    (d['pasienNama'] ?? d['namaPasien'] ?? '-')
        .toString();

    final dokter =
    (d['dokterNama'] ?? d['namaDokter'] ?? '-')
        .toString();

    final tanggal = (d['tanggal'] ?? '-').toString();

    final waktu =
    (d['waktu'] ?? d['jam'] ?? '-').toString();

    final status =
    (d['status'] ?? 'terjadwal')
        .toString()
        .toLowerCase();

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: () => _showDetail(docId, d),
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: _cardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Informasi pasien dan status.
              Row(
                crossAxisAlignment:
                CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pasien',
                          style: _t(
                            11,
                            color: _C.grey,
                          ),
                        ),

                        const SizedBox(height: 2),

                        Text(
                          pasien,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _t(
                            15.5,
                            w: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  _buildStatusBadge(status),
                ],
              ),

              const SizedBox(height: 10),

              // Informasi dokter.
              Row(
                children: [
                  const Icon(
                    Icons.medical_services_outlined,
                    size: 16,
                    color: _C.blue,
                  ),

                  const SizedBox(width: 7),

                  Text(
                    'Dokter: ',
                    style: _t(
                      12,
                      color: _C.grey,
                    ),
                  ),

                  Expanded(
                    child: Text(
                      dokter,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _t(
                        12,
                        w: FontWeight.w700,
                        color: _C.navy,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Kotak jadwal.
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
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: _C.blue,
                    ),

                    const SizedBox(width: 6),

                    Expanded(
                      child: Text(
                        tanggal,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _t(
                          11.5,
                          w: FontWeight.w700,
                          color: _C.navy,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    const Icon(
                      Icons.access_time_rounded,
                      size: 15,
                      color: _C.blue,
                    ),

                    const SizedBox(width: 6),

                    Text(
                      waktu,
                      style: _t(
                        11.5,
                        w: FontWeight.w700,
                        color: _C.navy,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ====================================================
  // LABEL STATUS
  // ====================================================

  String _statusLabel(String status) {
    switch (status) {
      case 'berlangsung':
        return 'Berlangsung';

      case 'terjadwal':
        return 'Terjadwal';

      case 'selesai':
        return 'Selesai';

      case 'dibatalkan':
        return 'Dibatalkan';

      default:
        return status.capitalizeFirst ?? status;
    }
  }

  // ====================================================
  // BADGE STATUS
  // ====================================================

  Widget _buildStatusBadge(String status) {
    Color bg;
    Color fg;

    switch (status) {
      case 'berlangsung':
        bg = const Color(0xFFD1FAE5);
        fg = const Color(0xFF047857);
        break;

      case 'terjadwal':
        bg = const Color(0xFFDBEAFE);
        fg = _C.blue;
        break;

      case 'selesai':
        bg = const Color(0xFFE5E7EB);
        fg = const Color(0xFF374151);
        break;

      case 'dibatalkan':
        bg = const Color(0xFFFEE2E2);
        fg = _C.red;
        break;

      default:
        bg = const Color(0xFFDBEAFE);
        fg = _C.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 11,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        _statusLabel(status),
        style: _t(
          11,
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
      height: 38,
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
            12,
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
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: _C.border,
      ),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF14264A)
              .withValues(alpha: 0.04),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }
}
