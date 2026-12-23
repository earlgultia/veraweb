import 'dart:convert';
import 'dart:math' as math;

import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

class SamSamConversation {
  const SamSamConversation({
    required this.id,
    required this.title,
    required this.messages,
    required this.updatedAt,
  });

  final String id, title;
  final List<Map<String, String>> messages;
  final DateTime updatedAt;

  factory SamSamConversation.fromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['messages_json'] as String) as List<dynamic>;
    return SamSamConversation(
      id: row['id'] as String,
      title: row['title'] as String,
      messages: decoded
          .whereType<Map<String, dynamic>>()
          .map(
            (message) => {
              'role': message['role'] as String? ?? 'user',
              'content': message['content'] as String? ?? '',
            },
          )
          .toList(),
      updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
    );
  }
}

class SamSamDiaryNote {
  const SamSamDiaryNote({
    required this.id,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
  });

  final int id;
  final String content;
  final DateTime createdAt, updatedAt;

  factory SamSamDiaryNote.fromRow(Map<String, Object?> row) =>
      SamSamDiaryNote(
        id: row['id'] as int,
        content: row['content'] as String,
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
      );
}

class SamSamDiaryRepository {
  SamSamDiaryRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  Future<Database> get _db async => _database.database;

  Future<List<SamSamConversation>> conversations() async =>
      (await (await _db).query(
        'sam_sam_conversations',
        orderBy: 'updated_at DESC',
      )).map(SamSamConversation.fromRow).toList();

  Future<SamSamConversation?> conversation(String id) async {
    final rows = await (await _db).query(
      'sam_sam_conversations',
      where: 'id=?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : SamSamConversation.fromRow(rows.first);
  }

  Future<String> saveConversation({
    String? id,
    required List<Map<String, String>> messages,
  }) async {
    final relevant = messages
        .where((message) =>
            (message['content']?.trim().isNotEmpty ?? false) &&
            (message['role'] == 'user' || message['role'] == 'assistant'))
        .toList();
    if (relevant.isEmpty) return id ?? '';
    final now = DateTime.now().toUtc().toIso8601String();
    final conversationId = id ??
        'sam-${DateTime.now().microsecondsSinceEpoch}-'
            '${math.Random().nextInt(1 << 24).toRadixString(16)}';
    final title = relevant
        .firstWhere(
          (message) => message['role'] == 'user',
          orElse: () => relevant.first,
        )['content']!
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    final clippedTitle = title.length > 72 ? '${title.substring(0, 69)}…' : title;
    await (await _db).insert(
      'sam_sam_conversations',
      {
        'id': conversationId,
        'title': clippedTitle,
        'messages_json': jsonEncode(relevant),
        'created_at': now,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return conversationId;
  }

  Future<void> deleteConversation(String id) async => (await _db).delete(
    'sam_sam_conversations',
    where: 'id=?',
    whereArgs: [id],
  );

  Future<List<SamSamDiaryNote>> notes() async =>
      (await (await _db).query(
        'sam_sam_diary_notes',
        orderBy: 'updated_at DESC',
      )).map(SamSamDiaryNote.fromRow).toList();

  Future<void> saveNote({int? id, required String content}) async {
    final text = content.trim();
    if (text.isEmpty) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final values = <String, Object?>{'content': text, 'updated_at': now};
    if (id == null) {
      values['created_at'] = now;
      await (await _db).insert('sam_sam_diary_notes', values);
    } else {
      await (await _db).update(
        'sam_sam_diary_notes',
        values,
        where: 'id=?',
        whereArgs: [id],
      );
    }
  }

  Future<void> deleteNote(int id) async => (await _db).delete(
    'sam_sam_diary_notes',
    where: 'id=?',
    whereArgs: [id],
  );
}
