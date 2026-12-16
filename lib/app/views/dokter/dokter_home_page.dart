import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'dokter_pasien_page.dart';
import 'package:sehatku/app/widgets/floating_nav_bar.dart';

class DokterHomePage extends StatefulWidget {
  const DokterHomePage({super.key});

  @override
  State<DokterHomePage> createState() => _DokterHomePageState();
}

class _DokterHomePageState extends State<DokterHomePage> {
  static const Color primary = Color(0xFF1765C0);
  static const Color darkBlue = Color(0xFF104B99);
  static const Color bg = Color(0xFFF3F7FC);
  static const Color green = Color(0xFF12864B);
  static const Color border = Color(0xFFE6EDF5);

  final String _collection = 'konsultasi';

  int _selectedIndex = 0;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  TextStyle _text(
      double size, {
        FontWeight weight = FontWeight.normal,
        Color color = const Color(0xFF26364A),
      }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _getName(Map<String, dynamic> data) {
    return (data['pasienNama'] ?? data['namaPasien'] ?? 'Pasien').toString();
  }

  String _getTime(Map<String, dynamic> data) {
    return (data['waktu'] ?? data['jam'] ?? '--:--').toString();
  }

  bool _isNew(String status) {
    return [
      'pending',
      'menunggu',
      'permintaan_baru',
    ].contains(status.toLowerCase());
  }

  Future<void> _updateStatus(
      String id,
      String status,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection(_collection)
          .doc(id)
          .update({'status': status});

      Get.snackbar(
        'Berhasil',
        status == 'terjadwal'
            ? 'Permintaan konsultasi diterima.'
            : status == 'dibatalkan'
            ? 'Permintaan konsultasi ditolak.'
            : 'Konsultasi berhasil dimulai.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat memperbarui konsultasi: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return const Scaffold(
        body: Center(
          child: Text('Silakan login terlebih dahulu.'),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      body: _buildBody(),
      bottomNavigationBar: FloatingNavBar(
        currentIndex: _selectedIndex,
        onTap: (i) => setState(() => _selectedIndex = i),
        items: const [
          NavItem(Icons.home_rounded, 'Beranda'),
          NavItem(Icons.calendar_month_rounded, 'Jadwal'),
          NavItem(Icons.people_alt_rounded, 'Pasien'),
          NavItem(Icons.person_rounded, 'Profil'),
        ],
      ),
    );
  }   // <-- kurung ini yang hilang, tambahkan

  // =========================
  // PILIH HALAMAN BERDASARKAN TAB
  // =========================

  Widget _buildBody() {
    switch (_selectedIndex) {
      case 0:
        return _buildDashboard();
      case 1:
        return const DokterJadwalPage();
      case 2:
        return const DokterPasienPage();
      default:
        return _buildComingSoon();
    }
  }

  // =========================
  // DASHBOARD DOKTER
  // =========================

  Widget _buildDashboard() {
    return SafeArea(
      child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream:
        FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (context, doctorSnapshot) {
          if (doctorSnapshot.hasError) {
            return Center(
              child: Text(
                'Gagal mengambil profil dokter: '
                    '${doctorSnapshot.error}',
                textAlign: TextAlign.center,
              ),
            );
          }

          if (!doctorSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final doctor = doctorSnapshot.data!.data() ?? <String, dynamic>{};

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection(_collection)
                .where('dokterId', isEqualTo: uid)
                .snapshots(),
            builder: (context, consultationSnapshot) {
              if (consultationSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Gagal mengambil data konsultasi:\n'
                          '${consultationSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (!consultationSnapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(),
                );
              }

              final all = consultationSnapshot.data!.docs;

              final requests = all.where((doc) {
                final status = (doc.data()['status'] ?? '').toString();
                return _isNew(status);
              }).toList();

              final scheduled = all.where((doc) {
                return doc.data()['status'] == 'terjadwal';
              }).toList();

              final completed = all.where((doc) {
                return doc.data()['status'] == 'selesai';
              }).toList();

              final upcoming = scheduled.where((doc) {
                final date = _date(doc.data()['tanggal']);

                if (date == null) return true;

                return date.isAfter(
                  DateTime.now().subtract(
                    const Duration(minutes: 1),
                  ),
                );
              }).toList();

              upcoming.sort((a, b) {
                final dateA = _date(a.data()['tanggal']);
                final dateB = _date(b.data()['tanggal']);

                if (dateA == null && dateB == null) return 0;
                if (dateA == null) return 1;
                if (dateB == null) return -1;

                return dateA.compareTo(dateB);
              });

              final next = upcoming.isNotEmpty ? upcoming.first : null;

              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  18,
                  14,
                  18,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(doctor),
                    const SizedBox(height: 22),
                    _buildStatistics(
                      all.length,
                      requests.length,
                      doctor,
                    ),
                    const SizedBox(height: 25),
                    Text(
                      'Konsultasi berikutnya',
                      style: _text(
                        16,
                        weight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (next != null)
                      _buildUpcoming(next)
                    else
                      _emptyCard(
                        'Belum ada konsultasi terjadwal.',
                        Icons.calendar_today_outlined,
                      ),
                    const SizedBox(height: 25),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Permintaan baru',
                          style: _text(
                            16,
                            weight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '${requests.length} permintaan',
                          style: _text(
                            10,
                            color: primary,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (requests.isEmpty)
                      _emptyCard(
                        'Belum ada permintaan konsultasi.',
                        Icons.inbox_outlined,
                      )
                    else
                      ...requests.take(5).map(
                            (doc) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _buildRequest(doc),
                        ),
                      ),
                    const SizedBox(height: 15),
                    _buildWeeklyChart(all),
                    const SizedBox(height: 18),
                    _buildCompletedInfo(completed.length),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // =========================
  // HEADER PROFIL DOKTER
  // =========================

  Widget _buildHeader(Map<String, dynamic> doctor) {
    final name = doctor['nama'] ?? 'Dokter';
    final photo = doctor['fotoUrl']?.toString() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.medical_services,
                  color: primary,
                  size: 17,
                ),
                const SizedBox(width: 7),
                Text(
                  'Halaman Dokter',
                  style: _text(
                    13,
                    weight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFE0F5E9),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.circle,
                    size: 8,
                    color: green,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    'Online',
                    style: _text(
                      10,
                      weight: FontWeight.w600,
                      color: green,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            CircleAvatar(
              radius: 27,
              backgroundColor: Colors.white,
              backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
              child: photo.isEmpty
                  ? const Icon(
                Icons.person,
                color: primary,
              )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Selamat pagi,',
                    style: _text(
                      11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  Text(
                    name.toString(),
                    style: _text(
                      20,
                      weight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    (doctor['spesialis'] ?? 'Dokter').toString(),
                    style: _text(
                      10,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.notifications_none,
                color: primary,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // =========================
  // STATISTIK
  // =========================

  Widget _buildStatistics(
      int total,
      int requests,
      Map<String, dynamic> doctor,
      ) {
    final rating = doctor['rating'];

    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Konsultasi',
            '$total',
            Icons.medical_information_outlined,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statCard(
            'Permintaan baru',
            '$requests',
            Icons.mark_email_unread_outlined,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statCard(
            'Rating',
            rating == null ? '-' : '$rating',
            Icons.star_rounded,
            star: true,
          ),
        ),
      ],
    );
  }

  Widget _statCard(
      String title,
      String value,
      IconData icon, {
        bool star = false,
      }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            size: 18,
            color: star ? Colors.orange : primary,
          ),
          const SizedBox(height: 7),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _text(
              9,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: _text(
              21,
              weight: FontWeight.w700,
              color: star ? Colors.orange : primary,
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // KONSULTASI BERIKUTNYA
  // =========================

  Widget _buildUpcoming(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();
    final date = _date(data['tanggal']);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [primary, darkBlue],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white24,
                child: Icon(
                  Icons.person,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getName(data),
                      style: _text(
                        14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${date != null ? "${date.day}/${date.month}/${date.year}" : ""}  ${_getTime(data)} WIB',
                      style: _text(
                        10,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.video_call,
                color: Colors.white,
                size: 25,
              ),
            ],
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => _updateStatus(
                doc.id,
                'berlangsung',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: Text(
                'Mulai Konsultasi',
                style: _text(
                  11,
                  weight: FontWeight.w700,
                  color: primary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // PERMINTAAN BARU
  // =========================

  Widget _buildRequest(
      QueryDocumentSnapshot<Map<String, dynamic>> doc,
      ) {
    final data = doc.data();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 22,
                backgroundColor: bg,
                child: Icon(
                  Icons.person,
                  color: primary,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _getName(data),
                      style: _text(
                        12,
                        weight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _getTime(data),
                      style: _text(
                        10,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            (data['keluhan'] ?? 'Tidak ada keterangan keluhan.').toString(),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: _text(
              10,
              color: Colors.grey.shade700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _updateStatus(
                    doc.id,
                    'dibatalkan',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(
                      color: Color(0xFFE7A7A7),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Tolak',
                    style: _text(
                      10,
                      weight: FontWeight.w600,
                      color: Colors.red,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _updateStatus(
                    doc.id,
                    'terjadwal',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: green,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Terima',
                    style: _text(
                      10,
                      weight: FontWeight.w600,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =========================
  // GRAFIK 7 HARI
  // =========================

  Widget _buildWeeklyChart(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> consultations,
      ) {
    final now = DateTime.now();

    final days = List.generate(7, (index) {
      final date = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: 6 - index));

      final count = consultations.where((doc) {
        final data = doc.data();
        final dateData = _date(data['tanggal']);

        return dateData != null &&
            dateData.year == date.year &&
            dateData.month == date.month &&
            dateData.day == date.day;
      }).length;

      return {
        'day': date,
        'count': count,
      };
    });

    final maxCount = days.fold<int>(
      0,
          (max, item) {
        final count = item['count'] as int;
        return count > max ? count : max;
      },
    );

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Jumlah pasien 7 hari terakhir',
            style: _text(
              13,
              weight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            height: 115,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: days.map((item) {
                final count = item['count'] as int;
                final date = item['day'] as DateTime;

                final height =
                maxCount == 0 ? 8.0 : 12.0 + (count / maxCount) * 65;

                const names = [
                  'Min',
                  'Sen',
                  'Sel',
                  'Rab',
                  'Kam',
                  'Jum',
                  'Sab',
                ];

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '$count',
                      style: _text(
                        9,
                        color: primary,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      width: 17,
                      height: height,
                      decoration: BoxDecoration(
                        color:
                        count > 0 ? primary : const Color(0xFFDCE8F9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      names[date.weekday % 7],
                      style: _text(
                        9,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // INFORMASI KONSULTASI SELESAI
  // =========================

  Widget _buildCompletedInfo(int total) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.check_circle,
            color: green,
            size: 23,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Konsultasi selesai',
              style: _text(
                12,
                weight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '$total',
            style: _text(
              16,
              weight: FontWeight.w700,
              color: green,
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // HALAMAN SEMENTARA
  // =========================

  Widget _buildComingSoon() {
    final titles = [
      'Beranda',
      'Jadwal',
      'Pasien',
      'Profil',
    ];

    final icons = [
      Icons.home_rounded,
      Icons.calendar_month_rounded,
      Icons.people_alt_rounded,
      Icons.person_rounded,
    ];

    return SafeArea(
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: primary.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icons[_selectedIndex],
                size: 42,
                color: primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              titles[_selectedIndex],
              style: _text(
                20,
                weight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Halaman sedang dalam pengembangan.',
              textAlign: TextAlign.center,
              style: _text(
                11,
                color: Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // BOTTOM NAVIGATION BAR
  // =========================

  Widget _buildBottomNav() {
    final items = [
      {
        'icon': Icons.home_rounded,
        'title': 'Beranda',
      },
      {
        'icon': Icons.calendar_month_rounded,
        'title': 'Jadwal',
      },
      {
        'icon': Icons.people_alt_rounded,
        'title': 'Pasien',
      },
      {
        'icon': Icons.person_rounded,
        'title': 'Profil',
      },
    ];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: border),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(items.length, (index) {
            final selected = _selectedIndex == index;

            return Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: selected ? primary : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        items[index]['icon'] as IconData,
                        size: 19,
                        color: selected ? Colors.white : Colors.grey.shade600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[index]['title'] as String,
                      style: _text(
                        9,
                        weight: selected ? FontWeight.w700 : FontWeight.w500,
                        color: selected ? primary : Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // =========================
  // KARTU KOSONG
  // =========================

  Widget _emptyCard(
      String message,
      IconData icon,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: Colors.grey.shade400,
            size: 32,
          ),
          const SizedBox(height: 9),
          Text(
            message,
            textAlign: TextAlign.center,
            style: _text(
              11,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ============================================================
//                    HALAMAN JADWAL PRAKTIK
// ============================================================
// ============================================================

String _fmt(TimeOfDay t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

TimeOfDay _parseTime(String v) {
  final p = v.split(':');
  return TimeOfDay(
    hour: int.tryParse(p.first) ?? 0,
    minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0,
  );
}

class _Slot {
  TimeOfDay start;
  TimeOfDay end;
  bool active;

  _Slot(this.start, this.end, {this.active = true});

  factory _Slot.fromMap(Map<String, dynamic> m) {
    return _Slot(
      _parseTime((m['mulai'] ?? '00:00').toString()),
      _parseTime((m['selesai'] ?? '00:00').toString()),
      active: m['aktif'] != false,
    );
  }

  Map<String, dynamic> toMap() => {
    'mulai': _fmt(start),
    'selesai': _fmt(end),
    'aktif': active,
  };

  int get startMin => start.hour * 60 + start.minute;
  int get endMin => end.hour * 60 + end.minute;
}

class DokterJadwalPage extends StatefulWidget {
  const DokterJadwalPage({super.key});

  @override
  State<DokterJadwalPage> createState() => _DokterJadwalPageState();
}

class _DokterJadwalPageState extends State<DokterJadwalPage> {
  static const Color primary = Color(0xFF1765C0);
  static const Color bg = Color(0xFFF3F7FC);
  static const Color border = Color(0xFFE6EDF5);
  static const Color green = Color(0xFF12864B);

  static const List<String> _days = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  final Map<String, List<_Slot>> _slots = {
    for (final d in _days) d: <_Slot>[],
  };

  int _selectedDay = 0;
  bool _chat = true;
  bool _videoCall = true;
  DateTimeRange? _leave;

  bool _loading = true;
  bool _saving = false;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  DocumentReference<Map<String, dynamic>> get _doctorRef =>
      FirebaseFirestore.instance.collection('users').doc(uid);

  String get _dayKey => _days[_selectedDay];
  List<_Slot> get _currentSlots => _slots[_dayKey]!;

  TextStyle _text(
      double size, {
        FontWeight weight = FontWeight.normal,
        Color color = const Color(0xFF26364A),
      }) {
    return GoogleFonts.poppins(
      fontSize: size,
      fontWeight: weight,
      color: color,
    );
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  // =========================
  // AMBIL DATA DARI FIRESTORE
  // =========================

  Future<void> _load() async {
    try {
      final snap = await _doctorRef.get();
      final data = snap.data() ?? <String, dynamic>{};

      final jadwal = data['jadwalPraktik'];
      if (jadwal is Map) {
        for (final day in _days) {
          final list = jadwal[day];
          if (list is List) {
            _slots[day] = list
                .whereType<Map>()
                .map((e) => _Slot.fromMap(Map<String, dynamic>.from(e)))
                .toList();
          }
        }
      }

      final jenis = data['jenisKonsultasi'];
      if (jenis is List) {
        _chat = jenis.contains('chat');
        _videoCall = jenis.contains('video_call');
      }

      final cuti = data['cuti'];
      if (cuti is Map &&
          cuti['mulai'] is Timestamp &&
          cuti['selesai'] is Timestamp) {
        _leave = DateTimeRange(
          start: (cuti['mulai'] as Timestamp).toDate(),
          end: (cuti['selesai'] as Timestamp).toDate(),
        );
      }
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat memuat jadwal: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }

    if (mounted) setState(() => _loading = false);
  }

  // =========================
  // SIMPAN KE FIRESTORE
  // =========================

  Future<void> _save() async {
    if (!_chat && !_videoCall) {
      Get.snackbar(
        'Belum lengkap',
        'Pilih minimal satu jenis konsultasi.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final jadwal = <String, dynamic>{};
      for (final day in _days) {
        final sorted = [..._slots[day]!]
          ..sort((a, b) => a.startMin.compareTo(b.startMin));
        jadwal[day] = sorted.map((s) => s.toMap()).toList();
      }

      await _doctorRef.set({
        'jadwalPraktik': jadwal,
        'jenisKonsultasi': [
          if (_chat) 'chat',
          if (_videoCall) 'video_call',
        ],
        'cuti': _leave == null
            ? FieldValue.delete()
            : {
          'mulai': Timestamp.fromDate(_leave!.start),
          'selesai': Timestamp.fromDate(_leave!.end),
        },
        'jadwalDiperbarui': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      Get.snackbar(
        'Berhasil',
        'Jadwal praktik berhasil disimpan.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: green,
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Tidak dapat menyimpan jadwal: $e',
        snackPosition: SnackPosition.BOTTOM,
      );
    }

    if (mounted) setState(() => _saving = false);
  }

  // =========================
  // TAMBAH JAM & CUTI
  // =========================

  Future<TimeOfDay?> _pickTime(TimeOfDay initial, String help) {
    return showTimePicker(
      context: context,
      initialTime: initial,
      helpText: help,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
  }

  Future<void> _addSlot() async {
    final start = await _pickTime(
      const TimeOfDay(hour: 8, minute: 0),
      'Jam mulai',
    );
    if (start == null || !mounted) return;

    final end = await _pickTime(
      TimeOfDay(hour: (start.hour + 1) % 24, minute: start.minute),
      'Jam selesai',
    );
    if (end == null) return;

    final slot = _Slot(start, end);

    if (slot.endMin <= slot.startMin) {
      Get.snackbar(
        'Jam tidak valid',
        'Jam selesai harus setelah jam mulai.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final overlap = _currentSlots.any(
          (s) => slot.startMin < s.endMin && slot.endMin > s.startMin,
    );
    if (overlap) {
      Get.snackbar(
        'Jam bertabrakan',
        'Rentang waktu ini sudah ada di jadwal hari $_dayKey.',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    setState(() {
      _currentSlots.add(slot);
      _currentSlots.sort((a, b) => a.startMin.compareTo(b.startMin));
    });
  }

  Future<void> _pickLeave() async {
    final result = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: _leave,
    );
    if (result != null) setState(() => _leave = result);
  }

  String _date(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

  // =========================
  // BUILD
  // =========================

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return const Center(child: Text('Silakan login terlebih dahulu.'));
    }

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            _buildDayChips(),
            const SizedBox(height: 22),
            Text(
              'Slot Jam Tersedia',
              style: _text(16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            if (_currentSlots.isEmpty) _buildEmptySlots(),
            ..._currentSlots.map(_buildSlotTile),
            const SizedBox(height: 2),
            _buildAddButton(),
            const SizedBox(height: 18),
            _buildConsultationCard(),
            const SizedBox(height: 14),
            _buildLeaveCard(),
            const SizedBox(height: 22),
            _buildSaveButton(),
          ],
        ),
      ),
    );
  }

  // =========================
  // HEADER
  // =========================

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.medical_services, color: primary, size: 17),
            const SizedBox(width: 7),
            Text('Halaman Dokter', style: _text(13, weight: FontWeight.w700)),
          ],
        ),
        const SizedBox(height: 16),
        Text('Jadwal Praktik', style: _text(24, weight: FontWeight.w700)),
        const SizedBox(height: 3),
        Text(
          'Atur jam buka konsultasi dan jenis layananmu.',
          style: _text(11, color: Colors.grey.shade600),
        ),
      ],
    );
  }

  // =========================
  // PILIHAN HARI
  // =========================

  Widget _buildDayChips() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(_days.length, (i) {
        final selected = i == _selectedDay;
        final hasSlots = _slots[_days[i]]!.any((s) => s.active);

        return GestureDetector(
          onTap: () => setState(() => _selectedDay = i),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? primary : Colors.white,
                  border: Border.all(color: selected ? primary : border),
                ),
                child: Text(
                  _days[i],
                  style: _text(
                    11,
                    weight: FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF26364A),
                  ),
                ),
              ),
              const SizedBox(height: 5),
              // titik kecil penanda hari yang punya jam praktik aktif
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: hasSlots ? green : Colors.transparent,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  // =========================
  // SLOT JAM
  // =========================

  Widget _buildSlotTile(_Slot s) {
    return Dismissible(
      key: ObjectKey(s),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: const Color(0xFFFFE5E5),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.red),
      ),
      onDismissed: (_) => setState(() => _currentSlots.remove(s)),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${_fmt(s.start)} - ${_fmt(s.end)}',
                style: _text(
                  13,
                  weight: FontWeight.w600,
                  color: s.active
                      ? const Color(0xFF26364A)
                      : Colors.grey.shade500,
                ),
              ),
            ),
            Switch(
              value: s.active,
              onChanged: (v) => setState(() => s.active = v),
              activeColor: Colors.white,
              activeTrackColor: primary,
              inactiveThumbColor: Colors.white,
              inactiveTrackColor: const Color(0xFFD5DEEA),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySlots() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Icon(Icons.event_busy_outlined,
              color: Colors.grey.shade400, size: 30),
          const SizedBox(height: 8),
          Text(
            'Belum ada jam praktik di hari $_dayKey.',
            textAlign: TextAlign.center,
            style: _text(11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton() {
    return GestureDetector(
      onTap: _addSlot,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: primary.withOpacity(0.55),
          radius: 16,
        ),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary.withOpacity(0.05),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add, size: 18, color: primary),
              const SizedBox(width: 6),
              Text(
                'Tambah Jam',
                style: _text(12, weight: FontWeight.w600, color: primary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =========================
  // JENIS KONSULTASI
  // =========================

  Widget _buildConsultationCard() {
    return _card(
      title: 'Jenis konsultasi yang dilayani',
      child: Row(
        children: [
          Expanded(
            child: _checkOption(
              'Chat',
              _chat,
                  (v) => setState(() => _chat = v),
            ),
          ),
          Expanded(
            child: _checkOption(
              'Video Call',
              _videoCall,
                  (v) => setState(() => _videoCall = v),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkOption(String label, bool value, ValueChanged<bool> onChanged) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(!value),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: value ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: value ? primary : const Color(0xFFC5D0E0),
                width: 1.5,
              ),
            ),
            child: value
                ? const Icon(Icons.check, size: 15, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 8),
          Text(label, style: _text(12, weight: FontWeight.w600)),
        ],
      ),
    );
  }

  // =========================
  // LIBUR / CUTI
  // =========================

  Widget _buildLeaveCard() {
    return _card(
      title: 'Libur atau cuti',
      child: GestureDetector(
        onTap: _pickLeave,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _leave == null
                      ? 'Pilih tanggal libur'
                      : '${_date(_leave!.start)} - ${_date(_leave!.end)}',
                  style: _text(
                    12,
                    weight: FontWeight.w500,
                    color:
                    _leave == null ? Colors.grey : const Color(0xFF26364A),
                  ),
                ),
              ),
              if (_leave != null)
                GestureDetector(
                  onTap: () => setState(() => _leave = null),
                  child: const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Icon(Icons.close, size: 17, color: Colors.grey),
                  ),
                ),
              const Icon(Icons.calendar_month_outlined,
                  size: 18, color: primary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _card({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: _text(12, weight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  // =========================
  // TOMBOL SIMPAN
  // =========================

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _saving ? null : _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          disabledBackgroundColor: primary.withOpacity(0.6),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(25),
          ),
        ),
        child: _saving
            ? const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Colors.white,
          ),
        )
            : Text(
          'Simpan Jadwal',
          style: _text(13, weight: FontWeight.w700, color: Colors.white),
        ),
      ),
    );
  }
}

// =========================
// GARIS PUTUS-PUTUS
// =========================

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double radius;

  _DashedBorderPainter({required this.color, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      );

    const dash = 5.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        canvas.drawPath(metric.extractPath(d, d + dash), paint);
        d += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter old) =>
      old.color != color || old.radius != radius;
}