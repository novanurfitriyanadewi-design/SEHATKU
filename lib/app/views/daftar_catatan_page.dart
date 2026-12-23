import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/notes_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import '../utils/validators.dart';

/// Halaman `/catatan` yang dilindungi oleh [AuthMiddleware].
class DaftarCatatanPage extends StatefulWidget {
  const DaftarCatatanPage({super.key});

  @override
  State<DaftarCatatanPage> createState() => _DaftarCatatanPageState();
}

class _DaftarCatatanPageState extends State<DaftarCatatanPage> {
  bool _modeLokal = false;

  NotesController get controller => Get.find<NotesController>();

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Daftar Catatan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Kembali ke Beranda',
            onPressed: () {
              // AppRoutes.home sudah dihapus. Kalau ada halaman sebelumnya,
              // cukup kembali; kalau tidak ada, arahkan ke beranda user.
              if (Navigator.canPop(context)) {
                Get.back();
              } else {
                Get.offAllNamed(AppRoutes.userHome);
              }
            },
            icon: const Icon(Icons.home_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: auth.logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Obx(() {
        if (!_modeLokal &&
            controller.isLoading.value &&
            controller.notes.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_modeLokal &&
            controller.isLocalLoading.value &&
            controller.daftarCatatan.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return RefreshIndicator(
          onRefresh: _modeLokal
              ? controller.muatCatatan
              : controller.fetchNotes,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SessionCard(auth: auth),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment<bool>(
                    value: false,
                    icon: Icon(Icons.cloud_outlined),
                    label: Text('REST API'),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    icon: Icon(Icons.storage_outlined),
                    label: Text('Lokal (SQLite)'),
                  ),
                ],
                selected: {_modeLokal},
                onSelectionChanged: (sel) {
                  setState(() => _modeLokal = sel.first);
                },
              ),
              const SizedBox(height: 12),
              if (_modeLokal)
                ..._buildLocalList(context)
              else
                ..._buildRemoteList(context),
            ],
          ),
        );
      }),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddNoteDialog(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Catatan'),
      ),
    );
  }

  List<Widget> _buildRemoteList(BuildContext context) {
    return [
      if (controller.errorMessage.value != null)
        Card(
          color: Theme.of(context).colorScheme.errorContainer,
          child: ListTile(
            leading: const Icon(Icons.cloud_off_outlined),
            title: const Text('Gagal memuat catatan dari REST API'),
            subtitle: Text(controller.errorMessage.value!),
            trailing: TextButton(
              onPressed: controller.fetchNotes,
              child: const Text('Coba Lagi'),
            ),
          ),
        ),
      if (controller.notes.isEmpty && controller.errorMessage.value == null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              Icon(
                Icons.note_alt_outlined,
                size: 54,
                color: AppColors.lightBlue,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada catatan.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Ketuk tombol + untuk menambah catatan baru.',
                style: TextStyle(color: AppColors.secondary),
              ),
            ],
          ),
        )
      else
        ...controller.notes.map(
          (note) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0x1F2864CC),
                child: Icon(Icons.note, color: AppColors.primary),
              ),
              title: Text(
                note.title.isEmpty ? 'Tanpa Judul' : note.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(note.content),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => controller.deleteNote(note.id),
              ),
            ),
          ),
        ),
    ];
  }

  List<Widget> _buildLocalList(BuildContext context) {
    return [
      if (controller.localError.value != null)
        Card(
          color: Theme.of(context).colorScheme.errorContainer,
          child: ListTile(
            leading: const Icon(Icons.error_outline),
            title: const Text('Gagal memuat catatan lokal'),
            subtitle: Text(controller.localError.value!),
            trailing: TextButton(
              onPressed: controller.muatCatatan,
              child: const Text('Coba Lagi'),
            ),
          ),
        ),
      if (controller.daftarCatatan.isEmpty &&
          controller.localError.value == null)
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 48),
          child: Column(
            children: [
              Icon(
                Icons.storage_rounded,
                size: 54,
                color: AppColors.lightBlue,
              ),
              SizedBox(height: 12),
              Text(
                'Belum ada catatan lokal.',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Ketuk tombol + untuk menyimpan ke database lokal.',
                style: TextStyle(color: AppColors.secondary),
              ),
            ],
          ),
        )
      else
        ...controller.daftarCatatan.map((row) {
          final id = (row['id'] as num?)?.toInt();
          final judul = (row['judul'] ?? '').toString();
          final isi = (row['isi'] ?? '').toString();
          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0x1F2864CC),
                child: Icon(Icons.note, color: AppColors.primary),
              ),
              title: Text(
                judul.isEmpty ? 'Tanpa Judul' : judul,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(isi),
              trailing: id == null
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () => controller.hapusCatatan(id),
                    ),
            ),
          );
        }),
    ];
  }

  void _showAddNoteDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Catatan Baru'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: titleController,
                validator: (v) => FormValidators.validateRequired(v, 'Judul'),
                decoration: const InputDecoration(
                  labelText: 'Judul',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: contentController,
                maxLines: 3,
                validator: (v) =>
                    FormValidators.validateRequired(v, 'Isi catatan'),
                decoration: const InputDecoration(
                  labelText: 'Isi Catatan',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          Obx(() {
            final submitting = controller.isSubmitting.value;
            return ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                if (!(formKey.currentState?.validate() ?? false)) return;
                final ok = _modeLokal
                    ? await controller.tambahCatatan(
                        titleController.text,
                        contentController.text,
                      )
                    : await controller.addNote(
                        title: titleController.text,
                        content: contentController.text,
                      );
                if (ok && dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
              },
              child: submitting
                  ? const SizedBox(
                height: 16,
                width: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Simpan'),
            );
          }),
        ],
      ),
    ).whenComplete(() {
      titleController.dispose();
      contentController.dispose();
    });
  }
}

class _SessionCard extends StatelessWidget {
  final AuthController auth;

  const _SessionCard({required this.auth});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final display = auth.userName.value ?? auth.userEmail.value ?? 'Pengguna';
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const Icon(Icons.verified_user_outlined, color: AppColors.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Login sebagai $display',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'JWT aktif di FlutterSecureStorage & dikirim via Authorization header',
                    style: TextStyle(fontSize: 12, color: AppColors.secondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }
}