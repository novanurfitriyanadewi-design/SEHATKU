import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart' as ph;

import 'web_camera.dart';

/// Hasil pengecekan izin perangkat.
class IzinResult {
  final bool ok;
  final String? pesan;
  final bool permanen;

  const IzinResult._({required this.ok, this.pesan, this.permanen = false});

  const IzinResult.diizinkan() : this._(ok: true);

  const IzinResult.ditolak(String pesan, {bool permanen = false})
      : this._(ok: false, pesan: pesan, permanen: permanen);
}

/// Hasil pemilihan gambar yang aman dipakai di Mobile maupun Web (Edge).
class PickedMedia {
  final Uint8List bytes;
  final String path;
  final String name;

  const PickedMedia({
    required this.bytes,
    required this.path,
    required this.name,
  });

  /// Mengubah bytes menjadi data URI ringkas untuk disimpan/ditampilkan.
  String toDataUri() => 'data:image/jpeg;base64,${base64Encode(bytes)}';
}

/// Service terpusat untuk memeriksa & meminta izin (permission_handler).
class IzinService {
  IzinService._();

  static Future<IzinResult> cekLokasi() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const IzinResult.ditolak('GPS mati. Aktifkan lokasi terlebih dahulu.');
    }

    if (kIsWeb) {
      var izin = await Geolocator.checkPermission();
      if (izin == LocationPermission.denied) {
        izin = await Geolocator.requestPermission();
      }
      if (izin == LocationPermission.denied) {
        return const IzinResult.ditolak(
          'Izin lokasi ditolak. Izinkan akses lokasi di browser.',
        );
      }
      if (izin == LocationPermission.deniedForever) {
        return const IzinResult.ditolak(
          'Izin lokasi diblokir browser. Aktifkan lewat pengaturan situs.',
          permanen: true,
        );
      }
      return const IzinResult.diizinkan();
    }

    var status = await ph.Permission.locationWhenInUse.status;
    if (status.isDenied) {
      status = await ph.Permission.locationWhenInUse.request();
    }
    if (status.isGranted || status.isLimited) {
      return const IzinResult.diizinkan();
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return const IzinResult.ditolak(
        'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi.',
        permanen: true,
      );
    }
    return const IzinResult.ditolak(
      'Izin lokasi ditolak. Izinkan akses lokasi agar fitur ini berjalan.',
    );
  }

  static Future<IzinResult> cekKamera() async {
    if (kIsWeb) return const IzinResult.diizinkan();

    var status = await ph.Permission.camera.status;
    if (status.isDenied) {
      status = await ph.Permission.camera.request();
    }
    if (status.isGranted || status.isLimited) {
      return const IzinResult.diizinkan();
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return const IzinResult.ditolak(
        'Izin kamera ditolak permanen. Aktifkan lewat Pengaturan aplikasi.',
        permanen: true,
      );
    }
    return const IzinResult.ditolak('Izin kamera dibutuhkan untuk mengambil foto.');
  }

  static Future<IzinResult> cekMikrofon() async {
    if (kIsWeb) return const IzinResult.diizinkan();

    var status = await ph.Permission.microphone.status;
    if (status.isDenied) {
      status = await ph.Permission.microphone.request();
    }
    if (status.isGranted || status.isLimited) {
      return const IzinResult.diizinkan();
    }
    if (status.isPermanentlyDenied || status.isRestricted) {
      return const IzinResult.ditolak(
        'Izin mikrofon ditolak permanen. Aktifkan lewat Pengaturan aplikasi.',
        permanen: true,
      );
    }
    return const IzinResult.ditolak(
      'Izin mikrofon dibutuhkan untuk panggilan video/suara.',
    );
  }

  static Future<IzinResult> cekGaleri() async {
    if (kIsWeb) return const IzinResult.diizinkan();

    var status = await ph.Permission.photos.status;
    if (status.isDenied) {
      status = await ph.Permission.photos.request();
    }
    if (status.isGranted || status.isLimited) {
      return const IzinResult.diizinkan();
    }

    // Fallback Android SDK <= 32 yang memakai permission storage.
    var storage = await ph.Permission.storage.status;
    if (storage.isDenied) {
      storage = await ph.Permission.storage.request();
    }
    if (storage.isGranted || storage.isLimited) {
      return const IzinResult.diizinkan();
    }

    final permanen = status.isPermanentlyDenied ||
        status.isRestricted ||
        storage.isPermanentlyDenied;
    if (permanen) {
      return const IzinResult.ditolak(
        'Izin galeri ditolak permanen. Aktifkan lewat Pengaturan aplikasi.',
        permanen: true,
      );
    }
    return const IzinResult.ditolak('Izin galeri dibutuhkan untuk memilih foto.');
  }

  static Future<bool> bukaPengaturan() async {
    if (kIsWeb) return false;
    return ph.openAppSettings();
  }

  static void tampilkanErrorIzin(String judul, IzinResult res) {
    final pesan = res.pesan ?? 'Izin akses ditolak.';
    if (Get.context == null) return;
    Get.snackbar(
      judul,
      pesan,
      snackPosition: SnackPosition.BOTTOM,
      mainButton: res.permanen && !kIsWeb
          ? TextButton(
              onPressed: bukaPengaturan,
              child: const Text('Pengaturan'),
            )
          : null,
    );
  }
}

/// Helper bersama untuk memilih gambar via kamera atau galeri (image_picker).
class MediaService {
  MediaService._();

  static final ImagePicker _picker = ImagePicker();

  static Future<PickedMedia?> ambilGambar(
    ImageSource source, {
    BuildContext? context,
    int imageQuality = 75,
    double? maxWidth = 800,
  }) async {
    if (kIsWeb && source == ImageSource.camera) {
      final ctx = context ?? Get.context;
      if (ctx == null) return null;
      final bytes = await ambilFotoKameraWeb(
        ctx,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
      );
      if (bytes == null) return null;
      return PickedMedia(
        bytes: bytes,
        path: 'camera_${DateTime.now().millisecondsSinceEpoch}.jpg',
        name: 'camera.jpg',
      );
    }

    final izin = source == ImageSource.camera
        ? await IzinService.cekKamera()
        : await IzinService.cekGaleri();

    if (!izin.ok) {
      IzinService.tampilkanErrorIzin('Izin Diperlukan', izin);
      return null;
    }

    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: imageQuality,
        maxWidth: maxWidth,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      return PickedMedia(bytes: bytes, path: file.path, name: file.name);
    } catch (_) {
      if (Get.context != null) {
        Get.snackbar(
          'Foto',
          'Tidak bisa mengakses ${source == ImageSource.camera ? 'kamera' : 'galeri'}.',
          snackPosition: SnackPosition.BOTTOM,
        );
      }
      return null;
    }
  }

  /// Menampilkan pilihan sumber gambar (Kamera / Galeri).
  static Future<PickedMedia?> pilihSumberDanAmbil(
    BuildContext context, {
    String judul = 'Pilih Sumber Foto',
    int imageQuality = 75,
    double? maxWidth = 800,
  }) async {
    final src = await showModalBottomSheet<ImageSource>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                judul,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Ambil dari Kamera'),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (src == null || !context.mounted) return null;
    return ambilGambar(
      src,
      context: context,
      imageQuality: imageQuality,
      maxWidth: maxWidth,
    );
  }
}
