
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:get/get.dart';

/// Halaman video call di dalam aplikasi Sehatku.
class VideoCallPage extends StatefulWidget {
  const VideoCallPage({
    super.key,
    required this.konsultasiId,
  });

  final String konsultasiId;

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

  bool _mic = true;
  bool _kamera = true;
  bool _selesai = false;
  bool _memuat = true;

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    try {
      // Inisialisasi renderer kamera.
      await _lokal.initialize();
      await _lawan.initialize();

      // Pastikan pengguna sudah login.
      final user = FirebaseAuth.instance.currentUser;

      debugPrint('UID LOGIN: ${user?.uid}');
      debugPrint('ID KONSULTASI: ${widget.konsultasiId}');

      if (user == null) {
        throw Exception('Silakan login terlebih dahulu.');
      }

      // Mengakses kamera dan mikrofon.
      final mediaDevices = webrtc.navigator.mediaDevices;

      final stream = await mediaDevices.getUserMedia({
        'audio': true,
        'video': {
          'facingMode': 'user',
        },
      });


      if (_selesai) {
        for (final track in stream.getTracks()) {
          await track.stop();
        }
        return;
      }

      _stream = stream;
      _lokal.srcObject = stream;

      // Membuat koneksi WebRTC.
      final pc = await webrtc.createPeerConnection({
        'iceServers': [
          {
            'urls': 'stun:stun.l.google.com:19302',
          },
        ],
        'sdpSemantics': 'unified-plan',
      });

      _pc = pc;

      // Menerima video dan audio dari lawan bicara.
      pc.onTrack = (event) {
        if (mounted && event.streams.isNotEmpty) {
          setState(() {
            _lawan.srcObject = event.streams.first;
          });
        }
      };

      // Mengirim kamera dan mikrofon lokal.
      for (final track in stream.getTracks()) {
        await pc.addTrack(track, stream);
      }

      // Mengecek data panggilan di Firestore.
      debugPrint('1. Mulai membaca dokumen call');

      final snapshot = await _call.get();

      debugPrint('2. Berhasil membaca dokumen call');

      final data = snapshot.data();

      final menjawab =
          data != null &&
              data['callerId'] != user.uid &&
              data['offer'] != null;

      if (menjawab) {
        // Pihak penerima menerima offer.
        final offer = data['offer'] as Map<String, dynamic>;

        await pc.setRemoteDescription(
          webrtc.RTCSessionDescription(
            offer['sdp'] as String,
            offer['type'] as String,
          ),
        );

        // Membuat jawaban (answer).
        final answer = await pc.createAnswer();
        final answerSdp = await _sdp(pc, answer);

        await _call.update({
          'answer': answerSdp,
        });
      } else {
        // Pihak pemanggil membuat offer.
        final offer = await pc.createOffer();
        final offerSdp = await _sdp(pc, offer);

        debugPrint('3. Mulai membuat dokumen call');

        await _call.set({
          'callerId': user.uid,
          'offer': offerSdp,
          'answer': null,
          'status': 'calling',
        });

        debugPrint('4. Berhasil membuat dokumen call');
      }

      var terjawab = menjawab;

      // Memantau perubahan data panggilan.
      _sub = _call.snapshots().listen((snapshot) async {
        if (_selesai) return;

        final data = snapshot.data();

        if (data == null) {
          _tutup();
          return;
        }

        final answer = data['answer'];

        if (!terjawab && answer != null) {
          terjawab = true;

          try {
            await pc.setRemoteDescription(
              webrtc.RTCSessionDescription(
                answer['sdp'] as String,
                answer['type'] as String,
              ),
            );

            if (mounted) {
              setState(() {});
            }
          } catch (e) {
            debugPrint('Gagal menerima answer: $e');
          }
        }
      });

      if (mounted) {
        setState(() {
          _memuat = false;
        });
      }
    } catch (e) {
      debugPrint('Video call error: $e');

      if (mounted && !_selesai) {
        Get.snackbar(
          'Video call gagal',
          '$e',
          snackPosition: SnackPosition.BOTTOM,
        );

        _tutup();
      }
    }
  }

  // Mengumpulkan alamat jaringan ICE dan mengambil SDP.
  Future<Map<String, dynamic>> _sdp(
      webrtc.RTCPeerConnection pc,
      webrtc.RTCSessionDescription desc,
      ) async {
    final siap = Completer<void>();

    pc.onIceGatheringState = (state) {
      if (state ==
          webrtc.RTCIceGatheringState.RTCIceGatheringStateComplete &&
          !siap.isCompleted) {
        siap.complete();
      }
    };

    await pc.setLocalDescription(desc);

    try {
      await siap.future.timeout(
        const Duration(seconds: 5),
      );
    } on TimeoutException {
      debugPrint('ICE gathering timeout.');
    }

    final hasil = await pc.getLocalDescription();

    if (hasil == null || hasil.sdp == null) {
      throw Exception('SDP tidak berhasil dibuat.');
    }

    return {
      'sdp': hasil.sdp,
      'type': hasil.type,
    };
  }

  // Menutup halaman video call.
  void _tutup() {
    if (!_selesai && mounted) {
      Navigator.of(context).pop();
    }
  }

  // Mengakhiri panggilan.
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

  @override
  void dispose() {
    _selesai = true;

    _sub?.cancel();

    _stream?.getTracks().forEach((track) {
      track.stop();
    });

    _pc?.close();

    _lokal.srcObject = null;
    _lawan.srcObject = null;

    _lokal.dispose();
    _lawan.dispose();

    super.dispose();
  }

  // Tombol kontrol panggilan.
  Widget _tombol(
      IconData icon,
      VoidCallback onTap, {
        Color warna = Colors.white24,
      }) {
    return IconButton.filled(
      iconSize: 28,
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
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Tampilan video lawan bicara.
            Positioned.fill(
              child: _memuat || _lawan.srcObject == null
                  ? const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: Colors.white,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Menghubungkan panggilan...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              )
                  : webrtc.RTCVideoView(
                _lawan,
                objectFit: webrtc
                    .RTCVideoViewObjectFit
                    .RTCVideoViewObjectFitCover,
              ),
            ),

            // Tampilan kamera sendiri.
            if (_lokal.srcObject != null)
              Positioned(
                top: 16,
                right: 16,
                width: 120,
                height: 170,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: webrtc.RTCVideoView(
                    _lokal,
                    mirror: true,
                  ),
                ),
              ),

            // Kontrol panggilan.
            Positioned(
              bottom: 24,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Mikrofon.
                  _tombol(
                    _mic ? Icons.mic : Icons.mic_off,
                        () {
                      setState(() {
                        _mic = !_mic;
                      });

                      _stream?.getAudioTracks().forEach((track) {
                        track.enabled = _mic;
                      });
                    },
                  ),

                  // Akhiri panggilan.
                  _tombol(
                    Icons.call_end,
                    _akhiriPanggilan,
                    warna: Colors.red,
                  ),

                  // Kamera.
                  _tombol(
                    _kamera ? Icons.videocam : Icons.videocam_off,
                        () {
                      setState(() {
                        _kamera = !_kamera;
                      });

                      _stream?.getVideoTracks().forEach((track) {
                        track.enabled = _kamera;
                      });
                    },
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
