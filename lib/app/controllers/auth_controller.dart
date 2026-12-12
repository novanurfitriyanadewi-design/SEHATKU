import 'dart:async';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../routes/app_routes.dart';
import '../services/api_service.dart';

/// Controller autentikasi berbasis GetX dengan REST API + JWT + FlutterSecureStorage.
class AuthController extends GetxController {
  final ApiService apiService;

  AuthController({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  final isLoading = false.obs;
  final isLoggedIn = false.obs;
  final token = RxnString();
  final userName = RxnString();
  final userEmail = RxnString();

  /// Membaca JWT terenkripsi dari [FlutterSecureStorage] saat aplikasi dimulai.
  Future<void> loadToken() async {
    final savedToken = await apiService.readToken();
    if (savedToken != null && savedToken.isNotEmpty) {
      token.value = savedToken;
      isLoggedIn.value = true;
      final profile = await apiService.readUserProfile();
      userName.value = profile.name;
      userEmail.value = profile.email;
    } else {
      token.value = null;
      isLoggedIn.value = false;
      userName.value = null;
      userEmail.value = null;
    }
  }

  /// Login ke REST API, simpan JWT terenkripsi, lalu arahkan ke halaman tujuan.
  Future<bool> login(
    String email,
    String password, {
    String? redirectTo,
  }) async {
    try {
      isLoading.value = true;
      final res = await apiService.login(
        email: email.trim(),
        password: password,
      );

      final jwt = res.token!;
      await apiService.saveToken(jwt);
      await apiService.saveUserProfile(
        name: res.name,
        email: res.email ?? email.trim(),
      );

      token.value = jwt;
      isLoggedIn.value = true;
      userName.value = res.name;
      userEmail.value = res.email ?? email.trim();

      final target = (redirectTo != null &&
              redirectTo.isNotEmpty &&
              redirectTo != AppRoutes.login &&
              redirectTo != AppRoutes.register)
          ? redirectTo
          : AppRoutes.catatan;

      Get.offAllNamed(target);
      return true;
    } on ApiException catch (e) {
      _notify('Gagal Login', e.message);
      return false;
    } on http.ClientException {
      _notify(
        'Koneksi Gagal',
        'Tidak dapat terhubung ke server REST API. Periksa koneksi atau baseUrl.',
      );
      return false;
    } on TimeoutException {
      _notify('Timeout', 'Server tidak merespons tepat waktu.');
      return false;
    } catch (e) {
      _notify('Error', e.toString());
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Register ke REST API. Jika server langsung mengembalikan JWT, langsung masuk.
  Future<bool> register(String nama, String email, String password) async {
    try {
      isLoading.value = true;
      final res = await apiService.register(
        nama: nama.trim(),
        email: email.trim(),
        password: password,
      );

      if (res.token != null && res.token!.isNotEmpty) {
        await apiService.saveToken(res.token!);
        await apiService.saveUserProfile(
          name: res.name ?? nama.trim(),
          email: res.email ?? email.trim(),
        );
        token.value = res.token;
        isLoggedIn.value = true;
        userName.value = res.name ?? nama.trim();
        userEmail.value = res.email ?? email.trim();
        Get.offAllNamed(AppRoutes.catatan);
      } else {
        _notify(
          'Registrasi Berhasil',
          res.message ?? 'Akun berhasil dibuat. Silakan masuk.',
        );
        Get.offNamed(AppRoutes.login);
      }
      return true;
    } on ApiException catch (e) {
      _notify('Gagal Daftar', e.message);
      return false;
    } on http.ClientException {
      _notify(
        'Koneksi Gagal',
        'Tidak dapat terhubung ke server REST API. Periksa koneksi atau baseUrl.',
      );
      return false;
    } on TimeoutException {
      _notify('Timeout', 'Server tidak merespons tepat waktu.');
      return false;
    } catch (e) {
      _notify('Error', e.toString());
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  /// Menghapus token JWT terenkripsi dan kembali ke halaman login.
  Future<void> logout() async {
    await apiService.clearSession();
    token.value = null;
    isLoggedIn.value = false;
    userName.value = null;
    userEmail.value = null;
    Get.offAllNamed(AppRoutes.login);
  }

  void _notify(String title, String message) {
    if (Get.testMode && Get.context == null) return;
    if (Get.context != null) {
      Get.snackbar(title, message);
    }
  }
}
