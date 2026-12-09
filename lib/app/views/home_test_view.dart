import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';

class HomeTestView extends StatelessWidget {
  const HomeTestView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Home (test)')),
      body: Center(
        child: FutureBuilder<DocumentSnapshot>(
          future: FirebaseFirestore.instance
              .collection('users')
              .doc(user?.uid)
              .get(),
          builder: (context, snap) {
            if (!snap.hasData) return const CircularProgressIndicator();
            final data = snap.data!.data() as Map<String, dynamic>?;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.check_circle, color: Colors.green, size: 64),
                const SizedBox(height: 12),
                Text('Login berhasil!',
                    style: Theme.of(context).textTheme.titleLarge),
                Text('Email: ${user?.email}'),
                Text('Nama (dari Firestore): ${data?['nama'] ?? '-'}'),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Get.find<AuthController>().logout(),
                  child: const Text('Logout'),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}