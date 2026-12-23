import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;

import '../../controllers/izin_service.dart';

/// Halaman video call di dalam aplikasi SehatKu (dipakai dokter & pasien).
class VideoCallPage extends StatefulWidget {
  const VideoCallPage({
    super.key,
    required this.konsultasiId,
    this.namaLawan = 'Konsultasi Video',
  });

  final String konsultasiId;
  final String namaLawan;

  @override
  State<VideoCallPage> createState() => _VideoCallPageState();
}

class _VideoCallPageState extends State<VideoCallPage> {
  final _lokal = webrtc.RTCVideoRenderer();
  final _lawan = webrtc.RTCVideoRenderer();

  late final DocumentReference<Map<String, dynamic>> _call =
      FirebaseFirestore.instance.doc(
    'konsultasi/${widget.konsultasiId}/call/aktif',
  );

  webrtc.RTCPeerConnection? _pc;
  webrtc.MediaStream? _stream;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _sub;
  Timer? _timer;

  bool _mic = true;
  bool _kamera = true;
  bool _selesai = false;
  bool _memuat = true;
  bool _terhubung = false;
  int _detik = 0;
  String _statusTeks = 'Menyiapkan kamera & mikrofon...';
  String? _errorPesan;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      await _lokal.initialize();
      await _lawan.initialize();

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw Exception('Silakan login terlebih dahulu.');
      }

      if (!kIsWeb) {
        final izinKamera = await IzinService.cekKamera();
        if (!izinKamera.ok) {
          throw Exception(izinKamera.pesan ?? 'Izin kamera ditolak.');
        }
        final izinMic = await IzinService.cekMikrofon();
        if (!izinMic.ok) {
          throw Exception(izinMic.pesan ?? 'Izin mikrofon ditolak.');
        }
      }

      if (mounted) {
        setState(() => _statusTeks = 'Mengaktifkan kamera & mikrofon...');
      }

      final mediaDevices = webrtc.navigator.mediaDevices;
      webrtc.MediaStream stream;
      try {
        stream = await mediaDevices.getUserMedia({
          'audio': true,
          'video': {'facingMode': 'user'},
        });
      } catch (_) {
        // Fallback ke audio-only jika kamera tidak tersedia di perangkat/PC.
        stream = await mediaDevices.getUserMedia({
          'audio': true,
          'video': false,
        });
        _kamera = false;
      }

      if (_selesai) {
        for (final track in stream.getTracks()) {
          await track.stop();
        }
        return;
      }

      _stream = stream;
      _lokal.srcObject = stream;
      if (mounted) {
        setState(() => _statusTeks = 'Menghubungkan panggilan...');
      }

      final pc = await webrtc.createPeerConnection({
        'iceServers': [
          {'urls': 'stun:stun.l.google.com:19302'},
          {'urls': 'stun:stun1.l.google.com:19302'},
        ],
        'sdpSemantics': 'unified-plan',
      });

      _pc = pc;

      pc.onTrack = (event) {
        if (!mounted || _selesai) return;
        if (event.streams.isNotEmpty) {
          setState(() {
            _lawan.srcObject = event.streams.first;
            _tandaiTerhubung();
          });
        }
      };

      pc.onConnectionState = (state) {
        if (!mounted || _selesai) return;
        final nama = state.name.toLowerCase();
        if (nama.contains('connected')) {
          setState(() => _tandaiTerhubung());
        } else if (nama.contains('failed') || nama.contains('disconnected')) {
          setState(() => _statusTeks = 'Koneksi terganggu...');
        }
      };

      for (final track in stream.getTracks()) {
        await pc.addTrack(track, stream);
      }

      final snapshot = await _call.get();
      final data = snapshot.data();

      final adaOfferAktif = data != null &&
          data['callerId'] != user.uid &&
          data['offer'] != null &&
          data['status'] == 'calling';

      if (adaOfferAktif) {
        final offer = Map<String, dynamic>.from(data['offer'] as Map);
        await pc.setRemoteDescription(
          webrtc.RTCSessionDescription(
            offer['sdp'] as String,
            offer['type'] as String,
          ),
        );

        final answer = await pc.createAnswer();
        final answerSdp = await _sdp(pc, answer);

        await _call.update({
          'answer': answerSdp,
          'calleeId': user.uid,
          'status': 'connected',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final offer = await pc.createOffer();
        final offerSdp = await _sdp(pc, offer);

        await _call.set({
          'callerId': user.uid,
          'offer': offerSdp,
          'answer': null,
          'status': 'calling',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      var terjawab = adaOfferAktif;
      if (mounted) {
        setState(() {
          _memuat = false;
          _statusTeks = adaOfferAktif
              ? 'Menghubungkan ke ${widget.namaLawan}...'
              : 'Menunggu ${widget.namaLawan} bergabung...';
        });
      }

      _sub = _call.snapshots().listen((snap) async {
        if (_selesai) return;
        final d = snap.data();
        if (d == null || d['status'] == 'ended') {
          _tutup();
          return;
        }

        final answer = d['answer'];
        if (!terjawab && answer is Map) {
          terjawab = true;
          try {
            await pc.setRemoteDescription(
              webrtc.RTCSessionDescription(
                answer['sdp'] as String,
                answer['type'] as String,
              ),
            );
            if (mounted) {
              setState(() => _tandaiTerhubung());
            }
          } catch (e) {
            debugPrint('Gagal menerima answer: $e');
          }
        }
      });
    } catch (e) {
      debugPrint('Video call error: $e');
      if (mounted && !_selesai) {
        setState(() {
          _memuat = false;
          _errorPesan = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  void _tandaiTerhubung() {
    _statusTeks = 'Terhubung';
    if (_terhubung) return;
    _terhubung = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_selesai) setState(() => _detik++);
    });
  }

  Future<Map<String, dynamic>> _sdp(
    webrtc.RTCPeerConnection pc,
    webrtc.RTCSessionDescription desc,
  ) async {
    final siap = Completer<void>();

    pc.onIceGatheringState = (state) {
      if (state == webrtc.RTCIceGatheringState.RTCIceGatheringStateComplete &&
          !siap.isCompleted) {
        siap.complete();
      }
    };

    await pc.setLocalDescription(desc);

    try {
      await siap.future.timeout(const Duration(seconds: 5));
    } on TimeoutException {
      debugPrint('ICE gathering timeout.');
    }

    final hasil = await pc.getLocalDescription();
    if (hasil == null || hasil.sdp == null) {
      throw Exception('SDP tidak berhasil dibuat.');
    }

    return {'sdp': hasil.sdp, 'type': hasil.type};
  }

  void _tutup() {
    if (!_selesai && mounted) {
      _selesai = true;
      Navigator.of(context).pop();
    }
  }

  Future<void> _akhiriPanggilan() async {
    if (_selesai) return;
    _selesai = true;
    await _sub?.cancel();

    try {
      await _call.delete();
    } catch (e) {
      debugPrint('Gagal menghapus data panggilan: $e');
    }

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _gantiKamera() async {
    final videoTracks = _stream?.getVideoTracks() ?? const [];
    if (videoTracks.isEmpty) return;
    try {
      await webrtc.Helper.switchCamera(videoTracks.first);
    } catch (e) {
      debugPrint('Gagal ganti kamera: $e');
    }
  }

  @override
  void dispose() {
    _selesai = true;
    _timer?.cancel();
    _sub?.cancel();

    for (final track in _stream?.getTracks() ?? const <webrtc.MediaStreamTrack>[]) {
      track.stop();
    }

    _pc?.close();
    _lokal.srcObject = null;
    _lawan.srcObject = null;
    _lokal.dispose();
    _lawan.dispose();
    super.dispose();
  }

  String get _durasi {
    final m = (_detik ~/ 60).toString().padLeft(2, '0');
    final s = (_detik % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _tombol(
    IconData icon,
    VoidCallback onTap, {
    Color warna = Colors.white24,
  }) {
    return IconButton.filled(
      iconSize: 26,
      padding: const EdgeInsets.all(14),
      style: IconButton.styleFrom(
        backgroundColor: warna,
        foregroundColor: Colors.white,
      ),
      onPressed: onTap,
      icon: Icon(icon),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasVideo = (_stream?.getVideoTracks().isNotEmpty ?? false) && _kamera;

    return Scaffold(
      backgroundColor: const Color(0xFF0B1322),
      body: SafeArea(
        child: Stack(
          children: [
            Positioned.fill(
              child: _errorPesan != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.videocam_off_rounded,
                              color: Colors.redAccent,
                              size: 52,
                            ),
                            const SizedBox(height: 14),
                            const Text(
                              'Video Call Tidak Dapat Dimulai',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _errorPesan!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _tutup,
                              child: const Text('Kembali ke Ruang Chat'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _memuat || _lawan.srcObject == null
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CircularProgressIndicator(
                                color: Colors.white,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                widget.namaLawan,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _statusTeks,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : webrtc.RTCVideoView(
                          _lawan,
                          objectFit: webrtc.RTCVideoViewObjectFit
                              .RTCVideoViewObjectFitCover,
                        ),
            ),
            if (_errorPesan == null)
              Positioned(
                top: 16,
                left: 16,
                right: 150,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        widget.namaLawan,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _terhubung ? '$_statusTeks • $_durasi' : _statusTeks,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (_lokal.srcObject != null && hasVideo)
              Positioned(
                top: 16,
                right: 16,
                width: 115,
                height: 160,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white38),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: webrtc.RTCVideoView(
                      _lokal,
                      mirror: true,
                      objectFit: webrtc.RTCVideoViewObjectFit
                          .RTCVideoViewObjectFitCover,
                    ),
                  ),
                ),
              ),
            if (_errorPesan == null)
              Positioned(
                bottom: 24,
                left: 0,
                right: 0,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _tombol(
                      _mic ? Icons.mic : Icons.mic_off,
                      () {
                        setState(() => _mic = !_mic);
                        for (final track
                            in _stream?.getAudioTracks() ??
                                const <webrtc.MediaStreamTrack>[]) {
                          track.enabled = _mic;
                        }
                      },
                    ),
                    _tombol(
                      _kamera ? Icons.videocam : Icons.videocam_off,
                      () {
                        setState(() => _kamera = !_kamera);
                        for (final track
                            in _stream?.getVideoTracks() ??
                                const <webrtc.MediaStreamTrack>[]) {
                          track.enabled = _kamera;
                        }
                      },
                    ),
                    if (!kIsWeb &&
                        (_stream?.getVideoTracks().isNotEmpty ?? false))
                      _tombol(Icons.cameraswitch_rounded, _gantiKamera),
                    _tombol(
                      Icons.call_end,
                      _akhiriPanggilan,
                      warna: Colors.red,
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
