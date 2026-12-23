import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:web/web.dart' as web;

Future<void> downloadOrSaveImage(Uint8List bytes, String filename) async {
  try {
    final base64String = base64Encode(bytes);
    final dataUri = 'data:image/png;base64,$base64String';
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement
      ..href = dataUri
      ..download = filename;
    web.document.body?.appendChild(anchor);
    anchor.click();
    web.document.body?.removeChild(anchor);
    Get.snackbar('Berhasil', 'Gambar berhasil diunduh.');
  } catch (e) {
    debugPrint('WEB DOWNLOAD ERROR: $e');
    Get.snackbar('Gagal', 'Tidak dapat mengunduh gambar.');
  }
}
