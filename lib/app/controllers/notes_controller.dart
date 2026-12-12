import 'dart:async';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../controllers/auth_controller.dart';
import '../services/api_service.dart';

/// Controller halaman `/catatan` yang mengambil dan menyimpan data ke REST API
/// dengan menyertakan JWT pada header `Authorization: Bearer <token>`.
class NotesController extends GetxController {
  final ApiService apiService;

  NotesController({ApiService? apiService})
      : apiService = apiService ?? Get.find<AuthController>().apiService;

  final notes = <NoteItem>[].obs;
  final isLoading = false.obs;
  final isSubmitting = false.obs;
  final errorMessage = RxnString();

  @override
  void onInit() {
    super.onInit();
    fetchNotes();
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
