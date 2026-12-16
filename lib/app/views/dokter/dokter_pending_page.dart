import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/auth_controller.dart';
import '../../theme/sehatku_ui.dart';

/// Halaman Menunggu Persetujuan Admin untuk Dokter Pending.
/// Status dicek otomatis tiap 15 detik, jadi tidak perlu tombol manual.
class DokterPendingPage extends StatefulWidget {
  const DokterPendingPage({super.key});

  @override
  State<DokterPendingPage> createState() => _DokterPendingPageState();
}

class _DokterPendingPageState extends State<DokterPendingPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  Timer? _poller;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    final auth = Get.find<AuthController>();
    // Cek otomatis tiap 15 detik (lewati jika request sebelumnya masih jalan)
    _poller = Timer.periodic(const Duration(seconds: 15), (_) {
      if (!auth.isLoading.value) auth.checkDokterStatus();
    });
  }

  @override
  void dispose() {
    _poller?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  String _initial(String? name) {
    final clean = (name ?? '')
        .replaceFirst(RegExp(r'^dr\.?\s*', caseSensitive: false), '')
        .trim();
    return clean.isEmpty ? 'D' : clean[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return SkPage(
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: SkDokterBadge(),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      child: Column(
                        children: [
                          const SizedBox(height: 24),
                          _buildPulseIcon(),
                          const SizedBox(height: 24),
                          const Text(
                            'Menunggu Persetujuan',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: SK.navy,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'Pendaftaran Anda sebagai dokter sedang ditinjau oleh Admin. '
                                  'Setelah diverifikasi, akun Anda akan aktif otomatis.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.5,
                                color: SK.muted,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          _buildProfileCard(auth),
                          const SizedBox(height: 16),
                          _buildTimelineCard(),
                          const SizedBox(height: 16),
                          _buildInfoNote(),
                          const SizedBox(height: 8),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.8),
                        side: const BorderSide(color: Colors.white),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: auth.logout,
                      icon: const Icon(Icons.logout, color: SK.navy, size: 20),
                      label: const Text(
                        'Keluar / Logout',
                        style: TextStyle(
                          color: SK.navy,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------- Ikon beranimasi ----------
  Widget _buildPulseIcon() {
    return SizedBox(
      width: 150,
      height: 150,
      child: AnimatedBuilder(
        animation: _pulse,
        builder: (context, child) {
          return Stack(
            alignment: Alignment.center,
            children: [
              _ring(_pulse.value % 1.0),
              _ring((_pulse.value + 0.5) % 1.0),
              child!,
            ],
          );
        },
        child: Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: SK.primaryContainer,
            boxShadow: SK.cardShadow,
            border: Border.all(color: Colors.white, width: 3),
          ),
          child: const Icon(Icons.hourglass_top_rounded,
              size: 42, color: SK.primary),
        ),
      ),
    );
  }

  Widget _ring(double t) {
    final size = 88 + (62 * t);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: SK.primary.withValues(alpha: 0.18 * (1 - t)),
      ),
    );
  }

  // ---------- Kartu profil ----------
  Widget _buildProfileCard(AuthController auth) {
    return Obx(() => Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [Color(0xFF1E5BC6), Color(0xFF2F6FD8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Text(
              _initial(auth.userName.value),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  auth.userName.value ?? '-',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: SK.navy,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.mail_outline_rounded,
                        size: 14, color: SK.muted),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        auth.userEmail.value ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 12.5, color: SK.muted),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _statusChip(auth.status.value),
        ],
      ),
    ));
  }

  Widget _statusChip(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: Colors.orange.shade700,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            status.isEmpty
                ? 'Pending'
                : status[0].toUpperCase() + status.substring(1),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.orange.shade900,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Timeline proses ----------
  Widget _buildTimelineCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
      decoration: _cardDecoration(),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Proses Verifikasi',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: SK.navy,
            ),
          ),
          SizedBox(height: 16),
          _TimelineStep(
            title: 'Pendaftaran terkirim',
            subtitle: 'Data Anda sudah kami terima.',
            state: _StepState.done,
          ),
          _TimelineStep(
            title: 'Verifikasi oleh Admin',
            subtitle: 'Admin sedang memeriksa data & dokumen Anda.',
            state: _StepState.active,
          ),
          _TimelineStep(
            title: 'Akun dokter aktif',
            subtitle: 'Anda dapat mulai melayani pasien.',
            state: _StepState.waiting,
            isLast: true,
          ),
        ],
      ),
    );
  }

  // ---------- Catatan info ----------
  Widget _buildInfoNote() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SK.primaryContainer.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline_rounded, size: 20, color: SK.primary),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Proses verifikasi biasanya memakan waktu maksimal 1x24 jam. '
                  'Halaman ini akan memperbarui status Anda secara otomatis.',
              style: TextStyle(
                fontSize: 12.5,
                height: 1.5,
                color: SK.navy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.9),
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white),
    boxShadow: SK.cardShadow,
  );
}

// =====================================================
// Widget langkah timeline
// =====================================================
enum _StepState { done, active, waiting }

class _TimelineStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final _StepState state;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.state,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final Color color;
    final Widget icon;

    switch (state) {
      case _StepState.done:
        color = Colors.green.shade600;
        icon = const Icon(Icons.check_rounded, size: 16, color: Colors.white);
        break;
      case _StepState.active:
        color = SK.primary;
        icon = const SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation(Colors.white),
          ),
        );
        break;
      case _StepState.waiting:
        color = Colors.grey.shade300;
        icon = Icon(Icons.circle, size: 8, color: Colors.grey.shade500);
        break;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: icon,
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    color: state == _StepState.done
                        ? Colors.green.shade300
                        : Colors.grey.shade300,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 12 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color:
                      state == _StepState.waiting ? SK.muted : SK.navy,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: SK.muted,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}