import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/sehatku_ui.dart';

/// Halaman Placeholder Dashboard Admin SehatKu.
class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});

  Future<void> _setStatus(String uid, String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'status': status});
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

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    final Stream<QuerySnapshot<Map<String, dynamic>>> allUsersStream =
        FirebaseFirestore.instance.collection('users').snapshots();

    final Stream<QuerySnapshot<Map<String, dynamic>>> pendingDokterStream =
        FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'dokter')
            .where('status', isEqualTo: 'pending')
            .snapshots();

    return SkPage(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info & Logout
            Row(
              children: [
                const Text(
                  'Dashboard Admin SehatKu',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SK.navy,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Keluar / Logout',
                  onPressed: auth.logout,
                  icon: const Icon(Icons.logout, color: SK.navy),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Card Profil Admin Placeholder
            Obx(() => Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: Colors.white),
                    boxShadow: SK.cardShadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Selamat Datang, Admin',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: SK.navy,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text('Nama: ${auth.userName.value ?? '-'}',
                          style: const TextStyle(fontSize: 13, color: SK.navy)),
                      Text('Email: ${auth.userEmail.value ?? '-'}',
                          style: const TextStyle(fontSize: 13, color: SK.navy)),
                      Text('Role: ${auth.role.value}',
                          style: const TextStyle(fontSize: 13, color: SK.navy)),
                      Text('Status: ${auth.status.value}',
                          style: const TextStyle(fontSize: 13, color: SK.navy)),
                    ],
                  ),
                )),

            const SizedBox(height: 16),

            // Ringkasan Jumlah Pengguna & Dokter
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: allUsersStream,
              builder: (context, snap) {
                int totalUsers = 0;
                int totalDokter = 0;
                if (snap.hasData) {
                  final docs = snap.data!.docs;
                  for (final doc in docs) {
                    final r = doc.data()['role']?.toString();
                    if (r == 'user') totalUsers++;
                    if (r == 'dokter') totalDokter++;
                  }
                }

                return Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SK.primaryContainer.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            const Text('Total User',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: SK.onPrimaryContainer)),
                            const SizedBox(height: 4),
                            Text('$totalUsers',
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: SK.primary)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: SK.primaryContainer.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          children: [
                            const Text('Total Dokter',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: SK.onPrimaryContainer)),
                            const SizedBox(height: 4),
                            Text('$totalDokter',
                                style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: SK.primary)),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 20),
            const Text(
              'Verifikasi Pendaftaran Dokter',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: SK.navy,
              ),
            ),
            const SizedBox(height: 8),

            // Daftar Dokter Pending
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: pendingDokterStream,
                builder: (context, snap) {
                  if (snap.hasError) {
                    return Center(
                      child: Text('Gagal memuat data:\n${snap.error}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: SK.muted)),
                    );
                  }
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final docs = snap.data!.docs;
                  if (docs.isEmpty) {
                    return const Center(
                      child: Text('Tidak ada pendaftaran dokter yang pending.',
                          style: TextStyle(color: SK.muted)),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: docs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (_, i) => _DokterCard(
                      uid: docs[i].id,
                      data: docs[i].data(),
                      onApprove: () => _setStatus(docs[i].id, 'active'),
                      onReject: () => _setStatus(docs[i].id, 'rejected'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DokterCard extends StatelessWidget {
  final String uid;
  final Map<String, dynamic> data;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  const _DokterCard({
    required this.uid,
    required this.data,
    required this.onApprove,
    required this.onReject,
  });

  Widget _row(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Row(
          children: [
            Icon(icon, size: 15, color: SK.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(text,
                  style: const TextStyle(fontSize: 12, color: SK.muted)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white),
        boxShadow: SK.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                data['nama'] ?? '-',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: SK.navy,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.orange.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  data['status'] ?? 'pending',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade900,
                  ),
                ),
              ),
            ],
          ),
          _row(Icons.email_outlined, data['email'] ?? '-'),
          if (data['spesialis'] != null)
            _row(Icons.work_outline, data['spesialis'].toString()),
          if (data['nomorStr'] != null)
            _row(Icons.badge_outlined, 'STR: ${data['nomorStr']}'),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    shape: const StadiumBorder(),
                    side: BorderSide(color: Colors.red.shade300),
                    foregroundColor: Colors.red.shade600,
                    minimumSize: const Size.fromHeight(40),
                  ),
                  onPressed: onReject,
                  child: const Text('Tolak'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: SkGradientButton(
                    label: 'Setujui',
                    onPressed: onApprove,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
