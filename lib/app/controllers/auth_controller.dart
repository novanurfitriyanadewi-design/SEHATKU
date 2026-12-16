import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../routes/app_routes.dart';
import '../services/api_service.dart';

/// Controller autentikasi GetX berbasis Firebase Auth + Firestore + REST ApiService.
/// Role (user / dokter / admin) dibaca dari koleksi `users/{uid}`.
class AuthController extends GetxController {
  final ApiService apiService;

  AuthController({ApiService? apiService})
      : apiService = apiService ?? ApiService();

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  final isLoading = false.obs;
  final isLoggedIn = false.obs;
  final token = RxnString();
  final userName = RxnString();
  final userEmail = RxnString();
  final userUsia = RxnInt();

  /// 'user' | 'dokter' | 'admin'
  final role = ''.obs;

  /// 'active' | 'pending' | 'rejected'
  final status = ''.obs;

  // ------------------------------------------------------------------
  // Sesi
  // ------------------------------------------------------------------

  /// Dipanggil saat aplikasi dimulai.
  /// Memulihkan sesi Firebase + JWT role supaya middleware bisa bekerja.
  Future<void> loadToken() async {
    debugPrint('DEBUG AuthController: Loading session/token...');
    final savedToken = await apiService.readToken();
    if (savedToken != null && savedToken.isNotEmpty) {
      token.value = savedToken;
      isLoggedIn.value = true;
      final profile = await apiService.readUserProfile();
      userName.value = profile.name;
      userEmail.value = profile.email;
      debugPrint('DEBUG AuthController: Loaded session from ApiService (Token: $savedToken)');
      return;
    }

    if (Firebase.apps.isNotEmpty) {
      try {
        final user = _auth.currentUser;
        if (user == null) {
          debugPrint('DEBUG AuthController: No current Firebase user found.');
          _clearState();
          return;
        }
        debugPrint('DEBUG AuthController: Found active Firebase user: ${user.uid} (${user.email})');
        final ok = await _loadProfile(user.uid);
        if (!ok) {
          debugPrint('DEBUG AuthController: Profile load failed. Signing out currentUser.');
          await _auth.signOut();
          _clearState();
        }
      } catch (e) {
        debugPrint('DEBUG AuthController: Error in loadToken: $e');
        if (token.value == null) {
          _clearState();
        }
      }
    } else {
      _clearState();
    }
  }

  /// Halaman tujuan sesuai role & status (untuk splash / auto-login).
  String get homeRoute {
    debugPrint('DEBUG AuthController: Calculating homeRoute for role="${role.value}", status="${status.value}"');
    switch (role.value) {
      case 'admin':
        return AppRoutes.adminHome;
      case 'dokter':
        if (status.value == 'active') {
          return AppRoutes.dokterHome;
        } else if (status.value == 'pending') {
          return AppRoutes.dokterPending;
        } else {
          return AppRoutes.login;
        }
      case 'user':
        return AppRoutes.userHome;
      default:
        return AppRoutes.userHome;
    }
  }

  // ------------------------------------------------------------------
  // Login
  // ------------------------------------------------------------------

