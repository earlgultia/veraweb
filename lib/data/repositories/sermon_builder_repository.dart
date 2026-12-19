import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../database/app_database.dart';

class SermonBuilderRepository {
  SermonBuilderRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance,
      _connection = null;
  SermonBuilderRepository.withConnection(this._connection)
    : _database = AppDatabase.instance;

  final AppDatabase _database;
  final Database? _connection;
  Future<Database> get _db async => _connection ?? await _database.database;
  static const _templates = <(String, String, String, List<String>)>[
    (
      'Expository Sermon',
      'Expository',
      'Explain a passage in its context and follow its message.',
      [
        'Opening and setting',
        'Read the passage',
        'Observe the text',
        'Explain the main truth',
        'Apply the passage',
        'Conclusion and prayer',
      ],
    ),
    (
      'Topical Sermon',
      'Topical',
      'Explore a theme through selected Scripture passages.',
      [
        'Introduce the need',
        'Define the theme',
        'Scripture and point 1',
        'Scripture and point 2',
        'Practical response',
        'Closing',
      ],
    ),
    (
      'Textual Sermon',
      'Textual',
      'Build the message around the structure of a short passage.',
      [
        'Read the text',
        'Explain its setting',
        'Point 1',
        'Point 2',
        'Point 3',
        'Application',
      ],
    ),
    (
      'Narrative Sermon',
      'Narrative',
      'Trace a biblical story and its turning points.',
      [
        'Introduce the story',
        'Setting and characters',
        'Conflict',
        'Turning point',
        'Resolution',
        'What the story invites us to do',
      ],
    ),
    (
      'Evangelistic Sermon',
      'Expository',
      'Prepare a Scripture-led message about the good news.',
      [
        'Opening',
        'God and humanity',
        'The need for rescue',
        'Jesus and the good news',
        'Invitation to respond',
        'Prayer',
      ],
    ),
    (
      'Youth Sermon',
      'Topical',
      'Connect Scripture with the questions young people face.',
      [
        'Opening question',
        'Read Scripture',
        'Main idea',
        'Everyday example',
        'Personal response',
        'Prayer',
      ],
    ),
    (
      'Devotional Message',
      'Textual',
      'Prepare a concise message for reflection and practice.',
      [
        'Read and observe',
        'Key truth',
        'Personal reflection',
        'One practical step',
        'Prayer',
      ],
    ),
    (
      'Thanksgiving Message',
      'Narrative',
      'Reflect on gratitude through Scripture and testimony.',
      [
        'Opening gratitude',
        'Remember God’s faithfulness',
        'Scripture reflection',
        'Practice gratitude',
        'Prayer',
      ],
    ),
    (
      'Revival Message',
      'Expository',
      'Invite renewed attention to Scripture, repentance, and hope.',
      [
        'Opening',
        'Scripture and context',
        'Call to return',
        'Promise and hope',
        'Response',
        'Prayer',
      ],
    ),
    (
      'Funeral Message',
      'Textual',
      'Prepare a gentle Scripture-centered message of comfort.',
      [
        'Welcome and remembrance',
        'Read Scripture',
        'Comfort and hope',
        'Words for those grieving',
        'Prayer',
      ],
    ),
  ];

