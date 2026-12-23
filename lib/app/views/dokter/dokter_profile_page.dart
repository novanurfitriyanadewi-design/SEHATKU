import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/izin_service.dart';

/// Foto profil bisa berupa data URI (hasil kamera/galeri) atau URL biasa.
/// Dipakai juga di dokter_home_page.dart.
ImageProvider? dokterFotoProvider(String foto) {
  if (foto.isEmpty) return null;

  if (foto.startsWith('data:')) {
    try {
      return MemoryImage(base64Decode(foto.substring(foto.indexOf(',') + 1)));
    } catch (_) {
      return null;
    }
  }

  return NetworkImage(foto);
}

class DokterProfilPage extends StatefulWidget {
  /// Dipanggil saat menu "Jadwal praktik" ditekan (pindah ke tab Jadwal).
  final VoidCallback? onOpenSchedule;

  const DokterProfilPage({super.key, this.onOpenSchedule});

  @override
  State<DokterProfilPage> createState() => _DokterProfilPageState();
}

class _DokterProfilPageState extends State<DokterProfilPage> {
  static const Color primary = Color(0xFF1765C0);
  static const Color darkBlue = Color(0xFF104B99);
  static const Color primarySoft = Color(0xFFE8F0FB);
  static const Color bg = Color(0xFFF3F7FC);
  static const Color green = Color(0xFF12864B);
  static const Color border = Color(0xFFE6EDF5);
  static const Color orange = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFE53935);

  bool _uploadingFoto = false;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _doctorRef =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  TextStyle _text(
    double size, {
    FontWeight weight = FontWeight.normal,
    Color color = const Color(0xFF26364A),
    double? ls,
  }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: ls,
    );
  }

  // =========================
  // HELPER
  // =========================

  String _doctorName(Map<String, dynamic> doctor) {
    final name = (doctor['nama'] ?? 'Dokter').toString().trim();
    return name.toLowerCase().startsWith('dr') ? name : 'dr. $name';
  }

  int? _toMinutes(String v) {
    final p = v.split(':');
    if (p.length < 2) return null;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  String _hm(int minutes) {
    final h = (minutes ~/ 60).toString().padLeft(2, '0');
    final m = (minutes % 60).toString().padLeft(2, '0');
    return '$h.$m';
  }

  /// Contoh hasil: "Sen – Sab • 09.00 – 16.00"
  String _scheduleSummary(Map<String, dynamic> doctor) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final jadwal = doctor['jadwalPraktik'];
    if (jadwal is! Map) return 'Belum diatur';

    final activeDays = <int>[];
    int? minStart;
    int? maxEnd;

    for (var i = 0; i < days.length; i++) {
      final list = jadwal[days[i]];
      if (list is! List) continue;

      var hasActive = false;
      for (final e in list.whereType<Map>()) {
        if (e['aktif'] == false) continue;

        final s = _toMinutes((e['mulai'] ?? '').toString());
        final en = _toMinutes((e['selesai'] ?? '').toString());
        if (s == null || en == null) continue;

        hasActive = true;
        if (minStart == null || s < minStart) minStart = s;
        if (maxEnd == null || en > maxEnd) maxEnd = en;
      }
      if (hasActive) activeDays.add(i);
    }

    if (activeDays.isEmpty || minStart == null || maxEnd == null) {
      return 'Belum diatur';
    }

    final contiguous =
        activeDays.length > 1 &&
        activeDays.last - activeDays.first == activeDays.length - 1;

    final dayText = activeDays.length == 1
        ? days[activeDays.first]
        : contiguous
        ? '${days[activeDays.first]} – ${days[activeDays.last]}'
        : activeDays.map((i) => days[i]).join(', ');

    return '$dayText • ${_hm(minStart)} – ${_hm(maxEnd)}';
  }

  String _editSubtitle(Map<String, dynamic> doctor) {
    final exp = (doctor['pengalaman'] ?? '').toString().trim();
    if (exp.isEmpty) return 'Lengkapi tentang dan pengalamanmu';
    final text = int.tryParse(exp) != null ? '$exp tahun' : exp;
    return 'Tentang, pengalaman $text';
  }

  String _experienceText(Map<String, dynamic> doctor) {
    final exp = (doctor['pengalaman'] ?? '').toString().trim();
    if (exp.isEmpty) return '-';
    return int.tryParse(exp) != null ? '$exp th' : exp;
  }

  /// Rata-rata dari ulasan; jika belum ada, pakai field rating dokter.
  String _ratingText(
    Map<String, dynamic> doctor,
    List<Map<String, dynamic>> reviews,
  ) {
    final ratings = reviews
        .map((r) => r['rating'])
        .whereType<num>()
        .map((n) => n.toDouble())
        .toList();

    if (ratings.isNotEmpty) {
      return (ratings.reduce((a, b) => a + b) / ratings.length).toStringAsFixed(
        1,
      );
    }

    final r = doctor['rating'];
    return r == null ? '-' : r.toString();
  }

  DateTime _reviewDate(Map<String, dynamic> data) {
    final v = data['createdAt'] ?? data['tanggal'];
    if (v is Timestamp) return v.toDate();
    if (v is DateTime) return v;
    return DateTime.fromMillisecondsSinceEpoch(0);
  }

  // =========================
  // AKSI
  // =========================

  Future<void> _gantiFoto() async {
    if (_uploadingFoto) return;

    final media = await MediaService.pilihSumberDanAmbil(
      context,
      judul: 'Ubah Foto Profil',
      imageQuality: 65,
      maxWidth: 320,
    );
    if (media == null) return;

    setState(() => _uploadingFoto = true);
    try {
      await _doctorRef.set({
        'fotoUrl': media.toDataUri(),
      }, SetOptions(merge: true));
      if (mounted) {
        Get.snackbar(
          'Berhasil',
          'Foto profil diperbarui.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (_) {
      if (mounted) {
        Get.snackbar(
          'Gagal',
          'Tidak bisa menyimpan foto profil.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingFoto = false);
    }
  }

  Future<void> _setNotification(bool value) async {
    try {
      await _doctorRef.set({'notifikasi': value}, SetOptions(merge: true));
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat mengubah notifikasi: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  void _openEdit(Map<String, dynamic> doctor) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _EditProfileSheet(doctorRef: _doctorRef, doctor: doctor),
    );
  }

  void _comingSoon(String title) {
    Get.snackbar(
      title,
      'Fitur ini akan segera tersedia.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          'Keluar dari akun?',
          style: _text(15, weight: FontWeight.w700),
        ),
        content: Text(
          'Kamu perlu masuk lagi untuk membuka halaman dokter.',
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
              'Keluar',
              style: _text(12, weight: FontWeight.w700, color: danger),
            ),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      await FirebaseAuth.instance.signOut();
      Get.offAllNamed('/login');
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat keluar: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return const Center(child: Text('Silakan login terlebih dahulu.'));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
      ),
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _doctorRef.snapshots(),
        builder: (context, doctorSnap) {
          if (doctorSnap.hasError) {
            return SafeArea(
              child: Center(
                child: Text(
                  'Gagal mengambil profil dokter:\n${doctorSnap.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (!doctorSnap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final doctor = doctorSnap.data!.data() ?? <String, dynamic>{};

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('ulasan')
                .where('dokterId', isEqualTo: uid)
                .snapshots(),
            builder: (context, reviewSnap) {
              // Jika koleksi ulasan belum ada / tidak bisa dibaca,
              // halaman tetap tampil dengan ulasan kosong.
              final reviews =
                  (reviewSnap.data?.docs ?? []).map((d) => d.data()).toList()
                    ..sort((a, b) => _reviewDate(b).compareTo(_reviewDate(a)));

              return SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(doctor, reviews),
                    // ruang untuk kartu statistik yang menggantung
                    const SizedBox(height: 58),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionLabel('Akun'),
                          _buildMenuCard(doctor),
                          const SizedBox(height: 22),
                          _sectionLabel('Ulasan'),
                          _buildReviewCard(doctor, reviews),
                          const SizedBox(height: 22),
                          _sectionLabel('Lainnya'),
                          _buildOtherCard(),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _sectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: _text(
          10,
          weight: FontWeight.w700,
          color: Colors.grey.shade500,
          ls: 0.8,
        ),
      ),
    );
  }

  // =========================
  // AVATAR + TOMBOL GANTI FOTO
  // =========================

  Widget _buildAvatar(String photo) {
    final image = dokterFotoProvider(photo);

    return GestureDetector(
      onTap: _gantiFoto,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.14),
                  blurRadius: 16,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 44,
              backgroundColor: primarySoft,
              backgroundImage: image,
              child: image == null
                  ? const Icon(Icons.person, size: 40, color: primary)
                  : null,
            ),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: primary,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: _uploadingFoto
                ? const Padding(
                    padding: EdgeInsets.all(6),
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(
                    Icons.camera_alt_rounded,
                    size: 14,
                    color: Colors.white,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }

  // =========================
  // HEADER HERO (GRADIEN + AVATAR + STATISTIK)
  // =========================

  Widget _buildHero(
    Map<String, dynamic> doctor,
    List<Map<String, dynamic>> reviews,
  ) {
    final photo = (doctor['fotoUrl'] ?? '').toString();
    final verified =
        doctor['terverifikasi'] == true || doctor['status'] == 'active';
    final topInset = MediaQuery.of(context).padding.top;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Latar gradien
        Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [primary, darkBlue],
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
          ),
          child: Stack(
            children: [
              Positioned(right: -30, top: -40, child: _bubble(170, 0.10)),
              Positioned(left: -40, bottom: -60, child: _bubble(170, 0.07)),
              Positioned(right: 60, bottom: 30, child: _bubble(36, 0.08)),
              Padding(
                padding: EdgeInsets.fromLTRB(20, topInset + 30, 20, 62),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(
                    children: [
                      _buildAvatar(photo),
                      const SizedBox(height: 12),
                      Text(
                        _doctorName(doctor),
                        textAlign: TextAlign.center,
                        style: _text(
                          20,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _heroChip(
                            icon: Icons.medical_services_outlined,
                            label: (doctor['spesialis'] ?? 'Dokter Umum')
                                .toString(),
                            background: Colors.white.withValues(alpha: 0.18),
                            foreground: Colors.white,
                          ),
                          if (verified)
                            _heroChip(
                              icon: Icons.verified_rounded,
                              label: 'Terverifikasi',
                              background: Colors.white,
                              foreground: green,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Tombol edit di pojok kanan atas
              Positioned(
                top: topInset + 12,
                right: 16,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => _openEdit(doctor),
                    child: const Padding(
                      padding: EdgeInsets.all(10),
                      child: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // Kartu statistik yang menggantung di tepi bawah header
        Positioned(
          left: 18,
          right: 18,
          bottom: -36,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: _cardDecoration(radius: 20),
            child: Row(
              children: [
                Expanded(
                  child: _stat(
                    _ratingText(doctor, reviews),
                    'Rating',
                    icon: Icons.star_rounded,
                  ),
                ),
                _vDivider(),
                Expanded(child: _stat('${reviews.length}', 'Ulasan')),
                _vDivider(),
                Expanded(child: _stat(_experienceText(doctor), 'Pengalaman')),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _heroChip({
    required IconData icon,
    required String label,
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: _text(10.5, weight: FontWeight.w600, color: foreground),
          ),
        ],
      ),
    );
  }

  Widget _stat(String value, String label, {IconData? icon}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: orange),
              const SizedBox(width: 3),
            ],
            Text(
              value,
              style: _text(15, weight: FontWeight.w700, color: primary),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: _text(9.5, color: Colors.grey.shade600)),
      ],
    );
  }

  Widget _vDivider() => Container(width: 1, height: 28, color: border);

  // =========================
  // MENU: EDIT PROFIL, JADWAL, NOTIFIKASI
  // =========================

  Widget _buildMenuCard(Map<String, dynamic> doctor) {
    final notifOn = doctor['notifikasi'] != false;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(radius: 20),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _menuTile(
              icon: Icons.edit_outlined,
              color: primary,
              title: 'Edit profil',
              subtitle: _editSubtitle(doctor),
              onTap: () => _openEdit(doctor),
            ),
            _divider(),
            _menuTile(
              icon: Icons.calendar_month_outlined,
              color: green,
              title: 'Jadwal praktik',
              subtitle: _scheduleSummary(doctor),
              onTap: widget.onOpenSchedule,
            ),
            _divider(),
            _menuTile(
              icon: Icons.notifications_none_rounded,
              color: orange,
              title: 'Notifikasi',
              subtitle: 'Pengingat jadwal & pesan baru',
              trailing: Switch(
                value: notifOn,
                onChanged: _setNotification,
                activeThumbColor: Colors.white,
                activeTrackColor: primary,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: const Color(0xFFD5DEEA),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _menuTile({
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
    Color? titleColor,
    VoidCallback? onTap,
    Widget? trailing,
    bool showChevron = true,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: _text(
                      12.5,
                      weight: FontWeight.w700,
                      color: titleColor ?? const Color(0xFF26364A),
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _text(9.5, color: Colors.grey.shade600),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null)
              trailing
            else if (showChevron)
              Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: Colors.grey.shade400,
              ),
          ],
        ),
      ),
    );
  }

  Widget _divider() => Divider(
    height: 1,
    indent: 70,
    endIndent: 14,
    color: border.withValues(alpha: 0.9),
  );

  // =========================
  // ULASAN PASIEN
  // =========================

  Widget _buildReviewCard(
    Map<String, dynamic> doctor,
    List<Map<String, dynamic>> reviews,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Ulasan pasien', style: _text(13, weight: FontWeight.w700)),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: primarySoft,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, size: 14, color: orange),
                    const SizedBox(width: 3),
                    Text(
                      '${_ratingText(doctor, reviews)} (${reviews.length})',
                      style: _text(10, weight: FontWeight.w700, color: primary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Center(
                child: Column(
                  children: [
                    Icon(
                      Icons.rate_review_outlined,
                      size: 30,
                      color: Colors.grey.shade400,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Belum ada ulasan dari pasien.',
                      style: _text(10.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            )
          else
            ...reviews.take(3).map(_reviewItem),
        ],
      ),
    );
  }

  Widget _reviewItem(Map<String, dynamic> review) {
    final name = (review['pasienNama'] ?? review['namaPasien'] ?? 'Pasien')
        .toString();
    final comment = (review['komentar'] ?? review['ulasan'] ?? '').toString();
    final rating = review['rating'];
    final stars = rating is num ? rating.round().clamp(0, 5) : 0;
    final initial = name.trim().isEmpty ? 'P' : name.trim()[0].toUpperCase();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: primarySoft,
                child: Text(
                  initial,
                  style: _text(12, weight: FontWeight.w700, color: primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: _text(11.5, weight: FontWeight.w700)),
                    if (rating is num)
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < stars
                                ? Icons.star_rounded
                                : Icons.star_border_rounded,
                            size: 13,
                            color: orange,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              comment,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _text(10.5, color: Colors.grey.shade700),
            ),
          ],
        ],
      ),
    );
  }

  // =========================
  // PENGATURAN, BANTUAN, KELUAR
  // =========================

  Widget _buildOtherCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(radius: 20),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _menuTile(
              icon: Icons.settings_outlined,
              color: const Color(0xFF64748B),
              title: 'Pengaturan',
              subtitle: 'Preferensi aplikasi',
              onTap: () => _comingSoon('Pengaturan'),
            ),
            _divider(),
            _menuTile(
              icon: Icons.help_outline_rounded,
              color: const Color(0xFF8B5CF6),
              title: 'Bantuan',
              subtitle: 'Pusat bantuan & kontak',
              onTap: () => _comingSoon('Bantuan'),
            ),
            _divider(),
            _menuTile(
              icon: Icons.logout_rounded,
              color: danger,
              title: 'Keluar',
              titleColor: danger,
              showChevron: false,
              onTap: _logout,
            ),
          ],
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration({required double radius}) {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: border),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF1765C0).withValues(alpha: 0.06),
          blurRadius: 18,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

// ============================================================
//                    FORM EDIT PROFIL (BOTTOM SHEET)
// ============================================================

class _EditProfileSheet extends StatefulWidget {
  final DocumentReference<Map<String, dynamic>> doctorRef;
  final Map<String, dynamic> doctor;

  const _EditProfileSheet({required this.doctorRef, required this.doctor});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  static const Color primary = Color(0xFF1765C0);
  static const Color border = Color(0xFFE6EDF5);

  late final TextEditingController _nama;
  late final TextEditingController _spesialis;
  late final TextEditingController _pengalaman;
  late final TextEditingController _tentang;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final d = widget.doctor;

    _nama = TextEditingController(text: (d['nama'] ?? '').toString());
    _spesialis = TextEditingController(text: (d['spesialis'] ?? '').toString());
    _pengalaman = TextEditingController(
      text: (d['pengalaman'] ?? '').toString().replaceAll(
        RegExp(r'[^0-9]'),
        '',
      ),
    );
    _tentang = TextEditingController(text: (d['tentang'] ?? '').toString());
  }

  @override
  void dispose() {
    _nama.dispose();
    _spesialis.dispose();
    _pengalaman.dispose();
    _tentang.dispose();
    super.dispose();
  }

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

  Future<void> _save() async {
    if (_nama.text.trim().isEmpty) {
      Get.snackbar(
        'Belum lengkap',
        'Nama tidak boleh kosong.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _saving = true);

    try {
      await widget.doctorRef.set({
        'nama': _nama.text.trim(),
        'spesialis': _spesialis.text.trim(),
        'pengalaman': int.tryParse(_pengalaman.text.trim()) ?? 0,
        'tentang': _tentang.text.trim(),
      }, SetOptions(merge: true));

      if (mounted) Navigator.pop(context);

      Get.snackbar(
        'Berhasil',
        'Profil berhasil diperbarui.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFF12864B),
        colorText: Colors.white,
      );
    } catch (e) {
      if (mounted) setState(() => _saving = false);
      Get.snackbar(
        'Gagal',
        'Tidak dapat menyimpan profil: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  InputDecoration _decoration(String label) {
    return InputDecoration(
      labelText: label,
      labelStyle: _text(11, color: Colors.grey.shade600),
      filled: true,
      fillColor: const Color(0xFFF3F7FC),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primary),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        18,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD5DEEA),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Edit profil', style: _text(17, weight: FontWeight.w700)),
            const SizedBox(height: 14),
            TextField(
              controller: _nama,
              style: _text(12),
              decoration: _decoration('Nama lengkap'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _spesialis,
              style: _text(12),
              decoration: _decoration('Spesialis (contoh: Dokter Umum)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _pengalaman,
              style: _text(12),
              keyboardType: TextInputType.number,
              decoration: _decoration('Pengalaman (tahun)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _tentang,
              style: _text(12),
              maxLines: 4,
              decoration: _decoration('Tentang saya'),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: primary.withValues(alpha: 0.6),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Simpan Perubahan',
                        style: _text(
                          12,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
