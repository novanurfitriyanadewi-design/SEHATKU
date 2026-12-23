import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/izin_service.dart';

// ====== Warna (sama dengan admin_home_page) ======
class _C {
  static const bg = Color(0xFFF3F6FB);
  static const navy = Color(0xFF14264A);
  static const blue = Color(0xFF2563EB);
  static const teal = Color(0xFF0F766E);
  static const indigo = Color(0xFF4F46E5);
  static const grey = Color(0xFF6B7280);
  static const border = Color(0xFFE5E9F0);
  static const danger = Color(0xFFDC2626);
}

TextStyle _t(
    double size, {
      FontWeight w = FontWeight.w500,
      Color color = _C.navy,
      double? height,
    }) =>
    GoogleFonts.plusJakartaSans(
      fontSize: size,
      fontWeight: w,
      color: color,
      height: height,
    );

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'Mei',
  'Jun',
  'Jul',
  'Agu',
  'Sep',
  'Okt',
  'Nov',
  'Des',
];

/// Foto bisa berupa data URI (hasil kamera/galeri) atau URL biasa.
ImageProvider? _fotoProvider(String foto) {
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

/// Halaman Profil Admin SehatKu (tab "Profil" di AdminHomePage).
class AdminProfilPage extends StatefulWidget {
  /// Dipanggil saat menu "Notifikasi Admin" ditekan (pindah ke tab Dokter).
  final VoidCallback? onOpenDokter;

  const AdminProfilPage({super.key, this.onOpenDokter});

  @override
  State<AdminProfilPage> createState() => _AdminProfilPageState();
}

class _AdminProfilPageState extends State<AdminProfilPage> {
  final _auth = Get.find<AuthController>();
  bool _uploadingFoto = false;

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _usersStream =
  FirebaseFirestore.instance.collection('users').snapshots();

  // =========================
  // AKSI
  // =========================

  Future<void> _gantiFoto() async {
    if (_uploadingFoto) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final media = await MediaService.pilihSumberDanAmbil(
      context,
      judul: 'Ubah Foto Profil',
      imageQuality: 65,
      maxWidth: 320,
    );
    if (media == null) return;

    setState(() => _uploadingFoto = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set(
        {'fotoUrl': media.toDataUri()},
        SetOptions(merge: true),
      );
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

  Future<void> _logout() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keluar dari Panel Admin?',
            style: _t(16, w: FontWeight.w800)),
        content: Text(
          'Kamu perlu masuk lagi untuk membuka panel admin.',
          style: _t(13, color: _C.grey),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal', style: _t(13, w: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Keluar',
                style: _t(13, w: FontWeight.w800, color: _C.danger)),
          ),
        ],
      ),
    );

    if (yes == true) _auth.logout();
  }

  void _openNotifications(int pending) {
    if (pending > 0 && widget.onOpenDokter != null) {
      widget.onOpenDokter!();
      return;
    }

    Get.snackbar(
      'Notifikasi',
      'Tidak ada pemberitahuan baru.',
      snackPosition: SnackPosition.BOTTOM,
    );
  }

  void _openStateSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => const _StatePreviewSheet(),
    );
  }

  void _openSecurity() {
    final user = FirebaseAuth.instance.currentUser;
    final last = user?.metadata.lastSignInTime;

    String lastText = '-';
    if (last != null) {
      final hh = last.hour.toString().padLeft(2, '0');
      final mm = last.minute.toString().padLeft(2, '0');
      lastText = '${last.day} ${_months[last.month - 1]} ${last.year}, $hh:$mm';
    }

    final provider = (user?.providerData.isNotEmpty ?? false)
        ? user!.providerData.first.providerId
        : '-';
    final method = provider == 'password' ? 'Email & kata sandi' : provider;

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label, style: _t(12, color: _C.grey)),
          ),
          Expanded(
            child: Text(value, style: _t(12.5, w: FontWeight.w700)),
          ),
        ],
      ),
    );

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Keamanan & Autentikasi',
            style: _t(16, w: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row('Akun', user?.email ?? '-'),
            row('Peran', 'Administrator'),
            row('Metode masuk', method),
            row('Email terverifikasi',
                (user?.emailVerified ?? false) ? 'Ya' : 'Belum'),
            row('Login terakhir', lastText),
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

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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

        var me = <String, dynamic>{};
        var verified = 0;
        var pending = 0;

        for (final doc in snap.data!.docs) {
          final d = doc.data();
          if (doc.id == user?.uid) me = d;
          if (d['role']?.toString() == 'dokter') {
            final status = d['status']?.toString();
            if (status == 'active') verified++;
            if (status == 'pending') pending++;
          }
        }

        final nama = (me['nama'] ?? user?.displayName ?? 'Admin').toString();
        final foto = (me['fotoUrl'] ?? me['foto'] ?? '').toString();
        final email = user?.email ?? '-';

        final last = user?.metadata.lastSignInTime;
        final lastText =
        last == null ? '-' : '${last.day} ${_months[last.month - 1]}';

        final notifText = pending == 0
            ? 'Tidak ada pemberitahuan baru'
            : '$pending pemberitahuan belum dibaca';

        final sw = MediaQuery.of(context).size.width;
        final h = sw >= 700 ? 24.0 : 16.0;

        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(h, 18, h, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Profil Admin', style: _t(24, w: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(
                    'Informasi akun administrator dan pengaturan sistem.',
                    style: _t(12, color: _C.grey),
                  ),
                  const SizedBox(height: 16),
                  _buildProfileCard(nama, email, foto),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _statBox('$verified', 'Dokter Diverifikasi'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: _statBox(lastText, 'Login Terakhir')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildMenuCard(notifText, pending),
                  const SizedBox(height: 12),
                  _buildLogoutButton(),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // =========================
  // KARTU PROFIL
  // =========================

  Widget _buildProfileCard(String nama, String email, String foto) {
    final image = _fotoProvider(foto);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      decoration: _cardDecoration(radius: 22),
      child: Column(
        children: [
          _buildAvatar(nama, image),
          const SizedBox(height: 12),
          Text(
            nama,
            textAlign: TextAlign.center,
            style: _t(18, w: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(email, style: _t(12, color: _C.blue)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: _C.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Super Admin SehatKu',
              style: _t(11, w: FontWeight.w700, color: _C.teal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatar(String nama, ImageProvider? image) {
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
              border: Border.all(color: _C.border),
              boxShadow: [
                BoxShadow(
                  color: _C.navy.withValues(alpha: 0.12),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 38,
              backgroundColor: _C.blue.withValues(alpha: 0.12),
              backgroundImage: image,
              child: image == null
                  ? Text(
                nama.trim().isEmpty ? 'A' : nama.trim()[0].toUpperCase(),
                style: _t(26, w: FontWeight.w800, color: _C.blue),
              )
                  : null,
            ),
          ),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: _C.blue,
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

  Widget _statBox(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: _cardDecoration(radius: 18),
      child: Column(
        children: [
          Text(
            value,
            style: _t(22, w: FontWeight.w800, color: _C.blue, height: 1.1),
          ),
          const SizedBox(height: 4),
          Text(label, style: _t(11, color: _C.grey)),
        ],
      ),
    );
  }

  // =========================
  // MENU
  // =========================

  Widget _buildMenuCard(String notifText, int pending) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: _cardDecoration(radius: 20),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          children: [
            _menuTile(
              icon: Icons.notifications_none_rounded,
              color: _C.indigo,
              title: 'Notifikasi Admin',
              subtitle: notifText,
              onTap: () => _openNotifications(pending),
            ),
            _divider(),
            _menuTile(
              icon: Icons.monitor_heart_outlined,
              color: _C.teal,
              title: 'Status & State Sistem',
              subtitle: 'Pratinjau Empty, Loading, dan Error State',
              onTap: _openStateSheet,
            ),
            _divider(),
            _menuTile(
              icon: Icons.shield_outlined,
              color: _C.blue,
              title: 'Keamanan & Autentikasi 2FA',
              subtitle: 'Aktif untuk akun administrator',
              trailing: Text(
                'Aktif',
                style: _t(11.5, w: FontWeight.w700, color: _C.teal),
              ),
              onTap: _openSecurity,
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
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: _t(13, w: FontWeight.w800)),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _t(11, color: _C.grey),
                  ),
                ],
              ),
            ),
            trailing ??
                const Icon(Icons.chevron_right_rounded,
                    size: 22, color: _C.grey),
          ],
        ),
      ),
    );
  }

  Widget _divider() => const Divider(
    height: 1,
    indent: 66,
    endIndent: 14,
    color: _C.border,
  );

  // =========================
  // TOMBOL KELUAR
  // =========================

  Widget _buildLogoutButton() {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _logout,
        icon: const Icon(Icons.logout_rounded, size: 18, color: _C.danger),
        label: Text(
          'Keluar dari Panel Admin',
          style: _t(13, w: FontWeight.w800, color: _C.danger),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: BorderSide(color: _C.danger.withValues(alpha: 0.45)),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration({required double radius}) => BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: _C.border),
    boxShadow: [
      BoxShadow(
        color: _C.navy.withValues(alpha: 0.05),
        blurRadius: 14,
        offset: const Offset(0, 4),
      ),
    ],
  );
}

