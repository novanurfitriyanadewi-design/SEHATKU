import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';

// =========================
// MODEL SLOT JAM
// =========================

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

// =========================
// HALAMAN JADWAL DOKTER
// =========================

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

  final Map<String, List<_Slot>> _slots = {for (final d in _days) d: <_Slot>[]};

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
        'jenisKonsultasi': [if (_chat) 'chat', if (_videoCall) 'video_call'],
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
              activeThumbColor: Colors.white,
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
          Icon(
            Icons.event_busy_outlined,
            color: Colors.grey.shade400,
            size: 30,
          ),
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
          color: primary.withValues(alpha: 0.55),
          radius: 16,
        ),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.05),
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
                    color: _leave == null
                        ? Colors.grey
                        : const Color(0xFF26364A),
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
              const Icon(
                Icons.calendar_month_outlined,
                size: 18,
                color: primary,
              ),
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
          disabledBackgroundColor: primary.withValues(alpha: 0.6),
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
