import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';

import '../repositories/bible_repository.dart';

class DailyVerseWidgetService {
  DailyVerseWidgetService._();

  static final instance = DailyVerseWidgetService._();
  static const _channel = MethodChannel('veralume/daily_verse_widget');

  bool get isSupported => !kIsWeb && Platform.isAndroid;

  Future<void> sync({
    required BibleRepository repository,
    required int versionId,
    required bool enabled,
    bool force = false,
  }) async {
    if (!isSupported) return;
    if (!enabled) {
      await _channel.invokeMethod<void>('setEnabled', false);
      return;
    }

    final stale = force ||
        (await _channel.invokeMethod<bool>(
              'needsRefresh',
              <String, Object>{'versionId': versionId},
            ) ??
            true);
    if (!stale) return;

    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final verses = await repository.dailyWordVerses(
      start,
      versionId: versionId,
    );
    final payload = <Map<String, String>>[
      for (var index = 0; index < verses.length; index++)
        <String, String>{
          'date': _dateKey(start.add(Duration(days: index))),
          'reference': verses[index].reference,
          'text': verses[index].text,
        },
    ];
    await _channel.invokeMethod<void>('update', <String, Object>{
      'versionId': versionId,
      'verses': payload,
    });
  }

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
