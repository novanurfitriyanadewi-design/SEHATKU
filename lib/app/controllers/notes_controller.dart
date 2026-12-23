import 'dart:async';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../controllers/auth_controller.dart';
import '../services/api_service.dart';
import '../services/database_helper.dart';

/// Controller halaman `/catatan` yang mengelola catatan REST API (JWT)
/// sekaligus catatan lokal SQLite melalui [DatabaseHelper].
class NotesController extends GetxController {
  final ApiService apiService;
  final DatabaseHelper databaseHelper;

  NotesController({
    ApiService? apiService,
    DatabaseHelper? databaseHelper,
  })  : apiService = apiService ?? Get.find<AuthController>().apiService,
        databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final notes = <NoteItem>[].obs;
  final daftarCatatan = <Map<String, dynamic>>[].obs;
  final isLoading = false.obs;
  final isLocalLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = RxnString();
  final localError = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchNotes();
    muatCatatan();
  }

  // ------------------------------------------------------------------
  // Catatan Lokal (SQLite / DatabaseHelper)
  // ------------------------------------------------------------------

  Future<void> muatCatatan() async {
    try {
      isLocalLoading.value = true;
      localError.value = null;
      final rows = await databaseHelper.queryCatatan();
      daftarCatatan.assignAll(rows);
    } catch (e) {
      localError.value = 'Gagal memuat catatan lokal: $e';
    } finally {
      isLocalLoading.value = false;
    }
  }

  Future<bool> tambahCatatan(String judul, String isi) async {
    final cleanJudul = judul.trim();
    final cleanIsi = isi.trim();
    if (cleanJudul.isEmpty || cleanIsi.isEmpty) {
      _notify('Input Tidak Lengkap', 'Judul dan isi catatan wajib diisi.');
      return false;
    }

    try {
      isSubmitting.value = true;
      await databaseHelper.insertCatatan(
        judul: cleanJudul,
        isi: cleanIsi,
        dibuatPada: DateTime.now().toIso8601String(),
      );
      await muatCatatan();
      return true;
    } catch (e) {
      _notify('Gagal Menyimpan', 'Tidak dapat menyimpan catatan lokal: $e');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<bool> hapusCatatan(int id) async {
    try {
      await databaseHelper.deleteCatatan(id);
      await muatCatatan();
      return true;
    } catch (e) {
      _notify('Gagal Menghapus', 'Tidak dapat menghapus catatan lokal: $e');
      return false;
    }
  }

  Future<void> fetchNotes() async {
    try {
      isLoading.value = true;
      errorMessage.value = null;
      final items = await apiService.getCatatan();
      notes.assignAll(items);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await Get.find<AuthController>().logout();
        return;
      }
      errorMessage.value = e.message;
    } on http.ClientException {
      errorMessage.value =
          'Tidak dapat terhubung ke server REST API. Pastikan baseUrl sudah sesuai.';
    } on TimeoutException {
      errorMessage.value = 'Permintaan ke server melebihi batas waktu.';
    } catch (e) {
      errorMessage.value = e.toString();
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> addNote({
    required String title,
    required String content,
  }) async {
    try {
      isSubmitting.value = true;
      final created = await apiService.createCatatan(
        title: title.trim(),
        content: content.trim(),
      );
      notes.insert(0, created);
      return true;
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await Get.find<AuthController>().logout();
        return false;
      }
      _notify('Gagal Menambah Catatan', e.message);
      return false;
    } on http.ClientException {
      _notify(
        'Koneksi Gagal',
        'Tidak dapat terhubung ke server REST API.',
      );
      return false;
    } on TimeoutException {
      _notify('Timeout', 'Server tidak merespons tepat waktu.');
      return false;
    } catch (e) {
      _notify('Error', e.toString());
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  Future<void> deleteNote(String id) async {
    try {
      await apiService.deleteCatatan(id);
      notes.removeWhere((item) => item.id == id);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await Get.find<AuthController>().logout();
        return;
      }
      _notify('Gagal Menghapus', e.message);
    } catch (e) {
      _notify('Error', e.toString());
    }
  }

  void _notify(String title, String message) {
    if (Get.testMode && Get.context == null) return;
    if (Get.context != null) {
      Get.snackbar(title, message);
    }
  }
}
