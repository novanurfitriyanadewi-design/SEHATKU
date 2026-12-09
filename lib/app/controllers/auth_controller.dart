import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class AuthController extends GetxController {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;
  final isLoading = false.obs;

  Future<void> register(String nama, String email, String password) async {
    if (nama.isEmpty || email.isEmpty || password.length < 6) {
      Get.snackbar('Oops', 'Isi semua data, password minimal 6 karakter');
      return;
    }
    try {
      isLoading.value = true;
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      await _db.collection('users').doc(cred.user!.uid).set({
        'nama': nama,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
      });
      Get.offAllNamed('/home');
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Gagal daftar', e.message ?? e.code);
    } catch (e) {
      Get.snackbar('Error', e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> login(String email, String password) async {
    try {
      isLoading.value = true;
      await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      Get.offAllNamed('/home');
    } on FirebaseAuthException catch (e) {
      Get.snackbar('Gagal login', e.message ?? e.code);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> logout() async {
    await _auth.signOut();
    Get.offAllNamed('/login');
  }
}