import 'package:get/get.dart';

import '../controllers/notes_controller.dart';

/// Binding untuk halaman `/catatan` ([DaftarCatatanPage]).
class NotesBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<NotesController>(() => NotesController());
  }
}
