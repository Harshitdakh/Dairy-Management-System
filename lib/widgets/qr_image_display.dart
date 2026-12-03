import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'qr_local_image_stub.dart'
    if (dart.library.io) 'qr_local_image_io.dart';

/// Displays a custom uploaded/remote QR image when available, falling back
/// cleanly to a generated NPCI UPI [QrImageView] if missing or unreadable.
class QrImageDisplay extends StatelessWidget {
  final String upiData;
  final String? customImageUrl;
  final double size;
  final double borderRadius;
  final EdgeInsets padding;

  const QrImageDisplay({
    super.key,
    required this.upiData,
    this.customImageUrl,
    this.size = 190,
    this.borderRadius = 12,
    this.padding = EdgeInsets.zero,
  });

  Widget _buildFallbackQr() {
    return QrImageView(
      data: upiData,
      semanticsLabel: upiData,
      version: QrVersions.auto,
      size: size,
      padding: padding,
      backgroundColor: Colors.white,
    );
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = customImageUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      return _buildFallbackQr();
    }

    final lower = trimmed.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Image.network(
          trimmed,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => _buildFallbackQr(),
        ),
      );
    }

    final localWidget = buildLocalQrImage(
      trimmed,
      size: size,
      fallbackBuilder: _buildFallbackQr,
    );
    if (localWidget != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: localWidget,
      );
    }

    return _buildFallbackQr();
  }
}
