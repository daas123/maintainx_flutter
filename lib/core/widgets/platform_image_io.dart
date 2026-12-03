import 'dart:io';
import 'package:flutter/material.dart';

/// Native implementation: renders local filesystem images via dart:io File.
Widget buildPlatformImage(
  String path, {
  double? width,
  double? height,
  BoxFit fit = BoxFit.cover,
}) {
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return Image.network(
      path,
      width: width,
      height: height,
      fit: fit,
    );
  }
  return Image.file(
    File(path),
    width: width,
    height: height,
    fit: fit,
  );
}
