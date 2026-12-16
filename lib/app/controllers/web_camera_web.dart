import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';
import 'dart:ui_web' as ui_web;

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

/// Membuka dialog kamera langsung di browser (Edge/Chrome) via MediaDevices.getUserMedia
/// sehingga opsi "Ambil dari Kamera" benar-benar mengaktifkan kamera untuk memotret.
Future<Uint8List?> ambilFotoKameraWeb(
  BuildContext context, {
  int imageQuality = 75,
  double? maxWidth = 800,
}) {
  return showDialog<Uint8List?>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _WebCameraDialog(
      imageQuality: imageQuality,
      maxWidth: maxWidth,
    ),
  );
}

class _WebCameraDialog extends StatefulWidget {
  final int imageQuality;
  final double? maxWidth;

  const _WebCameraDialog({
    required this.imageQuality,
    required this.maxWidth,
  });

  @override
  State<_WebCameraDialog> createState() => _WebCameraDialogState();
}

class _WebCameraDialogState extends State<_WebCameraDialog> {
  static int _viewSeq = 0;

  late final String _viewType = 'sehatku-webcam-${_viewSeq++}';
  late final web.HTMLVideoElement _video;

  web.MediaStream? _stream;
  bool _loading = true;
  bool _frontCamera = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _video = web.HTMLVideoElement()
      ..autoplay = true
      ..muted = true
      ..playsInline = true
      ..style.width = '100%'
      ..style.height = '100%'
      ..style.objectFit = 'cover';

    ui_web.platformViewRegistry.registerViewFactory(
      _viewType,
      (int viewId) => _video,
    );

    _startCamera();
  }

  Future<void> _startCamera() async {
    _stopStream();
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    _video.style.transform = _frontCamera ? 'scaleX(-1)' : 'none';

    try {
      final mediaDevices = web.window.navigator.mediaDevices;
      final facing = _frontCamera ? 'user' : 'environment';

      web.MediaStream stream;
      try {
        stream = await mediaDevices
            .getUserMedia(
              web.MediaStreamConstraints(
                video: {'facingMode': facing}.jsify()!,
              ),
            )
            .toDart;
      } catch (_) {
        // Fallback jika kamera tidak mendukung facingMode (misal webcam laptop).
        stream = await mediaDevices
            .getUserMedia(web.MediaStreamConstraints(video: true.toJS))
            .toDart;
      }

      if (!mounted) {
        for (final track in stream.getTracks().toDart) {
          track.stop();
        }
        return;
      }

      _stream = stream;
      _video.srcObject = stream;
      await _video.play().toDart;

      if (mounted) setState(() => _loading = false);
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error =
              'Tidak bisa mengaktifkan kamera. Pastikan kamera terpasang dan izin kamera di browser diizinkan.';
        });
      }
    }
  }

  void _stopStream() {
    final s = _stream;
    if (s != null) {
      for (final track in s.getTracks().toDart) {
        track.stop();
      }
      _stream = null;
    }
    _video.srcObject = null;
  }

  void _capture() {
    final vw = _video.videoWidth;
    final vh = _video.videoHeight;
    if (vw <= 0 || vh <= 0) return;

    var targetW = vw;
    var targetH = vh;
    final maxW = widget.maxWidth;
    if (maxW != null && vw > maxW) {
      targetW = maxW.round();
      targetH = (vh * (targetW / vw)).round();
    }

    final canvas = web.HTMLCanvasElement()
      ..width = targetW
      ..height = targetH;

    final ctx = canvas.getContext('2d') as web.CanvasRenderingContext2D?;
    if (ctx == null) return;

    if (_frontCamera) {
      ctx.translate(targetW, 0);
      ctx.scale(-1, 1);
    }
    ctx.drawImage(_video, 0, 0, targetW, targetH);

    final quality = (widget.imageQuality.clamp(10, 100)) / 100.0;
    final dataUrl = canvas.toDataURL('image/jpeg', quality.toJS);
    final idx = dataUrl.indexOf('base64,');
    if (idx == -1) return;

    final bytes = base64Decode(dataUrl.substring(idx + 7));
    _stopStream();
    if (mounted) Navigator.of(context).pop(bytes);
  }

  @override
  void dispose() {
    _stopStream();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Ambil Foto dari Kamera',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Ganti Kamera',
                    onPressed: _loading
                        ? null
                        : () {
                            _frontCamera = !_frontCamera;
                            _startCamera();
                          },
                    icon: const Icon(Icons.cameraswitch_outlined),
                  ),
                  IconButton(
                    tooltip: 'Tutup',
                    onPressed: () {
                      _stopStream();
                      Navigator.of(context).pop(null);
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: ColoredBox(
                    color: Colors.black,
                    child: _error != null
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          )
                        : Stack(
                            fit: StackFit.expand,
                            children: [
                              HtmlElementView(viewType: _viewType),
                              if (_loading)
                                const Center(
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        _stopStream();
                        Navigator.of(context).pop(null);
                      },
                      child: const Text('Batal'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: (_loading || _error != null) ? null : _capture,
                      icon: const Icon(Icons.camera_alt_rounded, size: 18),
                      label: const Text('Potret'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
