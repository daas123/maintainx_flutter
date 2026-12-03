import 'package:flutter/material.dart';

/// Web fallback: renders an image from a blob or network URL without dart:io.
Widget buildPlatformImage(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  return Image.network(
    path,
    width: width,
    height: height,
    fit: fit,
  );
}
