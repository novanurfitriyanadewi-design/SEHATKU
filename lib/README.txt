SEHATKU - folder lib Flutter + GetX

CARA MEMASANG:
1. Ekstrak folder lib dari ZIP ini.
2. Cadangkan folder lib proyek lama.
3. Salin folder lib hasil ekstrak ke root proyek Flutter (sejajar dengan pubspec.yaml).
4. Buka pubspec.yaml dan tambahkan dependencies:
   get: ^4.7.2
   get_storage: ^2.1.1
5. Jalankan:
   flutter pub get
   flutter run

STRUKTUR:
lib/
  main.dart
  app/
    controllers/theme_controller.dart
    routes/app_pages.dart
    routes/app_routes.dart
    theme/app_colors.dart
    views/welcome_view.dart
    views/home_view.dart
    views/list_item_view.dart
    views/detail_view.dart
    views/settings_view.dart

CATATAN:
- Kode ini adalah fondasi UI dan interaksi awal.
- Data aktivitas di Detail masih disimpan sementara di memori halaman, belum permanen.
- Booking konsultasi hanya contoh pencatatan lokal, belum terhubung ke penyedia layanan.
- Pengaturan target dan notifikasi masih berupa rancangan UI.
- Tidak ada login/registrasi.
