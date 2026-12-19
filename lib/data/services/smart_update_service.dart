import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _packageName = 'com.veralume.veralume';
const _manifestUrl = String.fromEnvironment('VERALUME_UPDATE_MANIFEST_URL');
const _publicKey = String.fromEnvironment('VERALUME_UPDATE_PUBLIC_KEY');
const _installer = MethodChannel('veralume/smart_updates');

bool isNewerUpdateVersion(int remoteVersionCode, int installedVersionCode) =>
    remoteVersionCode > installedVersionCode;

@immutable
class UpdateManifest {
  const UpdateManifest({
    required this.versionName,
    required this.versionCode,
    required this.minimumVersionCode,
    required this.apkUrl,
    required this.sha256,
    required this.fileSize,
    required this.title,
    required this.message,
    required this.releaseDate,
    required this.notes,
    required this.mandatory,
  });

  final String versionName, apkUrl, sha256, title, message, releaseDate;
  final int versionCode, minimumVersionCode, fileSize;
  final List<String> notes;
  final bool mandatory;

  static Future<UpdateManifest> parse(Map<String, dynamic> json) async {
    if (json['appName'] != 'Veralume' || json['packageName'] != _packageName) {
      throw const FormatException('This update is for a different app.');
    }
    final versionName = json['versionName'];
    final versionCode = json['versionCode'];
    final minimum = json['minimumVersionCode'];
    final apkUrl = json['apkUrl'];
    final digest = json['sha256'];
    final size = json['fileSize'];
    final releaseDate = json['releaseDate'];
    final notes = json['notes'];
    final mandatory = json['mandatory'];
    if (versionName is! String ||
        versionName.trim().isEmpty ||
        versionCode is! int ||
        versionCode <= 0 ||
        minimum is! int ||
        minimum < 0 ||
        minimum > versionCode ||
        apkUrl is! String ||
        digest is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(digest) ||
        size is! int ||
        size <= 0 ||
        size > 1024 * 1024 * 1024 ||
        releaseDate is! String ||
        DateTime.tryParse(releaseDate) == null ||
        notes is! List ||
        notes.any((note) => note is! String) ||
        mandatory is! bool) {
      throw const FormatException(
        'The update manifest is incomplete or invalid.',
      );
    }
    final uri = Uri.tryParse(apkUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('Update downloads must use HTTPS.');
    }
    final signature = json['signature'];
    if (_publicKey.isEmpty || signature is! String) {
      throw const FormatException(
        'A trusted update signing key is not configured.',
      );
    }
    final unsigned = Map<String, dynamic>.from(json)..remove('signature');
    final canonical = _canonicalJson(unsigned);
    final keyBytes = decodeKey(_publicKey);
    final sigBytes = decodeKey(signature);
    final verified =
        await _installer.invokeMethod<bool>('verifyManifestSignature', {
          'canonical': canonical,
          'signature': base64.encode(sigBytes),
          'publicKey': base64.encode(keyBytes),
        }) ??
        false;
    if (!verified) {
      throw const FormatException('The update signature is not trusted.');
    }
    return UpdateManifest(
      versionName: versionName,
      versionCode: versionCode,
      minimumVersionCode: minimum,
      apkUrl: apkUrl,
      sha256: digest.toLowerCase(),
      fileSize: size,
      title: json['title'] is String
          ? json['title'] as String
          : 'Veralume update',
      message: json['message'] is String ? json['message'] as String : '',
      releaseDate: releaseDate,
      notes: List<String>.from(notes),
      mandatory: mandatory,
    );
  }

  static Uint8List decodeKey(String value) {
    final normalized = value
        .replaceAll(RegExp(r'-----[^-]+-----'), '')
        .replaceAll(RegExp(r'\s'), '');
    try {
      return Uint8List.fromList(base64.decode(normalized));
    } on FormatException {
      return Uint8List.fromList(
        List<int>.generate(
          normalized.length ~/ 2,
          (i) => int.parse(normalized.substring(i * 2, i * 2 + 2), radix: 16),
        ),
      );
    }
  }
}

String _canonicalJson(Object? value) {
  if (value is Map) {
    final keys = value.keys.map((key) => key.toString()).toList()..sort();
    return '{${keys.map((key) => '${jsonEncode(key)}:${_canonicalJson(value[key])}').join(',')}}';
  }
  if (value is List) return '[${value.map(_canonicalJson).join(',')}]';
  return jsonEncode(value);
}

