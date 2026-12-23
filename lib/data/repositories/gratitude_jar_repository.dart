import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';
import '../models/gratitude_entry.dart';

class GratitudeJarRepository {
  GratitudeJarRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;

  Future<Database> get _db async => _database.database;

  Future<List<GratitudeEntry>> entries() async => (await (await _db).query(
    'gratitude_entries',
    orderBy: 'gratitude_date DESC, created_at DESC',
  )).map(GratitudeEntry.fromRow).toList();

  Future<List<GratitudeEntry>> entriesForMonth(int year, int month) async {
    final start = DateTime(year, month);
    final end = DateTime(year, month + 1);
    String key(DateTime date) =>
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}';
    return (await (await _db).query(
      'gratitude_entries',
      where: 'gratitude_date >= ? AND gratitude_date < ?',
      whereArgs: ['${key(start)}-01', '${key(end)}-01'],
      orderBy: 'gratitude_date DESC, created_at DESC',
    )).map(GratitudeEntry.fromRow).toList();
  }

  Future<void> save({
    int? id,
    required DateTime date,
    required String content,
    String? scriptureReference,
  }) async {
    final text = content.trim();
    if (text.isEmpty) throw ArgumentError('Write something you are grateful for.');
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{
      'gratitude_date': _dateKey(date),
      'content': text,
      'scripture_reference': scriptureReference?.trim().isEmpty ?? true
          ? null
          : scriptureReference!.trim(),
      'updated_at': now,
    };
    if (id == null) {
      values['created_at'] = now;
      await (await _db).insert('gratitude_entries', values);
    } else {
      await (await _db).update(
        'gratitude_entries',
        values,
        where: 'id=?',
        whereArgs: [id],
      );
    }
  }

  Future<void> delete(int id) async => (await _db).delete(
    'gratitude_entries',
    where: 'id=?',
    whereArgs: [id],
  );

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}
