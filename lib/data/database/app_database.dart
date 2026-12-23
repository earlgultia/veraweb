import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();
  static final instance = AppDatabase._();
  Future<Database>? _databaseFuture;

  Future<Database> get database {
    final opening = _databaseFuture;
    if (opening != null) return opening;

    final next = _open();
    _databaseFuture = next;
    return next.catchError((Object error, StackTrace stackTrace) {
      if (identical(_databaseFuture, next)) _databaseFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  /// Ensures additive user-data tables exist without replacing Scripture data.
  /// Exposed for deterministic migrations and database-backed tests.
  Future<void> ensureUserSchema(Database db) => _createUserTables(db);

  Future<Database> _open() async {
    if (kIsWeb) return _openForWeb();
    final databaseDirectory = await getDatabasesPath();
    final target = p.join(databaseDirectory, 'veralume_v3.db');
    final previous = <String>[
      p.join(databaseDirectory, 'veralume_v2.db'),
      p.join(databaseDirectory, 'veralume_v1.db'),
    ];
    final readyMarker = File(p.join(databaseDirectory, 'veralume_v3.ready'));

    final targetExists = await File(target).exists();
    var alreadyValidated = false;
    if (targetExists) {
      try {
        alreadyValidated =
            await readyMarker.exists() &&
            await readyMarker.readAsString() == 'veralume-db-v3';
      } catch (_) {
        alreadyValidated = false;
      }
    }
    if (targetExists && !alreadyValidated && !await _hasBibleData(target)) {
      final recoveryPath = p.join(
        databaseDirectory,
        'veralume_v3_recovery_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      await File(target).rename(recoveryPath);
      if (await readyMarker.exists()) await readyMarker.delete();
      previous.insert(0, recoveryPath);
    }

    var isNewInstall = !await File(target).exists();
    if (isNewInstall) {
      await _installBundledBible(databaseDirectory, target);
    }
    late Database db;
    try {
      db = await _openDatabaseFile(target);
      if (!await _hasBibleRows(db)) {
        await db.close();
        throw StateError('The installed Bible database has no Bible content.');
      }
    } catch (_) {
      if (isNewInstall || await _hasBibleData(target)) rethrow;
      final recoveryPath = p.join(
        databaseDirectory,
        'veralume_v3_recovery_${DateTime.now().microsecondsSinceEpoch}.db',
      );
      await File(target).rename(recoveryPath);
      previous.insert(0, recoveryPath);
      if (await readyMarker.exists()) await readyMarker.delete();
      await _installBundledBible(databaseDirectory, target);
      isNewInstall = true;
      db = await _openDatabaseFile(target);
      if (!await _hasBibleRows(db)) {
        await db.close();
        throw StateError('The bundled Bible database has no Bible content.');
      }
    }
    if (isNewInstall) {
      for (final previousPath in previous) {
        if (await File(previousPath).exists()) {
          await _migrateUserData(previousPath, db);
          break;
        }
      }
    }
    final defaultFolderId = Sqflite.firstIntValue(
      await db.rawQuery('SELECT id FROM note_folders ORDER BY id LIMIT 1'),
    );
    if (defaultFolderId != null) {
      await db.update('notes', {
        'folder_id': defaultFolderId,
      }, where: 'folder_id IS NULL');
    }
    try {
      await readyMarker.writeAsString('veralume-db-v3', flush: true);
    } catch (_) {
      // The marker only avoids repeating the full integrity scan next launch.
    }
    return db;
  }

  Future<Database> _openForWeb() async {
    const databaseName = 'veralume_v3.db';
    final factory = databaseFactory;
    if (!await factory.databaseExists(databaseName)) {
      final bytes = await rootBundle.load('assets/data/veralume.db');
      await factory.writeDatabaseBytes(
        databaseName,
        bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
      );
    }
    final db = await openDatabase(
      databaseName,
      version: 1,
      onOpen: (database) async {
        await database.execute('PRAGMA foreign_keys=ON');
        await _createUserTables(database);
      },
    );
    if (!await _hasBibleRows(db)) {
      await db.close();
      throw StateError('The installed Bible database has no Bible content.');
    }
    return db;
  }

  Future<Database> _openDatabaseFile(String path) => openDatabase(
    path,
    version: 1,
    onOpen: (db) async {
      await db.execute('PRAGMA foreign_keys=ON');
      await _createUserTables(db);
    },
  );

  Future<bool> _hasBibleRows(Database db) async {
    try {
      for (final table in const ['bible_versions', 'books', 'verses']) {
        if ((await db.rawQuery('SELECT id FROM $table LIMIT 1')).isEmpty) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _installBundledBible(String directory, String target) async {
    final stagedPath = p.join(directory, 'veralume_v3.seed.tmp');
    final stagedFile = File(stagedPath);
    if (await stagedFile.exists()) await stagedFile.delete();

    try {
      final bytes = await rootBundle.load('assets/data/veralume.db');
      final bundledBytes = bytes.buffer.asUint8List(
        bytes.offsetInBytes,
        bytes.lengthInBytes,
      );
      await stagedFile.writeAsBytes(bundledBytes, flush: true);
      if (await stagedFile.length() != bytes.lengthInBytes ||
          !await _hasBibleData(stagedPath)) {
        throw StateError(
          'The bundled Bible database failed its integrity check.',
        );
      }
      await stagedFile.rename(target);
    } catch (_) {
      if (await stagedFile.exists()) await stagedFile.delete();
      rethrow;
    }
  }

  Future<bool> _hasBibleData(String path) async {
    Database? candidate;
    try {
      candidate = await openDatabase(
        path,
        readOnly: true,
        singleInstance: false,
      );
      final integrity = await candidate.rawQuery('PRAGMA quick_check');
      if (integrity.isEmpty || integrity.first.values.first != 'ok') {
        return false;
      }
      for (final table in const ['bible_versions', 'books', 'verses']) {
        final rows = await candidate.rawQuery(
          'SELECT count(*) AS row_count FROM $table',
        );
        if ((rows.first['row_count'] as int?) == null ||
            (rows.first['row_count'] as int) == 0) {
          return false;
        }
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      await candidate?.close();
    }
  }

  Future<void> _migrateUserData(String previousPath, Database target) async {
    Database? previous;
    try {
      previous = await openDatabase(previousPath, readOnly: true);
      for (final table in const [
        'bookmarks',
        'highlights',
        'notes',
        'reading_history',
        'memory_verses',
      ]) {
        try {
          final rows = await previous.rawQuery(
            '''SELECT x.*,bv.code legacy_version_code,b.book_order legacy_book_order,
               v.chapter_number legacy_chapter,v.verse_number legacy_verse
               FROM $table x JOIN verses v ON v.id=x.verse_id
               JOIN books b ON b.id=v.book_id
               JOIN bible_versions bv ON bv.id=v.version_id''',
          );
          await target.transaction((transaction) async {
            for (final row in rows) {
              final matches = await transaction.rawQuery(
                '''SELECT v.id FROM verses v JOIN books b ON b.id=v.book_id
                 JOIN bible_versions bv ON bv.id=v.version_id
                 WHERE bv.code=? AND b.book_order=? AND v.chapter_number=?
                 AND v.verse_number=? LIMIT 1''',
                [
                  row['legacy_version_code'],
                  row['legacy_book_order'],
                  row['legacy_chapter'],
                  row['legacy_verse'],
                ],
              );
              if (matches.isEmpty) continue;
              final migrated = Map<String, Object?>.from(row)
                ..remove('legacy_version_code')
                ..remove('legacy_book_order')
                ..remove('legacy_chapter')
                ..remove('legacy_verse')
                ..['verse_id'] = matches.first['id'];
              await transaction.insert(
                table,
                migrated,
                conflictAlgorithm: ConflictAlgorithm.ignore,
              );
            }
          });
        } catch (_) {
          // Recover every healthy table even if one legacy table is missing.
        }
      }
    } catch (_) {
      // A damaged legacy database must not prevent the new Bible from opening.
    } finally {
      await previous?.close();
    }
  }

  Future<void> _createUserTables(Database db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS bookmarks(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL UNIQUE REFERENCES verses(id), created_at TEXT NOT NULL)',
    );
    final bookmarkColumns = await db.rawQuery('PRAGMA table_info(bookmarks)');
    if (!bookmarkColumns.any((column) => column['name'] == 'sermon_title')) {
      await db.execute('ALTER TABLE bookmarks ADD COLUMN sermon_title TEXT');
    }
    if (!bookmarkColumns.any((column) => column['name'] == 'sermon_note')) {
      await db.execute('ALTER TABLE bookmarks ADD COLUMN sermon_note TEXT');
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS highlights(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL UNIQUE REFERENCES verses(id), color TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    final highlightColumns = await db.rawQuery('PRAGMA table_info(highlights)');
    if (!highlightColumns.any((column) => column['name'] == 'sermon_title')) {
      await db.execute('ALTER TABLE highlights ADD COLUMN sermon_title TEXT');
    }
    if (!highlightColumns.any((column) => column['name'] == 'sermon_note')) {
      await db.execute('ALTER TABLE highlights ADD COLUMN sermon_note TEXT');
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS note_folders(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL COLLATE NOCASE UNIQUE, color TEXT NOT NULL, created_at TEXT NOT NULL)',
    );
    final folders = await db.query('note_folders', orderBy: 'id', limit: 1);
    if (folders.isEmpty) {
      await db.insert('note_folders', {
        'name': 'General',
        'color': '6C8CE5',
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS notes(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL REFERENCES verses(id), content TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL, folder_id INTEGER REFERENCES note_folders(id))',
    );
    final noteColumns = await db.rawQuery('PRAGMA table_info(notes)');
    if (!noteColumns.any((column) => column['name'] == 'type')) {
      await db.execute(
        "ALTER TABLE notes ADD COLUMN type TEXT NOT NULL DEFAULT 'note'",
      );
    }
    if (!noteColumns.any((column) => column['name'] == 'folder_id')) {
      await db.execute(
        'ALTER TABLE notes ADD COLUMN folder_id INTEGER REFERENCES note_folders(id)',
      );
    }
    final defaultFolderId = Sqflite.firstIntValue(
      await db.rawQuery('SELECT id FROM note_folders ORDER BY id LIMIT 1'),
    );
    if (defaultFolderId != null) {
      await db.update('notes', {
        'folder_id': defaultFolderId,
      }, where: 'folder_id IS NULL');
    }
    await db.execute(
      'CREATE TABLE IF NOT EXISTS reading_history(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL REFERENCES verses(id), accessed_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS history_recent ON reading_history(accessed_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS reading_progress(book_order INTEGER NOT NULL, chapter INTEGER NOT NULL, verses_read INTEGER NOT NULL DEFAULT 0, completed INTEGER NOT NULL DEFAULT 0, first_read_at TEXT NOT NULL, last_read_at TEXT NOT NULL, PRIMARY KEY(book_order, chapter))',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS reading_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, book_order INTEGER NOT NULL, chapter INTEGER NOT NULL, started_at TEXT NOT NULL, ended_at TEXT NOT NULL, local_date TEXT NOT NULL, duration_seconds INTEGER NOT NULL, verses_read INTEGER NOT NULL DEFAULT 0)',
    );
    final sessionColumns = await db.rawQuery(
      'PRAGMA table_info(reading_sessions)',
    );
    if (!sessionColumns.any((column) => column['name'] == 'local_date')) {
      await db.execute(
        'ALTER TABLE reading_sessions ADD COLUMN local_date TEXT',
      );
    }
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sessions_started ON reading_sessions(started_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS reading_days(local_date TEXT PRIMARY KEY, chapters_read INTEGER NOT NULL DEFAULT 0, verses_read INTEGER NOT NULL DEFAULT 0, reading_seconds INTEGER NOT NULL DEFAULT 0)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS milestones(milestone_key TEXT PRIMARY KEY, unlocked_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS journey_progress(journey_id TEXT PRIMARY KEY, started_at TEXT NOT NULL, completed_days TEXT NOT NULL DEFAULT \'\', completed_at TEXT)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS prayers(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL REFERENCES verses(id), content TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS prayer_journal(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT NOT NULL, content TEXT NOT NULL, created_at TEXT NOT NULL, answered INTEGER NOT NULL DEFAULT 0, answered_at TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS prayer_journal_recent ON prayer_journal(created_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS gratitude_entries(id INTEGER PRIMARY KEY AUTOINCREMENT, gratitude_date TEXT NOT NULL, content TEXT NOT NULL, scripture_reference TEXT, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS gratitude_entries_by_date ON gratitude_entries(gratitude_date DESC, created_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sam_sam_conversations(id TEXT PRIMARY KEY, title TEXT NOT NULL, messages_json TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sam_sam_conversations_recent ON sam_sam_conversations(updated_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS sam_sam_diary_notes(id INTEGER PRIMARY KEY AUTOINCREMENT, content TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS focus_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL REFERENCES verses(id), read_completed INTEGER NOT NULL DEFAULT 0, reflection_completed INTEGER NOT NULL DEFAULT 0, respond_completed INTEGER NOT NULL DEFAULT 0, prayer_completed INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL, completed_at TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS focus_sessions_recent ON focus_sessions(created_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS last_light(id INTEGER PRIMARY KEY CHECK(id=1), verse_id INTEGER NOT NULL REFERENCES verses(id), saved_at TEXT NOT NULL, local_date TEXT NOT NULL)',
    );
    // This is deliberately separate from bookmarks and notes: removing a
    // memory verse must never affect the user's other saved Scripture.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS memory_verses(id INTEGER PRIMARY KEY AUTOINCREMENT, verse_id INTEGER NOT NULL UNIQUE REFERENCES verses(id), created_at TEXT NOT NULL, practice_count INTEGER NOT NULL DEFAULT 0, successful_recalls INTEGER NOT NULL DEFAULT 0, failed_recalls INTEGER NOT NULL DEFAULT 0, last_practiced_at TEXT, last_successful_recall_at TEXT)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS memory_verses_recent ON memory_verses(last_practiced_at ASC)',
    );
    // Living Word only stores its private session and application state here.
    // Reflections, prayers, and memory verses continue using their established tables.
    await db.execute(
      'CREATE TABLE IF NOT EXISTS living_word_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, local_date TEXT NOT NULL, verse_id INTEGER NOT NULL REFERENCES verses(id), current_stage INTEGER NOT NULL DEFAULT 0, read_completed INTEGER NOT NULL DEFAULT 0, understand_completed INTEGER NOT NULL DEFAULT 0, reflect_completed INTEGER NOT NULL DEFAULT 0, remember_completed INTEGER NOT NULL DEFAULT 0, apply_completed INTEGER NOT NULL DEFAULT 0, pray_completed INTEGER NOT NULL DEFAULT 0, started_at TEXT NOT NULL, updated_at TEXT NOT NULL, completed_at TEXT)',
    );
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS living_word_date_verse ON living_word_sessions(local_date, verse_id)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS living_word_recent ON living_word_sessions(updated_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS applications(id INTEGER PRIMARY KEY AUTOINCREMENT, living_word_session_id INTEGER REFERENCES living_word_sessions(id) ON DELETE SET NULL, verse_id INTEGER NOT NULL REFERENCES verses(id), content TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS applications_recent ON applications(updated_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_enrollments(course_id TEXT PRIMARY KEY, enrolled_at TEXT NOT NULL, completed_at TEXT)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_lesson_progress(lesson_id TEXT PRIMARY KEY, course_id TEXT NOT NULL, reading_position REAL NOT NULL DEFAULT 0, completed_at TEXT, last_accessed_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS academy_progress_course ON academy_lesson_progress(course_id, completed_at)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_notes(lesson_id TEXT PRIMARY KEY, content TEXT NOT NULL, updated_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_bookmarks(lesson_id TEXT PRIMARY KEY, created_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_attempts(id INTEGER PRIMARY KEY AUTOINCREMENT, course_id TEXT NOT NULL, lesson_id TEXT, attempt_type TEXT NOT NULL, score INTEGER NOT NULL, total_questions INTEGER NOT NULL, percentage REAL NOT NULL, passed INTEGER NOT NULL, started_at TEXT NOT NULL, submitted_at TEXT NOT NULL, answers_json TEXT NOT NULL DEFAULT \'[]\')',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS academy_attempts_course ON academy_attempts(course_id, submitted_at DESC)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_achievements(achievement_id TEXT PRIMARY KEY, unlocked_at TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_certificates(course_id TEXT PRIMARY KEY, reference TEXT NOT NULL UNIQUE, student_name TEXT NOT NULL, final_score REAL NOT NULL, completion_date TEXT NOT NULL, file_path TEXT)',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS academy_study_sessions(id INTEGER PRIMARY KEY AUTOINCREMENT, course_id TEXT NOT NULL, lesson_id TEXT, started_at TEXT NOT NULL, ended_at TEXT NOT NULL, duration_seconds INTEGER NOT NULL)',
    );
    await db.execute(
      "CREATE TABLE IF NOT EXISTS academy_profile(id INTEGER PRIMARY KEY CHECK(id=1), student_name TEXT NOT NULL DEFAULT '', daily_goal_minutes INTEGER NOT NULL DEFAULT 15, font_size REAL NOT NULL DEFAULT 18)",
    );
    await db.insert('academy_profile', {
      'id': 1,
      'student_name': '',
      'daily_goal_minutes': 15,
      'font_size': 18,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.execute(
      'CREATE INDEX IF NOT EXISTS academy_sessions_recent ON academy_study_sessions(ended_at DESC)',
    );
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS sermon_collections(
        id TEXT PRIMARY KEY, name TEXT NOT NULL, created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermons(
        id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
        main_scripture TEXT NOT NULL DEFAULT '', sermon_type TEXT NOT NULL DEFAULT 'Expository',
        category TEXT NOT NULL DEFAULT 'Christian Living', target_audience TEXT NOT NULL DEFAULT '',
        language TEXT NOT NULL DEFAULT 'English', estimated_minutes INTEGER NOT NULL DEFAULT 30,
        preaching_date TEXT, occasion TEXT NOT NULL DEFAULT '', theme TEXT NOT NULL DEFAULT '',
        objective TEXT NOT NULL DEFAULT '', key_message TEXT NOT NULL DEFAULT '',
        manuscript TEXT NOT NULL DEFAULT '', status TEXT NOT NULL DEFAULT 'Draft',
        collection_id TEXT REFERENCES sermon_collections(id) ON DELETE SET NULL,
        is_favorite INTEGER NOT NULL DEFAULT 0, is_archived INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sermons_recent ON sermons(is_archived, updated_at DESC)',
    );
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS sermon_outline_items(
        id TEXT PRIMARY KEY, sermon_id TEXT NOT NULL REFERENCES sermons(id) ON DELETE CASCADE,
        parent_id TEXT REFERENCES sermon_outline_items(id) ON DELETE CASCADE,
        section_type TEXT NOT NULL DEFAULT 'point', title TEXT NOT NULL,
        content TEXT NOT NULL DEFAULT '', sort_order INTEGER NOT NULL DEFAULT 0,
        speaker_reminder TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sermon_outline_order ON sermon_outline_items(sermon_id, parent_id, sort_order)',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_scriptures(
        id TEXT PRIMARY KEY, sermon_id TEXT NOT NULL REFERENCES sermons(id) ON DELETE CASCADE,
        outline_item_id TEXT REFERENCES sermon_outline_items(id) ON DELETE SET NULL,
        version_id INTEGER NOT NULL, book_id INTEGER NOT NULL, book_order INTEGER NOT NULL,
        book_name TEXT NOT NULL, chapter INTEGER NOT NULL, start_verse INTEGER NOT NULL,
        end_verse INTEGER NOT NULL, role TEXT NOT NULL DEFAULT 'Supporting',
        explanation TEXT NOT NULL DEFAULT '', sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL)''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sermon_scriptures_order ON sermon_scriptures(sermon_id, sort_order)',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_illustrations(
        id TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT NOT NULL DEFAULT '',
        main_lesson TEXT NOT NULL DEFAULT '', related_scripture TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Everyday Life', illustration_type TEXT NOT NULL DEFAULT 'General example',
        tags TEXT NOT NULL DEFAULT '', attribution TEXT NOT NULL DEFAULT '', reflection TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS sermon_illustration_links(
        id TEXT PRIMARY KEY, sermon_id TEXT NOT NULL REFERENCES sermons(id) ON DELETE CASCADE,
        illustration_id TEXT NOT NULL REFERENCES sermon_illustrations(id) ON DELETE CASCADE,
        outline_item_id TEXT REFERENCES sermon_outline_items(id) ON DELETE SET NULL,
        created_at TEXT NOT NULL, UNIQUE(sermon_id, illustration_id, outline_item_id))''',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_insights(
        id TEXT PRIMARY KEY, title TEXT NOT NULL, reflection TEXT NOT NULL DEFAULT '',
        bible_reference TEXT NOT NULL DEFAULT '', observation TEXT NOT NULL DEFAULT '',
        interpretation TEXT NOT NULL DEFAULT '', application TEXT NOT NULL DEFAULT '',
        prayer_points TEXT NOT NULL DEFAULT '', reminders TEXT NOT NULL DEFAULT '',
        category TEXT NOT NULL DEFAULT 'Personal Study', tags TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS sermon_insight_links(
        id TEXT PRIMARY KEY, sermon_id TEXT NOT NULL REFERENCES sermons(id) ON DELETE CASCADE,
        insight_id TEXT NOT NULL REFERENCES sermon_insights(id) ON DELETE CASCADE,
        outline_item_id TEXT REFERENCES sermon_outline_items(id) ON DELETE SET NULL,
        created_at TEXT NOT NULL, UNIQUE(sermon_id, insight_id, outline_item_id))''',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_slides(
        id TEXT PRIMARY KEY, sermon_id TEXT NOT NULL REFERENCES sermons(id) ON DELETE CASCADE,
        slide_type TEXT NOT NULL DEFAULT 'Main Point', title TEXT NOT NULL DEFAULT '',
        content TEXT NOT NULL DEFAULT '', theme TEXT NOT NULL DEFAULT 'Elegant Dark',
        font_size REAL NOT NULL DEFAULT 32, alignment TEXT NOT NULL DEFAULT 'center',
        speaker_notes TEXT NOT NULL DEFAULT '', sort_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL, updated_at TEXT NOT NULL)''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS sermon_slides_order ON sermon_slides(sermon_id, sort_order)',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_templates(
        id TEXT PRIMARY KEY, title TEXT NOT NULL, sermon_type TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '', outline_json TEXT NOT NULL DEFAULT '[]',
        is_custom INTEGER NOT NULL DEFAULT 0, created_at TEXT NOT NULL)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS sermon_exports(
        id TEXT PRIMARY KEY, sermon_id TEXT REFERENCES sermons(id) ON DELETE SET NULL,
        title TEXT NOT NULL, export_type TEXT NOT NULL, file_path TEXT NOT NULL,
        created_at TEXT NOT NULL)''');
    // Rewards are additive and remain in the same local database as user data.
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS reward_wallet(
        id INTEGER PRIMARY KEY CHECK(id=1), balance INTEGER NOT NULL DEFAULT 0 CHECK(balance>=0),
        lifetime_earned INTEGER NOT NULL DEFAULT 0, total_spent INTEGER NOT NULL DEFAULT 0,
        completed_games INTEGER NOT NULL DEFAULT 0, completed_quizzes INTEGER NOT NULL DEFAULT 0,
        daily_challenges INTEGER NOT NULL DEFAULT 0, current_streak INTEGER NOT NULL DEFAULT 0,
        longest_streak INTEGER NOT NULL DEFAULT 0, last_challenge_date TEXT)''',
    );
    await db.execute('INSERT OR IGNORE INTO reward_wallet(id) VALUES(1)');
    await db.execute('''CREATE TABLE IF NOT EXISTS reward_transactions(
        id TEXT PRIMARY KEY, type TEXT NOT NULL, amount INTEGER NOT NULL,
        description TEXT NOT NULL, reference_id TEXT, created_at TEXT NOT NULL,
        balance_after INTEGER NOT NULL CHECK(balance_after>=0))''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS reward_transactions_recent ON reward_transactions(created_at DESC)',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS reward_game_sessions(
        session_id TEXT PRIMARY KEY, game_type TEXT NOT NULL, difficulty TEXT NOT NULL,
        correct_answers INTEGER NOT NULL, total_questions INTEGER NOT NULL,
        completed_at TEXT NOT NULL, local_date TEXT NOT NULL)''');
    await db.execute(
      '''CREATE TABLE IF NOT EXISTS reward_owned_items(
        reward_id TEXT PRIMARY KEY, purchased_at TEXT NOT NULL, equipped INTEGER NOT NULL DEFAULT 0)''',
    );
    await db.execute('''CREATE TABLE IF NOT EXISTS reward_achievements(
        achievement_id TEXT PRIMARY KEY, progress INTEGER NOT NULL DEFAULT 0,
        unlocked_at TEXT, claimed INTEGER NOT NULL DEFAULT 0)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS reward_daily_challenges(
        local_date TEXT PRIMARY KEY, session_id TEXT NOT NULL UNIQUE)''');
    await db.execute('''CREATE TABLE IF NOT EXISTS reward_login_state(
        id INTEGER PRIMARY KEY CHECK(id=1), next_day INTEGER NOT NULL DEFAULT 1,
        last_claim_date TEXT)''');
  }
}
