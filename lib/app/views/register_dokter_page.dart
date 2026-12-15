import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import '../utils/validators.dart';

/// Daftar Tenaga Kesehatan — role "dokter", status "pending" (menunggu ACC admin).
class RegisterDokterPage extends StatefulWidget {
  const RegisterDokterPage({super.key});

  @override
  State<RegisterDokterPage> createState() => _RegisterDokterPageState();
}

class _RegisterDokterPageState extends State<RegisterDokterPage> {
  static const _spesialisList = [
    'Dokter Umum',
    'Ahli Gizi',
    'Dokter Anak',
    'Dokter Olahraga',
    'Geriatri',
  ];

  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _str = TextEditingController();
  final _tempat = TextEditingController();
  String _spesialis = _spesialisList.first;
  bool _obscure = true;

  AuthController get _auth => Get.find<AuthController>();

  @override
  void dispose() {
    _nama.dispose();
    _email.dispose();
    _password.dispose();
    _str.dispose();
    _tempat.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await _auth.registerDokter(
      nama: _nama.text.trim(),
      email: _email.text.trim(),
      password: _password.text,
      spesialis: _spesialis,
      nomorStr: _str.text.trim(),
      tempatPraktik: _tempat.text.trim(),
    );
  }

  BoxDecoration get _cardDecoration => BoxDecoration(
    color: Colors.white.withValues(alpha: 0.75),
    borderRadius: BorderRadius.circular(28),
    border: Border.all(color: Colors.white),
    boxShadow: SK.cardShadow,
  );

  @override
  Widget build(BuildContext context) {
    return SkPage(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  SkBackButton(),
                  SizedBox(width: 8),
                  SkDokterBadge(),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Daftar sebagai Tenaga Kesehatan',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: SK.navy,
                  letterSpacing: -0.25,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Lengkapi data praktik dan dokumen STR Anda.',
                style: TextStyle(fontSize: 14, color: SK.muted),
              ),
              const SizedBox(height: 16),

              // Card form
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration,
                child: Column(
                  children: [
                    SkField(
                      label: 'Nama lengkap dan gelar',
                      hint: 'dr. Ayu Lestari',
                      controller: _nama,
                      validator: FormValidators.validateName,
                    ),
                    const SizedBox(height: 12),
                    SkField(
                      label: 'Email',
                      hint: 'ayu.lestari@klinik.id',
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      validator: FormValidators.validateEmail,
                    ),
                    const SizedBox(height: 12),
                    SkField(
                      label: 'Kata sandi',
                      hint: 'Minimal 8 karakter',
                      controller: _password,
                      obscure: _obscure,
                      suffix: IconButton(
                        onPressed: () => setState(() => _obscure = !_obscure),
                        icon: Icon(
                          _obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: SK.muted,
                          size: 20,
                        ),
                      ),
                      validator: FormValidators.validatePassword,
                    ),
                    const SizedBox(height: 12),
                    _spesialisDropdown(),
                    const SizedBox(height: 12),
                    SkField(
                      label: 'Nomor STR',
                      hint: '3121100123456789',
                      controller: _str,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (v) {
                        final s = (v ?? '').trim();
                        if (s.isEmpty) return 'Nomor STR wajib diisi';
                        if (s.length < 8) return 'Nomor STR tidak valid';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    SkField(
                      label: 'Tempat praktik atau instansi',
                      hint: 'Klinik Sehat Sentosa Jakarta',
                      controller: _tempat,
                      textInputAction: TextInputAction.done,
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Tempat praktik wajib diisi'
                          : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Upload (placeholder)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: _cardDecoration,
                child: Row(
                  children: [
                    Expanded(
                      child: _uploadBox(
                        Icons.add_a_photo_outlined,
                        'Unggah foto',
                            () {
                          // Image picker placeholder
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _uploadBox(
                        Icons.upload_file,
                        'Unggah dokumen STR',
                            () {
                          // File picker placeholder
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Info banner
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: SK.primaryContainer.withValues(alpha: 0.8),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, size: 18, color: SK.primary),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Akunmu akan diverifikasi admin sebelum bisa menerima pasien.',
                        style: TextStyle(
                            fontSize: 12, color: SK.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Obx(() => SkGradientButton(
                label: 'Kirim Pendaftaran',
                loading: _auth.isLoading.value,
                onPressed: _submit,
              )),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Get.offAllNamed(AppRoutes.login),
                  child: const Text.rich(
                    TextSpan(
                      text: 'Sudah punya akun? ',
                      style: TextStyle(color: SK.muted, fontSize: 12),
                      children: [
                        TextSpan(
                          text: 'Masuk',
                          style: TextStyle(color: SK.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _spesialisDropdown() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(bottom: 6),
          child: Text(
            'Spesialis',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: SK.navy,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: _spesialis,
          icon: const Icon(Icons.keyboard_arrow_down, color: SK.muted),
          decoration: SK.inputDecoration(''),
          style: const TextStyle(fontSize: 14, color: SK.navy),
          items: _spesialisList
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) => setState(() => _spesialis = v ?? _spesialis),
        ),
      ],
    );
  }

  Widget _uploadBox(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(24),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: SK.primaryContainer.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: SK.primary.withValues(alpha: 0.6)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 24, color: SK.primary),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: SK.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}