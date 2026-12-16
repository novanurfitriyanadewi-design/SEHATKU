import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../controllers/izin_service.dart';
import '../../controllers/theme_controller.dart';
import '../../routes/app_routes.dart';
import '../../theme/sehatku_dark.dart';
import 'dokter_pages.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  static const _defAir = 2100;
  static const _defOlahraga = 30;
  static const _defTidur = 8.0;

  final _user = FirebaseAuth.instance.currentUser;
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _stream;
  bool _uploadingFoto = false;

  DocumentReference<Map<String, dynamic>>? get _ref => _user == null
      ? null
      : FirebaseFirestore.instance.collection('users').doc(_user.uid);

  @override
  void initState() {
    super.initState();
    _stream = _ref?.snapshots();
  }

  String _ribuan(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return b.toString();
  }

  String _fmtNum(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _gantiFoto() async {
    final ref = _ref;
    if (ref == null || _uploadingFoto) return;

    final media = await MediaService.pilihSumberDanAmbil(
      context,
      judul: 'Ubah Foto Profil',
      imageQuality: 65,
      maxWidth: 320,
    );
    if (media == null) return;

    setState(() => _uploadingFoto = true);
    try {
      await ref.update({'fotoUrl': media.toDataUri()});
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
    final p = Pal.of(context);
    final ya = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.solid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Keluar dari akun?', style: p.t(16, w: FontWeight.w800)),
        content: Text(
          'Kamu perlu masuk lagi untuk memakai SehatKu.',
          style: p.t(13, color: p.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Batal', style: p.t(13, w: FontWeight.w700)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Keluar',
              style: p.t(13, w: FontWeight.w800, color: Pal.danger),
            ),
          ),
        ],
      ),
    );
    if (ya != true) return;
    await FirebaseAuth.instance.signOut();
    Get.offAllNamed(AppRoutes.login);
  }

  void _editProfil(Map<String, dynamic> u) {
    Get.bottomSheet(
      _FormSheet(
        title: 'Edit Profil',
        labels: const ['Nama lengkap', 'Usia (tahun)'],
        initial: [
          (u['nama'] ?? '').toString(),
          u['usia'] == null ? '' : u['usia'].toString(),
        ],
        numeric: const [false, true],
        onSave: (v) async {
          final nama = v[0].trim();
          final usia = int.tryParse(v[1].trim());
          if (nama.isEmpty) return 'Nama tidak boleh kosong.';
          if (v[1].trim().isNotEmpty &&
              (usia == null || usia < 1 || usia > 120)) {
            return 'Usia harus 1–120.';
          }
          try {
            await _ref!.update({'nama': nama, 'usia': ?usia});
            return null;
          } catch (_) {
            return 'Gagal menyimpan. Coba lagi.';
          }
        },
      ),
      isScrollControlled: true,
    );
  }

  void _editTarget(int air, int olahraga, double tidur) {
    Get.bottomSheet(
      _FormSheet(
        title: 'Target Harian',
        labels: const ['Air minum (ml)', 'Olahraga (menit)', 'Tidur (jam)'],
        initial: [air.toString(), olahraga.toString(), _fmtNum(tidur)],
        numeric: const [true, true, true],
        onSave: (v) async {
          final a = int.tryParse(v[0].trim());
          final o = int.tryParse(v[1].trim());
          final t = double.tryParse(v[2].trim().replaceAll(',', '.'));
          if (a == null || a < 500 || a > 6000) {
            return 'Air minum harus 500–6000 ml.';
          }
          if (o == null || o < 5 || o > 300) {
            return 'Olahraga harus 5–300 menit.';
          }
          if (t == null || t < 3 || t > 14) return 'Tidur harus 3–14 jam.';
          try {
            await _ref!.update({
              'targetAir': a,
              'targetOlahraga': o,
              'targetTidur': t,
            });
            return null;
          } catch (_) {
            return 'Gagal menyimpan. Coba lagi.';
          }
        },
      ),
      isScrollControlled: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    if (_stream == null) {
      return Center(
        child: Text(
          'Sesi berakhir. Silakan masuk kembali.',
          style: p.t(13, color: p.muted),
        ),
      );
    }
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _stream,
      builder: (context, snap) {
        final u = snap.data?.data() ?? <String, dynamic>{};
        final nama = (u['nama'] ?? '').toString().trim();
        final tampil = nama.isNotEmpty
            ? nama
            : (_user?.email?.split('@').first ?? '-');
        final usia = (u['usia'] as num?)?.toInt();
        final tAir = (u['targetAir'] as num?)?.toInt() ?? _defAir;
        final tOr = (u['targetOlahraga'] as num?)?.toInt() ?? _defOlahraga;
        final tTd = (u['targetTidur'] as num?)?.toDouble() ?? _defTidur;
        final foto = (u['fotoUrl'] ?? u['foto'] ?? '').toString();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Profil', style: p.t(26, w: FontWeight.w800, ls: -0.5)),
              const SizedBox(height: 16),
              // Kartu profil
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: p.card(r: 32),
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _gantiFoto,
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          SkAvatar(foto: foto, nama: tampil, size: 84),
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: p.accent,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.solid, width: 2),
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
                    ),
                    const SizedBox(height: 12),
                    Text(tampil, style: p.t(19, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(_user?.email ?? '-', style: p.t(12, color: p.muted)),
                    if (usia != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: p.soft,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          '$usia tahun',
                          style: p.t(11, w: FontWeight.w700, color: p.accent),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    GestureDetector(
                      onTap: () => _editProfil(u),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: p.accent.withValues(alpha: 0.6),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.edit_outlined,
                              size: 14,
                              color: p.accent,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Edit Profil',
                              style: p.t(
                                12,
                                w: FontWeight.w700,
                                color: p.accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Target harian
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: p.card(r: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Target Harian',
                            style: p.t(15, w: FontWeight.w800),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _editTarget(tAir, tOr, tTd),
                          child: Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: p.accent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _targetRow(
                      p,
                      Icons.water_drop_rounded,
                      'Air minum',
                      '${_ribuan(tAir)} ml',
                      const Color(0xFF3B7DDD),
                    ),
                    const SizedBox(height: 10),
                    _targetRow(
                      p,
                      Icons.directions_run_rounded,
                      'Olahraga',
                      '$tOr menit',
                      const Color(0xFF0EA5E9),
                    ),
                    const SizedBox(height: 10),
                    _targetRow(
                      p,
                      Icons.bedtime_rounded,
                      'Tidur',
                      '${_fmtNum(tTd)} jam',
                      const Color(0xFF6C7CF0),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Pengaturan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: p.card(r: 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pengaturan', style: p.t(15, w: FontWeight.w800)),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _iconBox(p, Icons.dark_mode_outlined, p.accent),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Mode Gelap',
                                style: p.t(13, w: FontWeight.w700),
                              ),
                              Text(
                                'Tampilan lebih nyaman di tempat gelap',
                                style: p.t(11, color: p.muted),
                              ),
                            ],
                          ),
                        ),
                        Obx(
                          () => Switch(
                            value: ThemeController.to.isDark.value,
                            onChanged: ThemeController.to.setDark,
                            activeTrackColor: Pal.brandB,
                            thumbColor: const WidgetStatePropertyAll(
                              Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Divider(height: 26, color: p.muted.withValues(alpha: 0.15)),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Get.to(() => const JadwalSayaPage()),
                      child: Row(
                        children: [
                          _iconBox(p, Icons.event_note_outlined, p.accent),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Jadwal Konsultasi Saya',
                              style: p.t(13, w: FontWeight.w700),
                            ),
                          ),
                          Icon(Icons.chevron_right_rounded, color: p.muted),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _logout,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: Pal.danger),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.logout_rounded,
                        size: 18,
                        color: Pal.danger,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Keluar',
                        style: p.t(14, w: FontWeight.w800, color: Pal.danger),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _iconBox(Pal p, IconData icon, Color c) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 19, color: c),
    );
  }

  Widget _targetRow(Pal p, IconData icon, String label, String nilai, Color c) {
    return Row(
      children: [
        _iconBox(p, icon, c),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: p.t(13, w: FontWeight.w600)),
        ),
        Text(
          nilai,
          style: p.t(13, w: FontWeight.w800, color: c),
        ),
      ],
    );
  }
}

/// Bottom sheet form sederhana (dipakai edit profil & target).
class _FormSheet extends StatefulWidget {
  final String title;
  final List<String> labels;
  final List<String> initial;
  final List<bool> numeric;
  final Future<String?> Function(List<String> values) onSave;

  const _FormSheet({
    required this.title,
    required this.labels,
    required this.initial,
    required this.numeric,
    required this.onSave,
  });

  @override
  State<_FormSheet> createState() => _FormSheetState();
}

class _FormSheetState extends State<_FormSheet> {
  late final List<TextEditingController> _c = [
    for (final s in widget.initial) TextEditingController(text: s),
  ];
  String? _err;
  bool _busy = false;

  @override
  void dispose() {
    for (final c in _c) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await widget.onSave(_c.map((c) => c.text).toList());
    if (!mounted) return;
    if (e == null) {
      Get.back();
    } else {
      setState(() {
        _err = e;
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: p.solid,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.muted.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(widget.title, style: p.t(18, w: FontWeight.w800)),
            const SizedBox(height: 14),
            for (var i = 0; i < _c.length; i++) ...[
              Text(
                widget.labels[i],
                style: p.t(12, w: FontWeight.w600, color: p.muted),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _c[i],
                style: p.t(14),
                keyboardType: widget.numeric[i]
                    ? const TextInputType.numberWithOptions(decimal: true)
                    : TextInputType.name,
                inputFormatters: widget.numeric[i]
                    ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]
                    : null,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: p.soft,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (_err != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(_err!, style: p.t(12, color: Pal.danger)),
              ),
            SkPrimaryButton(label: 'Simpan', loading: _busy, onTap: _save),
          ],
        ),
      ),
    );
  }
}
