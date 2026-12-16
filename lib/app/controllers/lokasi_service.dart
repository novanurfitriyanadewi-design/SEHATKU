import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class LokasiService {
  /// null = izin OK, selain itu = pesan error untuk ditampilkan ke user.
  static Future<String?> cekIzin() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return 'GPS mati. Aktifkan lokasi dulu.';
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      return 'Izin lokasi ditolak. Izinkan agar rute olahragamu bisa direkam.';
    }
    if (izin == LocationPermission.deniedForever) {
      return 'Izin lokasi ditolak permanen. Aktifkan lewat Pengaturan aplikasi.';
    }
    return null;
  }

  static Stream<Position> streamPosisi() => Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    ),
  );

  /// Reverse geocoding: koordinat -> alamat terbaca (OpenStreetMap Nominatim).
  static Future<String> alamat(double lat, double lng) async {
    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
        'format': 'jsonv2',
        'lat': '$lat',
        'lon': '$lng',
        'zoom': '18',
        'addressdetails': '1',
        'accept-language': 'id',
      });

      final res = await http
          .get(uri, headers: kIsWeb ? null : {'User-Agent': 'SehatKu/1.0'})
          .timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return 'Alamat tidak ditemukan';

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final a = (data['address'] as Map<String, dynamic>?) ?? {};

      final bagian = <String>[
        a['road'],
        a['suburb'] ?? a['village'] ?? a['neighbourhood'],
        a['city'] ?? a['town'] ?? a['county'],
      ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();

      if (bagian.isNotEmpty) return bagian.join(', ');
      return (data['display_name'] as String?) ?? 'Alamat tidak ditemukan';
    } catch (_) {
      return 'Alamat tidak ditemukan';
    }
  }
}