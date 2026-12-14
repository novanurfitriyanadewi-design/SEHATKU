import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';
import '../theme/sehatku_ui.dart';
import '../utils/validators.dart';

/// Halaman Masuk (Login) — satu halaman untuk semua role.
/// Setelah login, AuthController mengarahkan ke beranda sesuai role.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _remember = true;

  AuthController get _auth => Get.find<AuthController>();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final args = Get.arguments;
    final redirectTo = args is Map ? args['redirectTo']?.toString() : null;

    await _auth.login(
      _email.text.trim(),
      _password.text,
      redirectTo: redirectTo,
    );
  }

  InputDecoration _decoration(String hint, IconData icon, {Widget? suffix, String? labelText}) {
    return SK.inputDecoration(hint, suffix: suffix).copyWith(
      labelText: labelText,
      fillColor: const Color(0xFFF5F7FB).withValues(alpha: 0.9),
      prefixIcon: Icon(icon, size: 19, color: SK.primary),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: SK.navy,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SK.canvas,
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFDCEBFF), SK.canvas, Color(0xFFF4F8FD)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: Stack(
          children: [
            // Ambient orbs
            const _Orb(
                top: -80, left: -80, color: Color(0xFF5FA0F0), alpha: 0.35),
            const _Orb(
                top: 280, right: -96, color: Color(0xFF2DD4BF), alpha: 0.22),
            const _Orb(
                bottom: -96, left: -64, color: Color(0xFF86EFAC), alpha: 0.25),

            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _header(),
                          const SizedBox(height: 16),
                          _greeting(),
                          const SizedBox(height: 16),
                          _formCard(),
                          const SizedBox(height: 16),
                          _divider(),
                          const SizedBox(height: 16),
                          _googleButton(),
                          const SizedBox(height: 16),
                          _footer(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SkBackButton(onTap: () {
          if (Navigator.of(context).canPop()) {
            Get.back();
          }
        }),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white),
          ),
          child: const Text('Akun Sehatku',
              style: TextStyle(
                  fontSize: 11, fontWeight: FontWeight.w600, color: SK.muted)),
        ),
      ],
    );
  }

  Widget _greeting() {
    return Column(
      children: [
        Container(
          width: 80,
          height: 80,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withValues(alpha: 0.85),
            border: Border.all(color: Colors.white),
            boxShadow: [
              BoxShadow(
                color: SK.blueEnd.withValues(alpha: 0.28),
                blurRadius: 36,
                offset: const Offset(0, 16),
                spreadRadius: -8,
              ),
            ],
          ),
          child: Image.asset(
            'assets/logo.jpeg',
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                const Icon(Icons.favorite, color: SK.primary, size: 36),
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'Masuk SehatKu',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: SK.navy,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Masuk untuk melanjutkan kebiasaan sehatmu.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: SK.muted),
        ),
      ],
    );
  }

  Widget _formCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.75),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: Colors.white),
        boxShadow: SK.cardShadow,
      ),
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Email'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              validator: FormValidators.validateEmail,
              style: const TextStyle(fontSize: 14, color: SK.navy),
              decoration: _decoration('nama@email.id', Icons.mail_outline, labelText: 'Email'),
            ),
            const SizedBox(height: 12),
            _label('Kata sandi'),
            TextFormField(
              controller: _password,
              obscureText: _obscure,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              validator: FormValidators.validatePassword,
              style: const TextStyle(fontSize: 14, color: SK.navy),
              decoration: _decoration(
                'Masukkan kata sandi',
                Icons.lock_outline,
                labelText: 'Password',
                suffix: IconButton(
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(
                    _obscure
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    size: 20,
                    color: SK.muted,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SizedBox(
                  height: 24,
                  width: 24,
                  child: Checkbox(
                    value: _remember,
                    activeColor: SK.primary,
                    visualDensity: VisualDensity.compact,
                    onChanged: (v) => setState(() => _remember = v ?? false),
                  ),
                ),
                const SizedBox(width: 8),
                const Text('Ingat saya',
                    style: TextStyle(fontSize: 12, color: SK.muted)),
                const Spacer(),
                GestureDetector(
                  onTap: () => Get.snackbar(
                      'Segera hadir', 'Fitur lupa kata sandi belum tersedia.'),
                  child: const Text('Lupa kata sandi?',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: SK.primary)),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Obx(() => _loginButton(_auth.isLoading.value)),
          ],
        ),
      ),
    );
  }

  /// Tombol "Masuk" menggunakan ElevatedButton dengan gradasi latar
  Widget _loginButton(bool loading) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: SK.gradient,
        borderRadius: BorderRadius.circular(999),
        boxShadow: SK.pillShadow,
      ),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          padding: const EdgeInsets.fromLTRB(40, 4, 4, 4),
        ),
        onPressed: loading ? null : _submit,
        child: Row(
          children: [
            const Spacer(),
            if (loading)
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            else
              const Text(
                'Masuk',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
            const Spacer(),
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              child: const Icon(
                Icons.arrow_forward,
                size: 20,
                color: SK.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: SK.outline, height: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('atau', style: TextStyle(fontSize: 12, color: SK.muted)),
        ),
        Expanded(child: Divider(color: SK.outline, height: 1)),
      ],
    );
  }

  Widget _googleButton() {
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white),
          boxShadow: SK.cardShadow,
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => Get.snackbar(
              'Segera hadir', 'Masuk dengan Google belum tersedia.'),
          child: const SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _GoogleG(),
                SizedBox(width: 12),
                Text('Lanjutkan dengan Google',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: SK.navy)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _footer() {
    return Center(
      child: TextButton(
        onPressed: () => Get.toNamed(AppRoutes.rolePicker),
        child: const Text.rich(
          TextSpan(
            text: 'Belum punya akun? ',
            style: TextStyle(
                color: SK.muted, fontSize: 12, fontWeight: FontWeight.w600),
            children: [
              TextSpan(text: 'Daftar', style: TextStyle(color: SK.primary)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Orb extends StatelessWidget {
  final double? top, left, right, bottom;
  final Color color;
  final double alpha;

  const _Orb({
    this.top,
    this.left,
    this.right,
    this.bottom,
    required this.color,
    required this.alpha,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      left: left,
      right: right,
      bottom: bottom,
      child: IgnorePointer(
        child: Container(
          width: 288,
          height: 288,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)],
              stops: const [0, 0.7],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color(0xFFEA4335),
          Color(0xFFFBBC05),
          Color(0xFF34A853),
          Color(0xFF4285F4),
        ],
        stops: [0.25, 0.5, 0.75, 1],
      ).createShader(rect),
      blendMode: BlendMode.srcIn,
      child: const Text('G',
          style: TextStyle(
              fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
    );
  }
}
