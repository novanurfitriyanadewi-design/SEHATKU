import 'package:get/get.dart';

/// Validator bersama untuk form Login, Register, dan Catatan.
class FormValidators {
  static String? validateName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Nama wajib diisi';
    }
    if (text.length < 2) {
      return 'Nama minimal 2 karakter';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!GetUtils.isEmail(text)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Password wajib diisi';
    }
    if (text.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final text = value ?? '';
    if (text.isEmpty) {
      return 'Konfirmasi password wajib diisi';
    }
    if (text != password) {
      return 'Konfirmasi password tidak cocok';
    }
    return null;
  }

  static String? validateRequired(String? value, String fieldLabel) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldLabel wajib diisi';
    }
    return null;
  }
}
