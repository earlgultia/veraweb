import 'dart:typed_data';

Future<void> downloadBytesOnWeb(
  Uint8List bytes,
  String fileName,
  String mimeType,
) async {
  throw UnsupportedError('Browser downloads are available on the web only.');
}
