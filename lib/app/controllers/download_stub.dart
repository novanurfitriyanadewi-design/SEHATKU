import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:get/get.dart';

Future<void> downloadOrSaveImage(Uint8List bytes, String filename) async {
  try {
    if (!await Gal.hasAccess()) {
      await Gal.requestAccess();
    }
    await Gal.putImageBytes(bytes);
    Get.snackbar('Berhasil', 'Gambar berhasil disimpan ke galeri.');
  } catch (e) {
    debugPrint('SIMPAN GALERI ERROR: $e');
    Get.snackbar('Gagal', 'Tidak dapat menyimpan gambar ke galeri.');
  }
}
