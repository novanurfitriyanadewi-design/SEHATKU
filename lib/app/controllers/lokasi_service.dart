import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:geocoding/geocoding.dart' as gc;
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import 'izin_service.dart';

/// Service GPS (geolocator) dan konversi koordinat <-> alamat (geocoding).
class LokasiService {
  LokasiService._();

  /// null = izin OK, selain itu = pesan error untuk ditampilkan ke user.
  static Future<String?> cekIzin() async {
    final res = await cekIzinDetail();
    return res.ok ? null : res.pesan;
  }

  static Future<IzinResult> cekIzinDetail() => IzinService.cekLokasi();

  static Future<Position> posisiSekarang() => Geolocator.getCurrentPosition();

  static Stream<Position> streamPosisi() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 3,
        ),
      );

  static double hitungJarakKm(
    double startLat,
    double startLng,
    double endLat,
    double endLng,
  ) {
    return Geolocator.distanceBetween(startLat, startLng, endLat, endLng) /
        1000.0;
  }

  /// Reverse geocoding: koordinat (lat, lng) -> alamat terbaca.
  /// Menggunakan package `geocoding` di mobile, dengan fallback Nominatim untuk web/offline-native.
  static Future<String> alamat(double lat, double lng) async {
    if (!kIsWeb) {
      try {
        final placemarks = await gc.placemarkFromCoordinates(lat, lng);
        if (placemarks.isNotEmpty) {
          final p = placemarks.first;
          final bagian = <String>[
            p.street ?? '',
            p.subLocality ?? '',
            p.locality ?? '',
            p.subAdministrativeArea ?? '',
          ].where((e) => e.trim().isNotEmpty).toSet().toList();
          if (bagian.isNotEmpty) return bagian.join(', ');
        }
      } catch (_) {
        // Fallback ke Nominatim jika geocoder perangkat gagal.
      }
    }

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

  /// Forward geocoding: alamat teks -> koordinat (latitude, longitude).
  /// Menggunakan package `geocoding` di mobile, dengan fallback Nominatim untuk web.
  static Future<({double lat, double lng})?> koordinatDariAlamat(
    String query,
  ) async {
    final bersih = query.trim();
    if (bersih.isEmpty) return null;

    if (!kIsWeb) {
      try {
        final locations = await gc.locationFromAddress(bersih);
        if (locations.isNotEmpty) {
          final loc = locations.first;
          return (lat: loc.latitude, lng: loc.longitude);
        }
      } catch (_) {
        // Fallback ke Nominatim jika geocoder perangkat gagal.
      }
    }

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'format': 'jsonv2',
        'q': bersih,
        'limit': '1',
        'accept-language': 'id',
      });

      final res = await http
          .get(uri, headers: kIsWeb ? null : {'User-Agent': 'SehatKu/1.0'})
          .timeout(const Duration(seconds: 8));

      if (res.statusCode != 200) return null;
      final list = jsonDecode(res.body);
      if (list is! List || list.isEmpty) return null;
      final first = list.first as Map<String, dynamic>;
      final lat = double.tryParse(first['lat']?.toString() ?? '');
      final lng = double.tryParse(first['lon']?.toString() ?? '');
      if (lat == null || lng == null) return null;
      return (lat: lat, lng: lng);
    } catch (_) {
      return null;
    }
  }
}
