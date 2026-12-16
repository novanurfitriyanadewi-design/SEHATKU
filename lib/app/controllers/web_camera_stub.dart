import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Fallback non-web: kamera ditangani langsung oleh `image_picker`.
Future<Uint8List?> ambilFotoKameraWeb(
  BuildContext context, {
  int imageQuality = 75,
  double? maxWidth = 800,
}) async =>
    null;
