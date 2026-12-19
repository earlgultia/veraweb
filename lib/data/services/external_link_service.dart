import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

class ExternalLinkService {
  ExternalLinkService._();

  static final instance = ExternalLinkService._();
  static const _channel = MethodChannel('veralume/external_link');

  Future<void> open(String value) async {
    final uri = Uri.parse(value);
    if (uri.scheme != 'https' &&
        uri.scheme != 'http' &&
        uri.scheme != 'mailto') {
      throw ArgumentError.value(value, 'value', 'Unsupported link type');
    }
    if (kIsWeb) {
      if (!await launchUrl(uri, mode: LaunchMode.platformDefault)) {
        throw StateError('The browser could not open this link.');
      }
      return;
    }
    final opened = await _channel.invokeMethod<bool>('open', value);
    if (opened != true) {
      throw StateError('No app is available to open this link.');
    }
  }
}
