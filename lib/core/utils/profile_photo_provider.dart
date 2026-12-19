import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/widgets.dart';

ImageProvider<Object>? profilePhotoProvider(String? path) {
  if (path == null || path.isEmpty) return null;
  if (kIsWeb) {
    if (!path.startsWith('data:image/')) return null;
    final separator = path.indexOf(',');
    if (separator < 0) return null;
    try {
      return MemoryImage(base64Decode(path.substring(separator + 1)));
    } on FormatException {
      return null;
    }
  }
  final file = File(path);
  return file.existsSync() ? FileImage(file) : null;
}
