import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class LoginView extends StatelessWidget {
  LoginView({super.key});

  final auth = Get.find<AuthController>();
  final namaC = TextEditingController();
  final emailC = TextEditingController();
  final passC = TextEditingController();
  final isRegister = false.obs;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Obx(() => Column(
              children: [
                Text(isRegister.value ? 'Daftar SehatKu' : 'Masuk SehatKu',
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
                const SizedBox(height: 24),
                if (isRegister.value) ...[
                  TextField(
                    controller: namaC,
                    decoration: const InputDecoration(
                        labelText: 'Nama', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: emailC,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                      labelText: 'Email', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: passC,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Password', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: auth.isLoading.value
                        ? null
                        : () {
                      final e = emailC.text.trim();
                      final p = passC.text.trim();
                      if (isRegister.value) {
                        auth.register(namaC.text.trim(), e, p);
                      } else {
                        auth.login(e, p);
                      }
                    },
                    child: auth.isLoading.value
                        ? const SizedBox(
                        height: 20,
                        width: 20,
                        child:
                        CircularProgressIndicator(strokeWidth: 2))
                        : Text(isRegister.value ? 'Daftar' : 'Masuk'),
                  ),
                ),
                TextButton(
                  onPressed: () => isRegister.toggle(),
                  child: Text(isRegister.value
                      ? 'Sudah punya akun? Masuk'
                      : 'Belum punya akun? Daftar'),
                ),
              ],
            )),
          ),
        ),
      ),
    );
  }
}