  Future<bool> login(
    String email,
    String password, {
    String? redirectTo,
  }) async {
    try {
      isLoading.value = true;
      debugPrint('DEBUG AuthController: Starting login for email: "$email"');

      // 1. Utama: Login via Firebase Authentication
      if (Firebase.apps.isNotEmpty) {
        try {
          debugPrint('DEBUG AuthController: Calling FirebaseAuth.signInWithEmailAndPassword...');
          final cred = await _auth.signInWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
          final uid = cred.user!.uid;
          final authEmail = cred.user!.email;
          debugPrint('DEBUG AuthController: FirebaseAuth success! UID: $uid, Auth Email: $authEmail');

          // Ambil profil dari Firestore collection users berdasarkan UID
          final ok = await _loadProfile(uid);
          if (!ok) {
            debugPrint('DEBUG AuthController: Document users/$uid not found or error loading Firestore profile.');
            await _auth.signOut();
            _clearState();
            _notify('Gagal Login', 'Data dokumen pengguna dengan UID ($uid) tidak ditemukan di database Firestore.');
            return false;
          }

          debugPrint('DEBUG AuthController: Profile loaded successfully.');
          debugPrint('DEBUG AuthController: Evaluated -> Role: "${role.value}", Status: "${status.value}"');

          // Penanganan Dokter yang ditolak
          if (role.value == 'dokter' && status.value == 'rejected') {
            debugPrint('DEBUG AuthController: Dokter status is "rejected". Blocking login.');
            await _auth.signOut();
            _clearState();
            _notify('Pendaftaran Ditolak', 'Pendaftaran dokter Anda telah ditolak oleh Admin.');
            return false;
          }

          // Tentukan halaman tujuan berdasarkan role dan status
          final canRedirect = role.value == 'user' &&
              redirectTo != null &&
              redirectTo.isNotEmpty &&
              redirectTo != AppRoutes.login &&
              redirectTo != AppRoutes.register;

          final targetRoute = canRedirect ? redirectTo : homeRoute;
          debugPrint('DEBUG AuthController: Firebase login success. Redirecting via Get.offAllNamed("$targetRoute")');

          Get.offAllNamed(targetRoute);
          return true;
        } on FirebaseAuthException catch (e) {
          debugPrint('DEBUG AuthController: FirebaseAuthException during login [${e.code}]: ${e.message}');
          _notify('Gagal Login', _authMessage(e));
          return false;
        } on FirebaseException catch (e) {
          debugPrint('DEBUG AuthController: FirebaseException during login [${e.code}]: ${e.message}');
          _notify('Gagal Akses Firestore', 'Kode: ${e.code}\nPesan: ${e.message}');
          return false;
        } catch (e, stack) {
          debugPrint('DEBUG AuthController: Unexpected error in Firebase login: $e');
          debugPrint('DEBUG AuthController: Stacktrace: $stack');
          _notify('Error', e.toString());
          return false;
        }
      }

      // Fallback: Login via REST ApiService (jika Firebase tidak aktif / unit test)
      try {
        final res = await apiService.login(
          email: email.trim(),
          password: password,
        );
        if (res.token != null) {
          await apiService.saveToken(res.token!);
          await apiService.saveUserProfile(
            name: res.name,
            email: res.email ?? email,
          );
          token.value = res.token;
          isLoggedIn.value = true;
          userName.value = res.name;
          userEmail.value = res.email ?? email;
          role.value = 'user';
          status.value = 'active';
          debugPrint('DEBUG AuthController: ApiService fallback login success. Redirecting to ${AppRoutes.userHome}');
          Get.offAllNamed(AppRoutes.userHome);
          return true;
        }
      } catch (e) {
        debugPrint('DEBUG AuthController: ApiService fallback failed: $e');
      }

      _notify('Gagal Login', 'Email atau kata sandi salah.');
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  // ------------------------------------------------------------------
  // Register
  // ------------------------------------------------------------------

  /// Register PENGGUNA -> role: user, status: active
  Future<bool> register(
    String nama,
    String email,
    String password, {
    int? usia,
  }) async {
    try {
      isLoading.value = true;
      debugPrint('DEBUG AuthController: Registering user: $email');

      // 1. Register REST API
      try {
        final res = await apiService.register(
          nama: nama.trim(),
          email: email.trim(),
          password: password,
        );
        if (res.token != null) {
          await apiService.saveToken(res.token!);
        }
        await apiService.saveUserProfile(name: nama, email: email);
        token.value = res.token ?? 'user_token';
        isLoggedIn.value = true;
        userName.value = nama.trim();
        userEmail.value = email.trim();
        userUsia.value = usia;
      } catch (_) {}

      // 2. Register Firebase Auth & Firestore
      if (Firebase.apps.isNotEmpty) {
        try {
          final cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

          debugPrint('DEBUG AuthController: Created Firebase Auth user: ${cred.user!.uid}');

          await _db.collection('users').doc(cred.user!.uid).set({
            'nama': nama.trim(),
            'email': email.trim(),
            'usia': usia,
            'role': 'user',
            'status': 'active',
            'createdAt': FieldValue.serverTimestamp(),
          });

          debugPrint('DEBUG AuthController: Created Firestore document users/${cred.user!.uid}');

          await _loadProfile(cred.user!.uid);
        } catch (e) {
          debugPrint('DEBUG AuthController: Error in Firebase user registration: $e');
          if (!isLoggedIn.value) {
            if (e is FirebaseAuthException) {
              _notify('Gagal Daftar', _authMessage(e));
            } else {
              _notify('Error', e.toString());
            }
            return false;
          }
        }
      }

      Get.offAllNamed(homeRoute);
      return true;
    } finally {
      isLoading.value = false;
    }
  }

  /// Register DOKTER -> role: dokter, status: pending
  Future<bool> registerDokter({
    required String nama,
    required String email,
    required String password,
    required String spesialis,
    required String nomorStr,
    required String tempatPraktik,
    String? fotoUrl,
    String? dokumenStrUrl,
    double? lokasiLat,
    double? lokasiLng,
  }) async {
    try {
      isLoading.value = true;
      debugPrint('DEBUG AuthController: Registering dokter: $email');

      try {
        final res = await apiService.register(
          nama: nama.trim(),
          email: email.trim(),
          password: password,
        );
        if (res.token != null) {
          await apiService.saveToken(res.token!);
        }
        await apiService.saveUserProfile(name: nama, email: email);
        token.value = res.token ?? 'dokter_token';
        isLoggedIn.value = true;
        userName.value = nama.trim();
        userEmail.value = email.trim();
      } catch (_) {}

      if (Firebase.apps.isNotEmpty) {
        try {
          final cred = await _auth.createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );

          debugPrint('DEBUG AuthController: Created Firebase Auth dokter: ${cred.user!.uid}');

          await _db.collection('users').doc(cred.user!.uid).set({
            'nama': nama.trim(),
            'email': email.trim(),
            'role': 'dokter',
            'status': 'pending',
            'spesialis': spesialis,
            'nomorStr': nomorStr,
            'tempatPraktik': tempatPraktik,
            if (fotoUrl != null && fotoUrl.isNotEmpty) 'fotoUrl': fotoUrl,
            if (dokumenStrUrl != null && dokumenStrUrl.isNotEmpty)
              'dokumenStrUrl': dokumenStrUrl,
            if (lokasiLat != null && lokasiLng != null) ...{
              'lokasiLat': lokasiLat,
              'lokasiLng': lokasiLng,
            },
            'createdAt': FieldValue.serverTimestamp(),
          });

          debugPrint('DEBUG AuthController: Created Firestore document users/${cred.user!.uid}');

          await _loadProfile(cred.user!.uid);
        } catch (e) {
          debugPrint('DEBUG AuthController: Error in Firebase dokter registration: $e');
          if (!isLoggedIn.value) {
            if (e is FirebaseAuthException) {
              _notify('Gagal Daftar', _authMessage(e));
            } else {
              _notify('Error', e.toString());
            }
            return false;
          }
        }
      }

      Get.offAllNamed(homeRoute);
      return true;
    } finally {
      isLoading.value = false;
    }
  }

  // ------------------------------------------------------------------
  // Dokter: Cek ACC
  // ------------------------------------------------------------------

  Future<void> checkDokterStatus() async {
    if (Firebase.apps.isEmpty) {
      _notify('Masih Menunggu', 'Admin belum menyetujui akunmu.');
      return;
    }

    try {
      final user = _auth.currentUser;
      if (user == null) return;
      isLoading.value = true;
      debugPrint('DEBUG AuthController: Re-checking dokter status for UID ${user.uid}');
      await _loadProfile(user.uid);

      if (status.value == 'active') {
        debugPrint('DEBUG AuthController: Dokter is now active. Navigating to DokterHome.');
        Get.offAllNamed(AppRoutes.dokterHome);
      } else if (status.value == 'rejected') {
        debugPrint('DEBUG AuthController: Dokter status is rejected.');
        _notify(
          'Pendaftaran Ditolak',
          'Hubungi admin Sehatku untuk informasi lebih lanjut.',
        );
      } else {
        debugPrint('DEBUG AuthController: Dokter status is still pending.');
        _notify('Masih Menunggu', 'Admin belum menyetujui akunmu.');
      }
    } catch (e) {
      debugPrint('DEBUG AuthController: Error checking dokter status: $e');
      _notify('Masih Menunggu', 'Admin belum menyetujui akunmu.');
    } finally {
      isLoading.value = false;
    }
  }

  // ------------------------------------------------------------------
  // Logout
  // ------------------------------------------------------------------

  Future<void> logout() async {
    debugPrint('DEBUG AuthController: Logging out user...');
    await apiService.clearSession();
    if (Firebase.apps.isNotEmpty) {
      try {
        await _auth.signOut();
      } catch (e) {
        debugPrint('DEBUG AuthController: Error during signOut: $e');
      }
    }
    _clearState();
    Get.offAllNamed(AppRoutes.login);
  }

  // ------------------------------------------------------------------
  // Helper
  // ------------------------------------------------------------------

  Future<bool> _loadProfile(String uid) async {
    if (Firebase.apps.isEmpty) return false;
    try {
      debugPrint('DEBUG AuthController: Fetching Firestore doc users/$uid ...');
      final doc = await _db.collection('users').doc(uid).get();
      if (!doc.exists) {
        debugPrint('DEBUG AuthController: Firestore doc users/$uid DOES NOT EXIST!');
        return false;
      }

      final data = doc.data();
      if (data == null) {
        debugPrint('DEBUG AuthController: Firestore doc users/$uid data is null!');
        return false;
      }

      debugPrint('DEBUG AuthController: Raw Firestore data for $uid: $data');

      token.value = uid;
      isLoggedIn.value = true;
      userName.value = data['nama']?.toString();
      userEmail.value = data['email']?.toString();
      role.value = (data['role']?.toString()) ?? 'user';
      status.value = (data['status']?.toString()) ?? 'active';
      userUsia.value = (data['usia'] as num?)?.toInt();

      debugPrint(
        'DEBUG AuthController: Loaded profile -> UID: $uid, Name: "${userName.value}", Email: "${userEmail.value}", Role: "${role.value}", Status: "${status.value}", Usia: "${userUsia.value}"',
      );
      return true;
    } on FirebaseException catch (e) {
      debugPrint('DEBUG AuthController: FirebaseException in _loadProfile ($uid) -> Code: ${e.code}, Message: ${e.message}');
      return false;
    } catch (e, stack) {
      debugPrint('DEBUG AuthController: Unexpected error in _loadProfile ($uid) -> $e');
      debugPrint('DEBUG AuthController: Stacktrace: $stack');
      return false;
    }
  }

  void _clearState() {
    debugPrint('DEBUG AuthController: Clearing authentication state.');
    token.value = null;
    isLoggedIn.value = false;
    userName.value = null;
    userEmail.value = null;
    userUsia.value = null;
    role.value = '';
    status.value = '';
  }

  String _authMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Email atau kata sandi salah.';
      case 'email-already-in-use':
        return 'Email sudah terdaftar.';
      case 'weak-password':
        return 'Kata sandi terlalu lemah (minimal 6 karakter).';
      case 'invalid-email':
        return 'Format email tidak valid.';
      case 'network-request-failed':
        return 'Tidak ada koneksi internet.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan. Coba lagi nanti.';
      default:
        return e.message ?? e.code;
    }
  }

  void _notify(String title, String message) {
    debugPrint('DEBUG AuthController: Notification -> [$title] $message');
    if (Get.testMode && Get.context == null) return;
    if (Get.context != null) {
      Get.snackbar(title, message);
    }
  }
}
