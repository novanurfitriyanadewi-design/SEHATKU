import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../routes/app_routes.dart';

class HomeTestView extends StatelessWidget {
  const HomeTestView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    return Scaffold(
      appBar: AppBar(title: const Text('Home (test)')),
      body: Center(
        child: Obx(() => Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 64),
            const SizedBox(height: 12),
            Text('Login berhasil!',
                style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Email: ${auth.userEmail.value ?? '-'}'),
            Text('Nama: ${auth.userName.value ?? '-'}'),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Get.toNamed(AppRoutes.catatan),
              child: const Text('Buka Daftar Catatan'),
            ),
            const SizedBox(height: 12),
            TextButton(
              onPressed: auth.logout,
              child: const Text('Logout'),
            ),
          ],
        )),
      ),
    );
  }
}
