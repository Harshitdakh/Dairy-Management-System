import 'dart:io';

import 'package:flutter/widgets.dart';

/// Loads a locally persisted QR image file if it exists on disk.
Widget? buildLocalQrImage(
  String path, {
  required double size,
  required Widget Function() fallbackBuilder,
}) {
  final file = File(path);
  if (!file.existsSync()) return null;
  return Image.file(
    file,
    width: size,
    height: size,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => fallbackBuilder(),
  );
}