Future<http.StreamedResponse> _sendHttps(
  http.Client client,
  Uri uri, {
  Duration timeout = const Duration(seconds: 12),
}) async {
  var current = uri;
  if (current.scheme != 'https') {
    throw const FormatException('Update requests must use HTTPS.');
  }
  for (var redirects = 0; redirects <= 5; redirects++) {
    final request = http.Request('GET', current)..followRedirects = false;
    final response = await client.send(request).timeout(timeout);
    if (response.statusCode < 300 || response.statusCode >= 400) {
      return response;
    }
    final location = response.headers['location'];
    await response.stream.listen((_) {}).cancel();
    if (location == null || redirects == 5) {
      throw const HttpException(
        'The secure download redirected too many times.',
      );
    }
    current = current.resolve(location);
    if (current.scheme != 'https' || current.host.isEmpty) {
      throw const FormatException('Update redirects must remain on HTTPS.');
    }
  }
  throw const HttpException('The secure download redirected too many times.');
}

Future<Uint8List> _readResponse(
  http.StreamedResponse response, {
  required int maxBytes,
  Duration timeout = const Duration(seconds: 20),
}) async {
  final bytes = <int>[];
  var length = 0;
  await for (final chunk in response.stream.timeout(timeout)) {
    length += chunk.length;
    if (length > maxBytes) {
      throw const HttpException('The update manifest is too large.');
    }
    bytes.addAll(chunk);
  }
  return Uint8List.fromList(bytes);
}

class _DigestSink implements Sink<Digest> {
  Digest? _digest;
  Digest get value =>
      _digest ?? (throw StateError('No SHA-256 digest was produced.'));
  @override
  void add(Digest data) => _digest = data;
  @override
  void close() {}
}

class SmartUpdateService {
  SmartUpdateService(this.prefs);
  final SharedPreferences prefs;
  static bool get configured {
    final uri = Uri.tryParse(_manifestUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) return false;
    try {
      return UpdateManifest.decodeKey(_publicKey).length >= 128;
    } catch (_) {
      return false;
    }
  }

  static const autoKey = 'smart_update_auto';
  static const wifiKey = 'smart_update_wifi_only';
  static const notificationKey = 'smart_update_notifications';
  static const frequencyKey = 'smart_update_frequency_hours';

  static Future<void> _requireNetwork({required bool wifiOnly}) async {
    final networks = await Connectivity().checkConnectivity();
    if (networks.contains(ConnectivityResult.none)) {
      throw StateError('No internet connection. Connect and try again.');
    }
    if (wifiOnly && !networks.contains(ConnectivityResult.wifi)) {
      throw StateError(
        'Wi-Fi-only mode is on. Connect to Wi-Fi or turn it off to use mobile data.',
      );
    }
  }

  Future<void> setAutomaticChecks(bool enabled) async {
    await prefs.setBool(autoKey, enabled);
    if (kIsWeb || !Platform.isAndroid) return;
    await _installer.invokeMethod<void>('scheduleBackgroundChecks', {
      'enabled': enabled && configured,
      'url': _manifestUrl,
      'publicKey': base64.encode(UpdateManifest.decodeKey(_publicKey)),
      'intervalHours': prefs.getInt(frequencyKey) ?? 24,
      'wifiOnly': prefs.getBool(wifiKey) ?? false,
    });
  }

