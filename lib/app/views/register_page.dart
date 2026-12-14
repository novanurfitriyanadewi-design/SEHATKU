import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import '../utils/validators.dart';

/// Daftar (Register) — khusus PENGGUNA. Role otomatis "user".
class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _usia = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure1 = true;
  bool _obscure2 = true;
  bool _agree = true;

  AuthController get _auth => Get.find<AuthController>();

  @override
  void dispose() {
    _nama.dispose();
    _usia.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_agree) {
      Get.snackbar('Perhatian', 'Setujui Syarat dan Ketentuan dulu ya');
      return;
    }
    await _auth.register(
      _nama.text.trim(),
      _email.text.trim(),
      _password.text,
      usia: int.tryParse(_usia.text.trim()),
    );
  }

  Widget _eye(bool obscured, VoidCallback onTap) => IconButton(
        onPressed: onTap,
        icon: Icon(
          obscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          color: SK.muted,
          size: 20,
        ),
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
              const SkBackButton(),
              const SizedBox(height: 20),
              const Text(
                'Akun',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: SK.primary,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Buat Akun Sehatku',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: SK.navy,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Mulai perjalanan sehatmu hari ini.',
                style: TextStyle(fontSize: 14, color: SK.muted),
              ),
              const SizedBox(height: 20),
              SkField(
                label: 'Nama Lengkap',
                hint: 'Nova Pratama',
                controller: _nama,
                validator: FormValidators.validateName,
              ),
              const SizedBox(height: 12),
              SkField(
                label: 'Usia',
                hint: '24',
                controller: _usia,
                keyboardType: TextInputType.number,
                suffix: const Padding(
                  padding: EdgeInsets.only(right: 20),
                  child: Center(
                    widthFactor: 1,
                    child: Text('tahun',
                        style: TextStyle(fontSize: 12, color: SK.muted)),
                  ),
                ),
                validator: (v) {
                  final text = (v ?? '').trim();
                  if (text.isEmpty) return null; // Usia opsional jika kosong
                  final n = int.tryParse(text);
                  if (n == null) return 'Usia tidak valid';
                  if (n < 5 || n > 99) return 'Usia harus 5–99 tahun';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              SkField(
                label: 'Email',
                hint: 'nova.pratama@email.id',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: FormValidators.validateEmail,
              ),
              const SizedBox(height: 12),
              SkField(
                label: 'Password',
                hint: 'Minimal 6 karakter',
                controller: _password,
                obscure: _obscure1,
                suffix: _eye(
                  _obscure1,
                  () => setState(() => _obscure1 = !_obscure1),
                ),
                validator: FormValidators.validatePassword,
              ),
              const SizedBox(height: 12),
              SkField(
                label: 'Konfirmasi Password',
                hint: 'Ulangi kata sandi',
                controller: _confirm,
                obscure: _obscure2,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                suffix: _eye(
                  _obscure2,
                  () => setState(() => _obscure2 = !_obscure2),
                ),
                validator: (v) =>
                    FormValidators.validateConfirmPassword(v, _password.text),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Checkbox(
                    value: _agree,
                    activeColor: SK.primary,
                    onChanged: (v) => setState(() => _agree = v ?? false),
                  ),
                  const Expanded(
                    child: Text.rich(
                      TextSpan(
                        text: 'Saya setuju dengan ',
                        style: TextStyle(fontSize: 12, color: SK.muted),
                        children: [
                          TextSpan(
                            text: 'Syarat dan Ketentuan',
                            style: TextStyle(color: SK.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Obx(() => SkGradientButton(
                    label: 'Daftar',
                    loading: _auth.isLoading.value,
                    onPressed: _submit,
                  )),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => Get.offNamed(AppRoutes.login),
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
}
