import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/auth_controller.dart';
import 'admin_dokter_page.dart';
import 'admin_konsultasi_page.dart';
import 'admin_pengguna_page.dart';

// ====== Warna ======
class _C {
  static const bg = Color(0xFFF3F6FB);
  static const navy = Color(0xFF14264A);
  static const blue = Color(0xFF2563EB);
  static const blueDark = Color(0xFF1E40AF);
  static const teal = Color(0xFF0F766E);
  static const grey = Color(0xFF6B7280);
  static const border = Color(0xFFE5E9F0);
  static const orange = Color(0xFFF59E0B);
}

/// Font Plus Jakarta Sans
TextStyle _t(
  double size, {
  FontWeight w = FontWeight.w500,
  Color color = _C.navy,
  double? height,
}) => GoogleFonts.plusJakartaSans(
  fontSize: size,
  fontWeight: w,
  color: color,
  height: height,
);

/// Dashboard Admin SehatKu.
class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  final _auth = Get.find<AuthController>();
  final _scroll = ScrollController();
  final _pendingKey = GlobalKey();
  int _index = 0;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream =
      FirebaseFirestore.instance.collection('users').snapshots();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _konsultasiStream =
      FirebaseFirestore.instance.collection('konsultasi').snapshots();

  bool _isHariIni(Map<String, dynamic> data) {
    final raw = data['tanggal'] ?? data['jadwal'];
    DateTime? dt;
    if (raw is Timestamp) {
      dt = raw.toDate();
    } else if (raw is DateTime) {
      dt = raw;
    } else if (raw is String) {
      dt = DateTime.tryParse(raw);
    }
    if (dt == null) return false;
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _setStatus(String uid, String status) async {
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'status': status,
      });
      Get.snackbar(
        status == 'active' ? 'Disetujui' : 'Ditolak',
        status == 'active'
            ? 'Dokter berhasil disetujui. Akun sekarang aktif.'
            : 'Pendaftaran dokter telah ditolak.',
      );
    } catch (e) {
      Get.snackbar('Gagal', e.toString());
    }
  }

  void _scrollToPending() {
    final ctx = _pendingKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
      );
    }
  }

  void _showDetail(Map<String, dynamic> d) {
    String v(String k) => (d[k] ?? '-').toString();
    Get.dialog(
      AlertDialog(
        title: Text(v('nama'), style: _t(16, w: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${v('email')}', style: _t(13)),
            Text('Spesialis: ${v('spesialis')}', style: _t(13)),
            Text('Nomor STR: ${v('nomorStr')}', style: _t(13)),
            Text('Tempat Praktik: ${v('tempatPraktik')}', style: _t(13)),
            Text('Status: ${v('status')}', style: _t(13)),
          ],
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text('Tutup', style: _t(13, w: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _C.bg,
      body: SafeArea(
        child: _index == 1
            ? const AdminDokterPage()
            : _index == 2
            ? const AdminPenggunaPage()
            : _index == 3
            ? const AdminKonsultasiPage()
            : _index == 4
            ? const Center(child: Text('Halaman Profil'))
            : StreamBuilder(
                stream: _usersStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Text(
                        'Gagal memuat data:\n${snap.error}',
                        textAlign: TextAlign.center,
                        style: _t(13, color: _C.grey),
                      ),
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snap.data!.docs;
                  int totalUsers = 0, activeUsers = 0;
                  int totalDokter = 0, activeDokter = 0;
                  final pending =
                      <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  for (final doc in docs) {
                    final data = doc.data();
                    final role = data['role']?.toString();
                    final status = data['status']?.toString();
                    if (role == 'user') {
                      totalUsers++;
                      if (status == 'active') activeUsers++;
                    } else if (role == 'dokter') {
                      totalDokter++;
                      if (status == 'active') activeDokter++;
                      if (status == 'pending') pending.add(doc);
                    }
                  }

                  final sw = MediaQuery.of(context).size.width;
                  final h = sw >= 1100 ? 32.0 : (sw >= 700 ? 24.0 : 16.0);

                  return Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: double.infinity,
                      ),
                      child: ListView(
                        controller: _scroll,
                        padding: EdgeInsets.fromLTRB(h, 14, h, 24),
                        children: [
                          _buildHeader(pending.length),
                          const SizedBox(height: 16),
                          _buildBanner(pending.length),
                          const SizedBox(height: 22),
                          _buildSectionTitle(
                            'Ringkasan Dashboard',
                            'Diperbarui hari ini',
                          ),
                          const SizedBox(height: 12),
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: _konsultasiStream,
                            builder: (context, kSnap) {
                              final kDocs = kSnap.data?.docs ?? const [];
                              final hariIni = kDocs.where((d) {
                                final m = d.data();
                                final status =
                                    (m['status'] ?? '').toString().toLowerCase();
                                return status != 'dibatalkan' &&
                                    status != 'rejected' &&
                                    _isHariIni(m);
                              }).length;

                              return _buildStatGrid([
                                _Stat(
                                  icon: Icons.people_alt_outlined,
                                  color: _C.blue,
                                  badge: 'Pengguna',
                                  value: '$totalUsers',
                                  label: 'Total Pengguna',
                                  caption: '$activeUsers akun aktif',
                                ),
                                _Stat(
                                  icon: Icons.medical_services_outlined,
                                  color: _C.teal,
                                  badge: 'Terdaftar',
                                  value: '$totalDokter',
                                  label: 'Total Dokter',
                                  caption: '$activeDokter dokter aktif',
                                ),
                                _Stat(
                                  icon: Icons.assignment_late_outlined,
                                  color: _C.orange,
                                  badge: 'Pending',
                                  value: '${pending.length}',
                                  label: 'Menunggu Persetujuan',
                                  caption: 'Perlu tinjauan STR',
                                ),
                                _Stat(
                                  icon: Icons.calendar_month_outlined,
                                  color: _C.blue,
                                  badge: 'Hari ini',
                                  value: '$hariIni',
                                  label: 'Jadwal Konsultasi',
                                  caption: hariIni == 0
                                      ? 'Belum ada sesi'
                                      : '${kDocs.length} total konsultasi',
                                ),
                              ]);
                            },
                          ),
                          const SizedBox(height: 22),
                          Container(
                            key: _pendingKey,
                            child: _buildSectionTitle(
                              'Persetujuan Dokter',
                              'Lihat Semua',
                              subtitle: 'Pendaftaran tenaga medis baru',
                              actionColor: _C.blue,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (pending.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(vertical: 28),
                              alignment: Alignment.center,
                              decoration: _cardDecoration(),
                              child: Text(
                                'Tidak ada pendaftaran dokter yang pending.',
                                style: _t(12.5, color: _C.grey),
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, c) {
                                final cols = c.maxWidth >= 1100
                                    ? 3
                                    : (c.maxWidth >= 700 ? 2 : 1);
                                final w = (c.maxWidth - 12 * (cols - 1)) / cols;
                                return Wrap(
                                  spacing: 12,
                                  runSpacing: 12,
                                  children: pending
                                      .map(
                                        (doc) => SizedBox(
                                          width: w,
                                          child: _buildDoctorCard(
                                            doc.id,
                                            doc.data(),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ---------------- HEADER (logo + sapaan + lonceng + avatar) ----------------
  Widget _buildHeader(int pendingCount) {
    return Row(
      children: [
        // Logo SehatKu
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: _C.border),
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/logo.jpeg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Icon(
                Icons.health_and_safety_rounded,
                color: _C.blue,
                size: 24,
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Obx(
                () => Text(
                  'Selamat Datang, ${_auth.userName.value ?? 'Admin'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _t(16, w: FontWeight.w800),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'Kelola layanan dan pengguna SehatKu',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _t(11, color: _C.grey),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Lonceng notifikasi
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: _C.border),
              ),
              child: const Icon(
                Icons.notifications_none_rounded,
                size: 21,
                color: _C.navy,
              ),
            ),
            if (pendingCount > 0)
              Positioned(
                right: 2,
                top: 2,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1.5),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 8),
        // Avatar -> menu logout
        PopupMenuButton<String>(
          tooltip: 'Akun',
          offset: const Offset(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          onSelected: (_) => _auth.logout(),
          itemBuilder: (_) => [
            PopupMenuItem(
              value: 'logout',
              child: Row(
                children: [
                  const Icon(Icons.logout, size: 18, color: _C.navy),
                  const SizedBox(width: 8),
                  Text('Keluar / Logout', style: _t(13, w: FontWeight.w600)),
                ],
              ),
            ),
          ],
          child: Obx(() {
            final n = (_auth.userName.value ?? 'A').trim();
            return CircleAvatar(
              radius: 19,
              backgroundColor: _C.blue.withValues(alpha: 0.12),
              child: Text(
                n.isEmpty ? 'A' : n[0].toUpperCase(),
                style: _t(14, w: FontWeight.w800, color: _C.blue),
              ),
            );
          }),
        ),
      ],
    );
  }

  // ---------------- BANNER ----------------
  Widget _circle(double size, double alpha) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: alpha),
    ),
  );

  Widget _buildBanner(int pendingCount) {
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
            color: _C.blue.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(right: -30, top: -30, child: _circle(130, 0.08)),
          Positioned(right: 50, bottom: -50, child: _circle(110, 0.06)),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.shield_outlined,
                        size: 13,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Panel Kontrol SehatKu',
                        style: _t(11, w: FontWeight.w600, color: Colors.white),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '$pendingCount Dokter Menunggu\nVerifikasi',
                  style: _t(
                    19,
                    w: FontWeight.w800,
                    color: Colors.white,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'Periksa STR dan dokumen praktik agar layanan konsultasi tetap aman.',
                        style: _t(11.5, color: Colors.white70, height: 1.35),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _scrollToPending,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: _C.blue,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        'Lihat State',
                        style: _t(12, w: FontWeight.w700, color: _C.blue),
                      ),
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

  // ---------------- SECTION TITLE ----------------
  Widget _buildSectionTitle(
    String title,
    String action, {
    String? subtitle,
    Color actionColor = _C.grey,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: _t(15.5, w: FontWeight.w800)),
              if (subtitle != null)
                Text(subtitle, style: _t(11, color: _C.grey)),
            ],
          ),
        ),
        TextButton(
          onPressed: action == 'Lihat Semua'
              ? () => setState(() => _index = 1)
              : null,
          child: Text(
            action,
            style: _t(
              11.5,
              color: actionColor,
              w: actionColor == _C.blue ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- STAT GRID ----------------
  Widget _buildStatGrid(List<_Stat> stats) {
    return LayoutBuilder(
      builder: (context, c) {
        final cols = c.maxWidth >= 700 ? 4 : 2;
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: stats.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: cols,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 150,
          ),
          itemBuilder: (_, i) => _buildStatCard(stats[i]),
        );
      },
    );
  }

  Widget _buildStatCard(_Stat s) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: s.color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(s.icon, size: 20, color: s.color),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: s.color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  s.badge,
                  style: _t(10.5, w: FontWeight.w700, color: s.color),
                ),
              ),
            ],
          ),
          const Spacer(),
          Text(s.value, style: _t(28, w: FontWeight.w800, height: 1.1)),
          const SizedBox(height: 2),
          Text(
            s.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(12.5, w: FontWeight.w700),
          ),
          Text(
            s.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _t(11, color: _C.grey),
          ),
        ],
      ),
    );
  }

  // ---------------- DOCTOR CARD ----------------
  Widget _buildDoctorCard(String uid, Map<String, dynamic> d) {
    String v(String k) => (d[k] ?? '-').toString();
    final nama = v('nama');
    final foto = d['fotoUrl']?.toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: _C.blue.withValues(alpha: 0.12),
                backgroundImage: (foto != null && foto.isNotEmpty)
                    ? NetworkImage(foto)
                    : null,
                child: (foto == null || foto.isEmpty)
                    ? Text(
                        nama.replaceAll('dr. ', '').trim().isEmpty
                            ? 'D'
                            : nama
                                  .replaceAll('dr. ', '')
                                  .trim()[0]
                                  .toUpperCase(),
                        style: _t(17, w: FontWeight.w800, color: _C.blue),
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nama, style: _t(14.5, w: FontWeight.w800)),
                    const SizedBox(height: 1),
                    Text(v('email'), style: _t(11.5, color: _C.blue)),
                    if (d['spesialis'] != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        v('spesialis'),
                        style: _t(11.5, w: FontWeight.w600, color: _C.teal),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Pending',
                  style: _t(
                    10.5,
                    w: FontWeight.w700,
                    color: const Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _C.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: _infoItem('Nomor STR', v('nomorStr'))),
                Container(width: 1, height: 34, color: _C.border),
                const SizedBox(width: 12),
                Expanded(
                  child: _infoItem('Tempat Praktik', v('tempatPraktik')),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _actionButton(
                  'Lihat Detail',
                  bg: Colors.white,
                  fg: _C.navy,
                  border: _C.border,
                  onTap: () => _showDetail(d),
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
                  fg: const Color(0xFFDC2626),
                  onTap: () => _setStatus(uid, 'rejected'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _infoItem(String label, String value) {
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

  Widget _actionButton(
    String text, {
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
    Color? border,
  }) {
    return SizedBox(
      height: 40,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: border != null ? BorderSide(color: border) : BorderSide.none,
          ),
        ),
        child: Text(
          text,
          style: _t(12, w: FontWeight.w700, color: fg),
        ),
      ),
    );
  }

  // ---------------- BOTTOM NAV ----------------
  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: _C.border)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: Colors.white,
        elevation: 0,
        selectedItemColor: _C.blue,
        unselectedItemColor: _C.grey,
        selectedLabelStyle: _t(11, w: FontWeight.w700),
        unselectedLabelStyle: _t(11, w: FontWeight.w500),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_rounded),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.medical_services_outlined),
            label: 'Dokter',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.people_alt_outlined),
            label: 'Pengguna',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat_bubble_outline_rounded),
            label: 'Konsultasi',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(18),
    border: Border.all(color: _C.border),
    boxShadow: [
      BoxShadow(
        color: const Color(0xFF14264A).withValues(alpha: 0.05),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

class _Stat {
  final IconData icon;
  final Color color;
  final String badge, value, label, caption;
  const _Stat({
    required this.icon,
    required this.color,
    required this.badge,
    required this.value,
    required this.label,
    required this.caption,
  });
}
