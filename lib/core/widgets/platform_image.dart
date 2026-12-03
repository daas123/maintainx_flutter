import 'package:flutter/material.dart';
import 'platform_image_stub.dart'
    if (dart.library.io) 'platform_image_io.dart' as impl;

/// Displays a local file path on mobile/desktop or a blob/network URL on web.
class PlatformImage extends StatelessWidget {
  final String path;
  final double? width;
  final double? height;
  final BoxFit fit;

  const PlatformImage({
    super.key,
    required this.path,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    return impl.buildPlatformImage(
      path,
      width: width,
      height: height,
      fit: fit,
    );
  }
}