  Future<UpdateManifest?> check({bool wifiOnly = false}) async {
    if (!configured) {
      throw StateError('Updates are not configured for this build yet.');
    }
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError('APK updates are available on Android only.');
    }
    await _requireNetwork(wifiOnly: wifiOnly);
    final client = http.Client();
    late http.StreamedResponse response;
    late Uint8List bodyBytes;
    try {
      response = await _sendHttps(client, Uri.parse(_manifestUrl));
      if (response.statusCode != 200 ||
          response.request?.url.scheme != 'https') {
        throw const HttpException('Could not retrieve the update manifest.');
      }
      bodyBytes = await _readResponse(response, maxBytes: 256 * 1024);
    } on TimeoutException {
      throw StateError('The update check timed out. Check your connection.');
    } on SocketException {
      throw StateError('Could not connect to the update service. Try again.');
    } on http.ClientException {
      throw StateError('Could not connect to the update service. Try again.');
    } finally {
      client.close();
    }
    final body = utf8.decode(bodyBytes);
    final value = jsonDecode(body);
    if (value is! Map<String, dynamic>) {
      throw const FormatException('Invalid update manifest.');
    }
    final manifest = await UpdateManifest.parse(value);
    final installedCode =
        await _installer.invokeMethod<int>('installedVersionCode') ?? 0;
    await prefs.setString(
      'smart_update_last_check',
      DateTime.now().toIso8601String(),
    );
    await prefs.setString('smart_update_manifest_cache', body);
    return isNewerUpdateVersion(manifest.versionCode, installedCode)
        ? manifest
        : null;
  }

  Future<File> download(
    UpdateManifest update, {
    bool wifiOnly = false,
    void Function(double)? onProgress,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      throw UnsupportedError('APK updates are available on Android only.');
    }
    await _requireNetwork(wifiOnly: wifiOnly);
    final client = http.Client();
    _activeClient = client;
    late http.StreamedResponse response;
    try {
      response = await _sendHttps(
        client,
        Uri.parse(update.apkUrl),
        timeout: const Duration(seconds: 30),
      );
    } catch (_) {
      client.close();
      _activeClient = null;
      rethrow;
    }
    if (response.statusCode != 200 || response.request?.url.scheme != 'https') {
      client.close();
      _activeClient = null;
      throw HttpException('APK download failed (${response.statusCode}).');
    }
    final contentLength = int.tryParse(
      response.headers['content-length'] ?? '',
    );
    if (contentLength != null && contentLength != update.fileSize) {
      client.close();
      _activeClient = null;
      throw const HttpException('The APK size does not match the update info.');
    }
    final temp = await getTemporaryDirectory();
    final partial = File('${temp.path}/veralume-${update.versionCode}.part');
    late IOSink out;
    try {
      out = partial.openWrite();
    } catch (_) {
      client.close();
      _activeClient = null;
      rethrow;
    }
    var received = 0;
    try {
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 30),
      )) {
        received += chunk.length;
        if (received > update.fileSize) {
          throw const HttpException('APK is larger than expected.');
        }
        out.add(chunk);
        onProgress?.call(received / update.fileSize);
      }
      await out.flush();
      await out.close();
      final digestSink = _DigestSink();
      final digestInput = sha256.startChunkedConversion(digestSink);
      await for (final chunk in partial.openRead()) {
        digestInput.add(chunk);
      }
      digestInput.close();
      if (received != update.fileSize ||
          digestSink.value.toString() != update.sha256) {
        throw const HttpException('APK size or SHA-256 verification failed.');
      }
      final target = File('${temp.path}/veralume-${update.versionCode}.apk');
      if (await target.exists()) await target.delete();
      final verified = await partial.rename(target.path);
      final packageOk =
          await _installer.invokeMethod<bool>('verifyUpdateApk', {
            'path': verified.path,
            'versionCode': update.versionCode,
          }) ??
          false;
      if (!packageOk) {
        await verified.delete();
        throw const FormatException(
          'APK package or signing certificate does not match this installation.',
        );
      }
      await prefs.setInt('smart_update_downloaded_version', update.versionCode);
      return verified;
    } on TimeoutException {
      await out.close();
      if (await partial.exists()) await partial.delete();
      throw StateError(
        'The download stalled. Check your connection and retry.',
      );
    } on SocketException {
      await out.close();
      if (await partial.exists()) await partial.delete();
      throw StateError(
        'The download was interrupted. Check your connection and retry.',
      );
    } catch (_) {
      await out.close();
      if (await partial.exists()) await partial.delete();
      rethrow;
    } finally {
      client.close();
      if (identical(_activeClient, client)) _activeClient = null;
    }
  }

  void cancelDownload() => _activeClient?.close();

  http.Client? _activeClient;

  Future<bool> install(File apk) async {
    final canInstall =
        await _installer.invokeMethod<bool>('canInstallApk') ?? false;
    if (!canInstall) {
      await _installer.invokeMethod<void>('openInstallSettings');
      return false;
    }
    await _installer.invokeMethod<void>('installVerifiedApk', {
      'path': apk.path,
    });
    return true;
  }
}