  String _id(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${math.Random().nextInt(1 << 20).toRadixString(16)}';
  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> ensureTemplates() async {
    final db = await _db;
    final batch = db.batch();
    final now = _now();
    for (var i = 0; i < _templates.length; i++) {
      final template = _templates[i];
      batch.insert('sermon_templates', {
        'id': 'builtin-sermon-template-$i',
        'title': template.$1,
        'sermon_type': template.$2,
        'description': template.$3,
        'outline_json': jsonEncode(template.$4),
        'is_custom': 0,
        'created_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<Map<String, int>> dashboardStats() async {
    final db = await _db;
    Future<int> count(String sql) async =>
        Sqflite.firstIntValue(await db.rawQuery(sql)) ?? 0;
    return {
      'sermons': await count(
        'SELECT count(*) FROM sermons WHERE is_archived=0',
      ),
      'drafts': await count(
        "SELECT count(*) FROM sermons WHERE status='Draft' AND is_archived=0",
      ),
      'in_progress': await count(
        "SELECT count(*) FROM sermons WHERE status='In Progress' AND is_archived=0",
      ),
      'ready': await count(
        "SELECT count(*) FROM sermons WHERE status='Ready to Preach' AND is_archived=0",
      ),
      'scriptures': await count('SELECT count(*) FROM sermon_scriptures'),
      'illustrations': await count('SELECT count(*) FROM sermon_illustrations'),
      'presentations': await count('SELECT count(*) FROM sermon_slides'),
      'exports': await count('SELECT count(*) FROM sermon_exports'),
    };
  }

  Future<List<Map<String, Object?>>> sermons({
    String query = '',
    String status = 'All',
    String category = 'All',
    bool archived = false,
  }) async {
    final filters = <String>['is_archived=?'];
    final args = <Object?>[archived ? 1 : 0];
    if (status != 'All') {
      filters.add('status=?');
      args.add(status);
    }
    if (category != 'All') {
      filters.add('category=?');
      args.add(category);
    }
    if (query.trim().isNotEmpty) {
      filters.add(
        '(title LIKE ? OR main_scripture LIKE ? OR theme LIKE ? OR key_message LIKE ?)',
      );
      final pattern = '%${query.trim()}%';
      args.addAll([pattern, pattern, pattern, pattern]);
    }
    return (await _db).query(
      'sermons',
      where: filters.join(' AND '),
      whereArgs: args,
      orderBy: 'is_favorite DESC, updated_at DESC',
    );
  }

  Future<Map<String, Object?>?> sermon(String id) async {
    final rows = await (await _db).query(
      'sermons',
      where: 'id=?',
      whereArgs: [id],
      limit: 1,
    );
    return rows.firstOrNull;
  }

  Future<String> createSermon({String title = 'Untitled sermon'}) async {
    final now = _now();
    final id = _id('sermon');
    await (await _db).insert('sermons', {
      'id': id,
      'title': title.trim().isEmpty ? 'Untitled sermon' : title.trim(),
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<String> createFromTemplate(Map<String, Object?> template) async {
    final id = await createSermon(title: template['title'] as String);
    final now = _now();
    final outline = (jsonDecode(template['outline_json']! as String) as List)
        .whereType<String>()
        .toList();
    final db = await _db;
    await db.update(
      'sermons',
      {'sermon_type': template['sermon_type'], 'status': 'In Progress'},
      where: 'id=?',
      whereArgs: [id],
    );
    await db.transaction((txn) async {
      for (var i = 0; i < outline.length; i++) {
        await txn.insert('sermon_outline_items', {
          'id': _id('outline'),
          'sermon_id': id,
          'section_type': i == 0
              ? 'introduction'
              : i == outline.length - 1
              ? 'conclusion'
              : 'point',
          'title': outline[i],
          'sort_order': i,
          'created_at': now,
          'updated_at': now,
        });
      }
    });
    return id;
  }

  Future<void> saveSermon(String id, Map<String, Object?> fields) async {
    const allowed = {
      'title',
      'description',
      'main_scripture',
      'sermon_type',
      'category',
      'target_audience',
      'language',
      'estimated_minutes',
      'preaching_date',
      'occasion',
      'theme',
      'objective',
      'key_message',
      'manuscript',
      'status',
      'collection_id',
      'is_favorite',
      'is_archived',
    };
    final values = Map<String, Object?>.fromEntries(
      fields.entries.where((entry) => allowed.contains(entry.key)),
    )..['updated_at'] = _now();
    await (await _db).update('sermons', values, where: 'id=?', whereArgs: [id]);
  }

  Future<void> deleteSermon(String id) async =>
      (await _db).delete('sermons', where: 'id=?', whereArgs: [id]);

  Future<String> duplicateSermon(String id) async {
    final source = await sermon(id);
    if (source == null) throw StateError('Sermon was not found.');
    final newId = await createSermon(title: '${source['title']} (copy)');
    final db = await _db;
    await db.transaction((txn) async {
      final fields = Map<String, Object?>.from(source)
        ..remove('id')
        ..remove('created_at')
        ..remove('updated_at')
        ..['title'] = '${source['title']} (copy)'
        ..['status'] = 'Draft'
        ..['is_favorite'] = 0
        ..['is_archived'] = 0
        ..['updated_at'] = _now();
      await txn.update('sermons', fields, where: 'id=?', whereArgs: [newId]);
      final outlines = await txn.query(
        'sermon_outline_items',
        where: 'sermon_id=?',
        whereArgs: [id],
        orderBy: 'sort_order',
      );
      final remapped = <String, String>{};
      for (final item in outlines) {
        remapped[item['id']! as String] = _id('outline');
      }
      final pending = List<Map<String, Object?>>.from(outlines);
      final inserted = <String>{};
      while (pending.isNotEmpty) {
        final ready = pending.where((item) {
          final parentId = item['parent_id'] as String?;
          return parentId == null || inserted.contains(parentId);
        }).toList();
        if (ready.isEmpty)
          throw StateError('Sermon outline contains a parent cycle.');
        for (final item in ready) {
          await txn.insert('sermon_outline_items', {
            ...item,
            'id': remapped[item['id']]!,
            'sermon_id': newId,
            'parent_id': remapped[item['parent_id']],
            'created_at': _now(),
            'updated_at': _now(),
          });
          inserted.add(item['id']! as String);
          pending.remove(item);
        }
      }
      final scriptures = await txn.query(
        'sermon_scriptures',
        where: 'sermon_id=?',
        whereArgs: [id],
      );
      for (final scripture in scriptures) {
        await txn.insert('sermon_scriptures', {
          ...scripture,
          'id': _id('passage'),
          'sermon_id': newId,
          'outline_item_id': remapped[scripture['outline_item_id']],
        });
      }
      final slides = await txn.query(
        'sermon_slides',
        where: 'sermon_id=?',
        whereArgs: [id],
        orderBy: 'sort_order',
      );
      for (final slide in slides) {
        await txn.insert('sermon_slides', {
          ...slide,
          'id': _id('slide'),
          'sermon_id': newId,
          'created_at': _now(),
          'updated_at': _now(),
        });
      }
    });
    return newId;
  }

  Future<List<Map<String, Object?>>> outline(String sermonId) async =>
      (await _db).query(
        'sermon_outline_items',
        where: 'sermon_id=?',
        whereArgs: [sermonId],
        orderBy: 'sort_order, created_at',
      );

  Future<String> addOutlineItem(
    String sermonId, {
    String title = 'New section',
    String type = 'point',
    String? parentId,
  }) async {
    final db = await _db;
    final siblings = await db.query(
      'sermon_outline_items',
      columns: ['sort_order'],
      where: 'sermon_id=? AND parent_id IS ?',
      whereArgs: [sermonId, parentId],
      orderBy: 'sort_order DESC',
      limit: 1,
    );
    final id = _id('outline');
    final now = _now();
    await db.insert('sermon_outline_items', {
      'id': id,
      'sermon_id': sermonId,
      'parent_id': parentId,
      'section_type': type,
      'title': title,
      'sort_order': siblings.isEmpty
          ? 0
          : (siblings.first['sort_order']! as int) + 1,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<void> updateOutlineItem(String id, Map<String, Object?> values) async {
    const allowed = {
      'title',
      'content',
      'section_type',
      'speaker_reminder',
      'parent_id',
    };
    await (await _db).update(
      'sermon_outline_items',
      {
        ...Map<String, Object?>.fromEntries(
          values.entries.where((e) => allowed.contains(e.key)),
        ),
        'updated_at': _now(),
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> deleteOutlineItem(String id) async => (await _db).delete(
    'sermon_outline_items',
    where: 'id=?',
    whereArgs: [id],
  );

  Future<void> reorderOutline(String sermonId, List<String> orderedIds) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var index = 0; index < orderedIds.length; index++) {
        await txn.update(
          'sermon_outline_items',
          {'sort_order': index, 'updated_at': _now()},
          where: 'id=? AND sermon_id=?',
          whereArgs: [orderedIds[index], sermonId],
        );
      }
    });
  }

  Future<List<Map<String, Object?>>> scriptures(String sermonId) async =>
      (await _db).query(
        'sermon_scriptures',
        where: 'sermon_id=?',
        whereArgs: [sermonId],
        orderBy: 'sort_order, created_at',
      );

  Future<String> addScripture(
    String sermonId,
    Map<String, Object?> passage,
  ) async {
    final id = _id('passage');
    final existing = await scriptures(sermonId);
    await (await _db).insert('sermon_scriptures', {
      'id': id,
      'sermon_id': sermonId,
      'version_id': passage['version_id'],
      'book_id': passage['book_id'],
      'book_order': passage['book_order'],
      'book_name': passage['book_name'],
      'chapter': passage['chapter'],
      'start_verse': passage['start_verse'],
      'end_verse': passage['end_verse'],
      'role': passage['role'] ?? 'Supporting',
      'explanation': passage['explanation'] ?? '',
      'outline_item_id': passage['outline_item_id'],
      'sort_order': existing.length,
      'created_at': _now(),
    });
    return id;
  }

  Future<void> updateScripture(String id, Map<String, Object?> values) async =>
      (await _db).update(
        'sermon_scriptures',
        values,
        where: 'id=?',
        whereArgs: [id],
      );

  Future<void> deleteScripture(String id) async =>
      (await _db).delete('sermon_scriptures', where: 'id=?', whereArgs: [id]);

  Future<List<Map<String, Object?>>> slides(String sermonId) async =>
      (await _db).query(
        'sermon_slides',
        where: 'sermon_id=?',
        whereArgs: [sermonId],
        orderBy: 'sort_order',
      );

  Future<String> addSlide(String sermonId, {String type = 'Main Point'}) async {
    final all = await slides(sermonId);
    final id = _id('slide');
    final now = _now();
    await (await _db).insert('sermon_slides', {
      'id': id,
      'sermon_id': sermonId,
      'slide_type': type,
      'title': 'New slide',
      'sort_order': all.length,
      'created_at': now,
      'updated_at': now,
    });
    return id;
  }

  Future<void> saveSlide(String id, Map<String, Object?> values) async {
    const allowed = {
      'slide_type',
      'title',
      'content',
      'theme',
      'font_size',
      'alignment',
      'speaker_notes',
    };
    await (await _db).update(
      'sermon_slides',
      {
        ...Map<String, Object?>.fromEntries(
          values.entries.where((entry) => allowed.contains(entry.key)),
        ),
        'updated_at': _now(),
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> reorderSlides(String sermonId, List<String> ids) async {
    final db = await _db;
    await db.transaction((txn) async {
      for (var i = 0; i < ids.length; i++) {
        await txn.update(
          'sermon_slides',
          {'sort_order': i},
          where: 'id=? AND sermon_id=?',
          whereArgs: [ids[i], sermonId],
        );
      }
    });
  }

  Future<void> deleteSlide(String id) async =>
      (await _db).delete('sermon_slides', where: 'id=?', whereArgs: [id]);

  Future<List<Map<String, Object?>>> collections() async =>
      (await _db).query('sermon_collections', orderBy: 'name COLLATE NOCASE');

  Future<String> addCollection(String name) async {
    final id = _id('collection');
    await (await _db).insert('sermon_collections', {
      'id': id,
      'name': name.trim(),
      'created_at': _now(),
      'updated_at': _now(),
    });
    return id;
  }

  Future<void> renameCollection(String id, String name) async =>
      (await _db).update(
        'sermon_collections',
        {'name': name.trim(), 'updated_at': _now()},
        where: 'id=?',
        whereArgs: [id],
      );

  Future<void> deleteCollection(String id) async =>
      (await _db).delete('sermon_collections', where: 'id=?', whereArgs: [id]);

  Future<List<Map<String, Object?>>> templates() async {
    await ensureTemplates();
    return (await _db).query(
      'sermon_templates',
      orderBy: 'is_custom, title COLLATE NOCASE',
    );
  }

  Future<void> toggleFavorite(String id, bool value) async =>
      saveSermon(id, {'is_favorite': value ? 1 : 0});

  Future<void> archive(String id, bool value) async =>
      saveSermon(id, {'is_archived': value ? 1 : 0});

  Future<void> linkLibraryItem({
    required String table,
    required String sermonId,
    required String itemId,
    String? outlineItemId,
  }) async {
    final isIllustration = table == 'sermon_illustration_links';
    if (!isIllustration && table != 'sermon_insight_links')
      throw ArgumentError.value(table, 'table');
    final idColumn = isIllustration ? 'illustration_id' : 'insight_id';
    final db = await _db;
    final existing = await db.query(
      table,
      where: 'sermon_id=? AND $idColumn=? AND outline_item_id IS ?',
      whereArgs: [sermonId, itemId, outlineItemId],
      limit: 1,
    );
    if (existing.isEmpty)
      await db.insert(table, {
        'id': _id('link'),
        'sermon_id': sermonId,
        idColumn: itemId,
        'outline_item_id': outlineItemId,
        'created_at': _now(),
      });
  }

  Future<List<Map<String, Object?>>> linkedLibraryItems({
    required String table,
    required String sermonId,
  }) async {
    final isIllustration = table == 'sermon_illustration_links';
    if (!isIllustration && table != 'sermon_insight_links') {
      throw ArgumentError.value(table, 'table');
    }
    final itemTable = isIllustration
        ? 'sermon_illustrations'
        : 'sermon_insights';
    final idColumn = isIllustration ? 'illustration_id' : 'insight_id';
    return (await _db).rawQuery(
      'SELECT item.* FROM $table link JOIN $itemTable item ON item.id=link.$idColumn WHERE link.sermon_id=? ORDER BY item.updated_at DESC',
      [sermonId],
    );
  }

  Future<void> unlinkLibraryItem({
    required String table,
    required String sermonId,
    required String itemId,
  }) async {
    final isIllustration = table == 'sermon_illustration_links';
    if (!isIllustration && table != 'sermon_insight_links') {
      throw ArgumentError.value(table, 'table');
    }
    final idColumn = isIllustration ? 'illustration_id' : 'insight_id';
    await (await _db).delete(
      table,
      where: 'sermon_id=? AND $idColumn=?',
      whereArgs: [sermonId, itemId],
    );
  }

  Future<List<Map<String, Object?>>> library(
    String table, {
    String query = '',
  }) async {
    if (!{'sermon_illustrations', 'sermon_insights'}.contains(table))
      throw ArgumentError.value(table, 'table');
    if (query.trim().isEmpty)
      return (await _db).query(table, orderBy: 'updated_at DESC');
    final pattern = '%${query.trim()}%';
    final where = table == 'sermon_illustrations'
        ? 'title LIKE ? OR description LIKE ? OR reflection LIKE ? OR tags LIKE ? OR related_scripture LIKE ?'
        : 'title LIKE ? OR reflection LIKE ? OR tags LIKE ? OR bible_reference LIKE ? OR observation LIKE ?';
    return (await _db).query(
      table,
      where: where,
      whereArgs: [pattern, pattern, pattern, pattern, pattern],
      orderBy: 'updated_at DESC',
    );
  }

  Future<String> saveLibraryItem(
    String table,
    Map<String, Object?> values, {
    String? id,
  }) async {
    if (!{'sermon_illustrations', 'sermon_insights'}.contains(table))
      throw ArgumentError.value(table, 'table');
    final itemId =
        id ?? _id(table == 'sermon_insights' ? 'insight' : 'illustration');
    final now = _now();
    final record = <String, Object?>{
      'id': itemId,
      ...values,
      'updated_at': now,
    };
    if (id == null) record['created_at'] = now;
    final db = await _db;
    if (id == null) {
      await db.insert(table, record);
    } else {
      await db.update(
        table,
        record
          ..remove('id')
          ..remove('created_at'),
        where: 'id=?',
        whereArgs: [id],
      );
    }
    return itemId;
  }

  Future<void> deleteLibraryItem(String table, String id) async {
    if (!{'sermon_illustrations', 'sermon_insights'}.contains(table))
      throw ArgumentError.value(table, 'table');
    await (await _db).delete(table, where: 'id=?', whereArgs: [id]);
  }

  Future<String> createBackup() async {
    final db = await _db;
    const tables = [
      'sermon_collections',
      'sermons',
      'sermon_outline_items',
      'sermon_scriptures',
      'sermon_illustrations',
      'sermon_illustration_links',
      'sermon_insights',
      'sermon_insight_links',
      'sermon_slides',
      'sermon_templates',
      'sermon_exports',
    ];
    final data = <String, Object?>{
      'format': 'veralume-sermon-backup',
      'version': 1,
      'created_at': _now(),
    };
    for (final table in tables) {
      data[table] = await db.query(table);
    }
    final directory = Directory(
      path.join(await getDatabasesPath(), 'sermon_backups'),
    );
    await directory.create(recursive: true);
    final file = File(
      path.join(
        directory.path,
        'sermons-${DateTime.now().millisecondsSinceEpoch}.json',
      ),
    );
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
      flush: true,
    );
    return file.path;
  }

  Future<List<File>> backups() async {
    final directory = Directory(
      path.join(await getDatabasesPath(), 'sermon_backups'),
    );
    if (!await directory.exists()) return [];
    final files = await directory
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.json'))
        .cast<File>()
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> restoreBackup(File file) async {
    final decoded = jsonDecode(await file.readAsString());
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != 'veralume-sermon-backup' ||
        decoded['version'] != 1) {
      throw const FormatException(
        'This is not a supported Veralume sermon backup.',
      );
    }
    const childFirst = [
      'sermon_exports',
      'sermon_slides',
      'sermon_insight_links',
      'sermon_illustration_links',
      'sermon_scriptures',
      'sermon_outline_items',
      'sermons',
      'sermon_collections',
      'sermon_insights',
      'sermon_illustrations',
      'sermon_templates',
    ];
    for (final table in childFirst) {
      if (decoded[table] is! List ||
          (decoded[table] as List).any((row) => row is! Map)) {
        throw FormatException('The backup is missing valid $table records.');
      }
    }
    final db = await _db;
    await db.transaction((txn) async {
      for (final table in childFirst) {
        await txn.delete(table);
      }
      for (final table in childFirst.reversed) {
        for (final row in (decoded[table] as List).cast<Map>()) {
          await txn.insert(
            table,
            row.cast<String, Object?>(),
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
    });
  }

  Future<void> recordExport({
    required String? sermonId,
    required String title,
    required String type,
    required String filePath,
  }) async => (await _db).insert('sermon_exports', {
    'id': _id('export'),
    'sermon_id': sermonId,
    'title': title,
    'export_type': type,
    'file_path': filePath,
    'created_at': _now(),
  });

  Future<List<Map<String, Object?>>> exports() async =>
      (await _db).query('sermon_exports', orderBy: 'created_at DESC');
}
