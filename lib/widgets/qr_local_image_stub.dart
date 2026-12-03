import 'package:flutter/widgets.dart';

/// Web/non-IO stub for local QR image loading; always returns null so callers
/// fall back to rendering the generated QR code.
Widget? buildLocalQrImage(
  String path, {
  required double size,
  required Widget Function() fallbackBuilder,
}) {
  return null;
}