// ============================================================
//        PRATINJAU STATE: LOADING / EMPTY / ERROR
// ============================================================

enum _PreviewState { loading, empty, error }

class _StatePreviewSheet extends StatefulWidget {
  const _StatePreviewSheet();

  @override
  State<_StatePreviewSheet> createState() => _StatePreviewSheetState();
}

class _StatePreviewSheetState extends State<_StatePreviewSheet> {
  _PreviewState _state = _PreviewState.loading;

  Future<void> _retry() async {
    setState(() => _state = _PreviewState.loading);
    await Future.delayed(const Duration(milliseconds: 1200));
    if (mounted) setState(() => _state = _PreviewState.empty);
  }

  Widget _chip(String label, _PreviewState value) {
    final selected = _state == value;

    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _state = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? _C.blue : _C.bg,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: _t(
              12,
              w: FontWeight.w700,
              color: selected ? Colors.white : _C.grey,
            ),
          ),
        ),
      ),
    );
  }

  Widget _preview() {
    switch (_state) {
      case _PreviewState.loading:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 14),
            Text('Memuat data...', style: _t(13, w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Mohon tunggu sebentar.', style: _t(11.5, color: _C.grey)),
          ],
        );

      case _PreviewState.empty:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 44, color: Colors.grey.shade400),
            const SizedBox(height: 10),
            Text('Belum ada data', style: _t(13, w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Data akan muncul di sini setelah tersedia.',
                style: _t(11.5, color: _C.grey)),
          ],
        );

      case _PreviewState.error:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 44, color: _C.danger),
            const SizedBox(height: 10),
            Text('Terjadi kesalahan', style: _t(13, w: FontWeight.w700)),
            const SizedBox(height: 2),
            Text('Gagal memuat data. Periksa koneksi lalu coba lagi.',
                textAlign: TextAlign.center,
                style: _t(11.5, color: _C.grey)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _retry,
              style: ElevatedButton.styleFrom(
                backgroundColor: _C.blue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text('Coba Lagi',
                  style: _t(12, w: FontWeight.w700, color: Colors.white)),
            ),
          ],
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: _C.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Status & State Sistem',
                style: _t(17, w: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(
              'Pratinjau tampilan Loading, Empty, dan Error.',
              style: _t(12, color: _C.grey),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _chip('Loading', _PreviewState.loading),
                const SizedBox(width: 8),
                _chip('Empty', _PreviewState.empty),
                const SizedBox(width: 8),
                _chip('Error', _PreviewState.error),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              height: 210,
              decoration: BoxDecoration(
                color: _C.bg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _C.border),
              ),
              child: Center(child: _preview()),
            ),
          ],
        ),
      ),
    );
  }
}