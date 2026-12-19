import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/academy/academy_models.dart';
import '../database/app_database.dart';

class AcademyRepository {
  AcademyRepository({AppDatabase? database})
    : _database = database ?? AppDatabase.instance;

  final AppDatabase _database;
  Future<AcademyCatalog>? _catalogFuture;
  Future<Database> get _db => _database.database;

  Future<AcademyCatalog> catalog() => _catalogFuture ??= _loadCatalog();

  Future<AcademyCatalog> _loadCatalog() async {
    final source = await rootBundle.loadString('assets/academy/catalog.json');
    final decoded = jsonDecode(source);
    final advancedSource = await rootBundle.loadString(
      'assets/academy/advanced_courses.json',
    );
    final advancedDecoded = jsonDecode(advancedSource);
    if (decoded is! Map || advancedDecoded is! Map) {
      throw const FormatException('Academy catalog must be a JSON object.');
    }
    final catalog = decoded.cast<String, Object?>();
    final baseCourses = catalog['courses'];
    final advancedCourses = advancedDecoded['courses'];
    if (baseCourses is! List || advancedCourses is! List) {
      throw const FormatException('Academy catalog is missing its courses.');
    }
    catalog['courses'] = [...baseCourses, ...advancedCourses];
    return AcademyCatalog.fromJson(catalog);
  }

  Future<void> enroll(String courseId) async {
    await (await _db).insert('academy_enrollments', {
      'course_id': courseId,
      'enrolled_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<bool> isEnrolled(String courseId) async =>
      (await (await _db).query(
        'academy_enrollments',
        columns: ['course_id'],
        where: 'course_id=?',
        whereArgs: [courseId],
        limit: 1,
      )).isNotEmpty;

  Future<Set<String>> enrolledCourseIds() async => (await (await _db).query(
    'academy_enrollments',
    columns: ['course_id'],
  )).map((row) => row['course_id']! as String).toSet();

  Future<Map<String, Map<String, Object?>>> progressForCourse(
    String courseId,
  ) async {
    final rows = await (await _db).query(
      'academy_lesson_progress',
      where: 'course_id=?',
      whereArgs: [courseId],
    );
    return {
      for (final row in rows) row['lesson_id']! as String: row,
    };
  }

  Future<void> touchLesson(String courseId, String lessonId) async {
    final now = DateTime.now().toUtc().toIso8601String();
    await (await _db).insert('academy_lesson_progress', {
      'lesson_id': lessonId,
      'course_id': courseId,
      'reading_position': 0,
      'last_accessed_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await (await _db).update(
      'academy_lesson_progress',
      {'last_accessed_at': now},
      where: 'lesson_id=? AND course_id=?',
      whereArgs: [lessonId, courseId],
    );
  }

  Future<void> saveReadingPosition(
    String courseId,
    String lessonId,
    double position,
  ) async {
    final now = DateTime.now().toUtc().toIso8601String();
    final db = await _db;
    await db.insert('academy_lesson_progress', {
      'lesson_id': lessonId,
      'course_id': courseId,
      'reading_position': 0,
      'last_accessed_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
    await db.update(
      'academy_lesson_progress',
      {
        'reading_position': position.clamp(0, 1),
        'last_accessed_at': now,
      },
      where: 'lesson_id=? AND course_id=?',
      whereArgs: [lessonId, courseId],
    );
  }

  Future<void> completeLesson(String courseId, String lessonId) async {
    final db = await _db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert('academy_lesson_progress', {
        'lesson_id': lessonId,
        'course_id': courseId,
        'reading_position': 1,
        'completed_at': now,
        'last_accessed_at': now,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      final count = Sqflite.firstIntValue(
        await txn.rawQuery(
          'SELECT count(*) FROM academy_lesson_progress WHERE completed_at IS NOT NULL',
        ),
      ) ?? 0;
      if (count >= 1) await _unlock(txn, 'first_light', now);
      if (count >= 5) await _unlock(txn, 'seeker_of_truth', now);
      if (count >= 10) await _unlock(txn, 'scripture_explorer', now);
    });
  }

  Future<bool> isBookmarked(String lessonId) async =>
      (await (await _db).query(
        'academy_bookmarks',
        columns: ['lesson_id'],
        where: 'lesson_id=?',
        whereArgs: [lessonId],
        limit: 1,
      )).isNotEmpty;

  Future<void> toggleBookmark(String lessonId) async {
    final db = await _db;
    final existing = await db.query(
      'academy_bookmarks',
      columns: ['lesson_id'],
      where: 'lesson_id=?',
      whereArgs: [lessonId],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      await db.delete(
        'academy_bookmarks',
        where: 'lesson_id=?',
        whereArgs: [lessonId],
      );
    } else {
      await db.insert('academy_bookmarks', {
        'lesson_id': lessonId,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
    }
  }

  Future<String> noteFor(String lessonId) async {
    final rows = await (await _db).query(
      'academy_notes',
      columns: ['content'],
      where: 'lesson_id=?',
      whereArgs: [lessonId],
      limit: 1,
    );
    return rows.isEmpty ? '' : rows.first['content']! as String;
  }

  Future<List<Map<String, Object?>>> savedNotes() async =>
      (await _db).query('academy_notes', orderBy: 'updated_at DESC');

  Future<List<String>> bookmarkedLessonIds() async =>
      (await (await _db).query(
        'academy_bookmarks',
        columns: ['lesson_id'],
        orderBy: 'created_at DESC',
      )).map((row) => row['lesson_id']! as String).toList(growable: false);

  Future<void> saveNote(String lessonId, String content) async {
    final trimmed = content.trim();
    final db = await _db;
    if (trimmed.isEmpty) {
      await db.delete(
        'academy_notes',
        where: 'lesson_id=?',
        whereArgs: [lessonId],
      );
      return;
    }
    await db.insert('academy_notes', {
      'lesson_id': lessonId,
      'content': trimmed,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> recordAttempt({
    required String courseId,
    required String? lessonId,
    required String type,
    required int score,
    required int total,
    required List<int> selectedAnswers,
    required DateTime startedAt,
    required int passingPercent,
  }) async {
    if (total <= 0 || score < 0 || score > total) {
      throw ArgumentError('Assessment score is invalid.');
    }
    final now = DateTime.now().toUtc();
    final percentage = score * 100 / total;
    final passed = percentage >= passingPercent;
    final db = await _db;
    return db.transaction((txn) async {
      final id = await txn.insert('academy_attempts', {
        'course_id': courseId,
        'lesson_id': lessonId,
        'attempt_type': type,
        'score': score,
        'total_questions': total,
        'percentage': percentage,
        'passed': passed ? 1 : 0,
        'started_at': startedAt.toUtc().toIso8601String(),
        'submitted_at': now.toIso8601String(),
        'answers_json': jsonEncode(selectedAnswers),
      });
      if (passed && type == 'final') {
        final certificate = await _awardCertificate(txn, courseId, percentage);
        if (certificate) {
          await _unlock(
            txn,
            'rooted_in_word',
            now.toIso8601String(),
          );
          await _unlock(
            txn,
            'perfect_score',
            now.toIso8601String(),
            when: percentage == 100,
          );
          final completedCourses = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT count(*) FROM academy_enrollments WHERE completed_at IS NOT NULL',
            ),
          ) ?? 0;
          final courseCount = (await catalog()).courses.length;
          if (courseCount > 0 && completedCourses >= courseCount) {
            await _unlock(
              txn,
              'bible_scholar',
              now.toIso8601String(),
            );
          }
        }
      }
      return id;
    });
  }

  Future<bool> _awardCertificate(
    Transaction txn,
    String courseId,
    double score,
  ) async {
    final catalog = await this.catalog();
    final course = catalog.courses.where((item) => item.id == courseId).firstOrNull;
    if (course == null) return false;
    final completed = Sqflite.firstIntValue(
      await txn.rawQuery(
        'SELECT count(*) FROM academy_lesson_progress WHERE course_id=? AND completed_at IS NOT NULL',
        [courseId],
      ),
    ) ?? 0;
    if (completed < course.lessons.length) return false;
    final existing = await txn.query(
      'academy_certificates',
      columns: ['reference'],
      where: 'course_id=?',
      whereArgs: [courseId],
      limit: 1,
    );
    final now = DateTime.now().toUtc();
    await txn.update(
      'academy_enrollments',
      {'completed_at': now.toIso8601String()},
      where: 'course_id=?',
      whereArgs: [courseId],
    );
    if (existing.isNotEmpty) return false;
    final ref = _certificateReference(now, courseId);
    await txn.insert('academy_certificates', {
      'course_id': courseId,
      'reference': ref,
      'student_name': await _studentName(txn),
      'final_score': score,
      'completion_date': now.toIso8601String(),
    });
    return true;
  }

  Future<String> _studentName(Transaction txn) async {
    final rows = await txn.query(
      'academy_profile',
      columns: ['student_name'],
      where: 'id=1',
      limit: 1,
    );
    final name = rows.isEmpty ? '' : rows.first['student_name'] as String;
    return name.trim().isEmpty ? 'Veralume learner' : name.trim();
  }

  Future<String> studentName() async {
    final rows = await (await _db).query(
      'academy_profile',
      columns: ['student_name'],
      where: 'id=1',
      limit: 1,
    );
    return rows.isEmpty ? '' : rows.first['student_name']! as String;
  }

  Future<void> saveStudentName(String name) async => (await _db).update(
    'academy_profile',
    {'student_name': name.trim()},
    where: 'id=1',
  );

  String _certificateReference(DateTime date, String courseId) {
    final datePart =
        '${date.year}${date.month.toString().padLeft(2, '0')}${date.day.toString().padLeft(2, '0')}';
    final hash = courseId.codeUnits.fold<int>(17, (sum, unit) => sum * 31 + unit);
    return 'VA-$datePart-${(hash & 0xffff).toRadixString(16).padLeft(4, '0').toUpperCase()}-${date.millisecondsSinceEpoch.remainder(10000).toString().padLeft(4, '0')}';
  }

  Future<void> _unlock(
    Transaction txn,
    String id,
    String at, {
    bool when = true,
  }) async {
    if (!when) return;
    await txn.insert(
      'academy_achievements',
      {'achievement_id': id, 'unlocked_at': at},
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    final coreAchievements = await txn.query(
      'academy_achievements',
      columns: ['achievement_id'],
    );
    const eligibleForMaster = {
      'first_light',
      'seeker_of_truth',
      'rooted_in_word',
      'scripture_explorer',
      'diligent_student',
      'bible_scholar',
      'perfect_score',
    };
    final unlocked = coreAchievements
        .map((row) => row['achievement_id'] as String)
        .toSet();
    if (eligibleForMaster.every(unlocked.contains)) {
      await txn.insert(
        'academy_achievements',
        {'achievement_id': 'achievement_master', 'unlocked_at': at},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  Future<AcademyDashboardStats> dashboardStats(AcademyCatalog catalog) async {
    final db = await _db;
    final enrollments = await db.query(
      'academy_enrollments',
      orderBy: 'enrolled_at DESC',
    );
    final progress = await db.query(
      'academy_lesson_progress',
      orderBy: 'last_accessed_at DESC',
    );
    final completedLessons = progress
        .where((row) => row['completed_at'] != null)
        .length;
    final completeIds = progress
        .where((row) => row['completed_at'] != null)
        .map((row) => row['lesson_id']! as String)
        .toSet();
    final completeCourses = catalog.courses
        .where(
          (course) =>
              course.lessons.isNotEmpty &&
              course.lessons.every((lesson) => completeIds.contains(lesson.id)) &&
              enrollments.any(
                (enrollment) =>
                    enrollment['course_id'] == course.id &&
                    enrollment['completed_at'] != null,
              ),
        )
        .length;
    final sessions = await db.rawQuery(
      'SELECT coalesce(sum(duration_seconds),0) total_seconds FROM academy_study_sessions',
    );
    final attempts = await db.rawQuery(
      "SELECT avg(percentage) average FROM academy_attempts WHERE attempt_type='final'",
    );
    final latest = progress.where((row) => row['completed_at'] == null).firstOrNull;
    final latestCourseId = latest?['course_id'] as String?;
    final latestLessonId = latest?['lesson_id'] as String?;
    final totalLessons = catalog.courses.fold<int>(
      0,
      (sum, course) => sum + course.lessons.length,
    );
    final distinctDays = <String>{
      for (final session in await db.query('academy_study_sessions'))
        (session['ended_at']! as String).substring(0, 10),
    };
    final streak = _currentStreak(distinctDays);
    return AcademyDashboardStats(
      enrolledCourses: enrollments.length,
      completedCourses: completeCourses,
      completedLessons: completedLessons,
      totalLessons: totalLessons,
      studyMinutes:
          ((sessions.first['total_seconds'] as num?)?.toInt() ?? 0) ~/ 60,
      streakDays: streak,
      examAverage: (attempts.first['average'] as num?)?.toDouble() ?? 0,
      achievementCount: (await db.query('academy_achievements')).length,
      certificateCount: (await db.query('academy_certificates')).length,
      continueCourseId: latestCourseId,
      continueLessonId: latestLessonId,
    );
  }

  int _currentStreak(Set<String> dates) {
    var day = DateTime.now();
    int count = 0;
    String key(DateTime value) =>
        '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
    if (!dates.contains(key(day))) day = day.subtract(const Duration(days: 1));
    while (dates.contains(key(day))) {
      count++;
      day = day.subtract(const Duration(days: 1));
    }
    return count;
  }

  Future<void> saveStudySession({
    required String courseId,
    required String lessonId,
    required DateTime startedAt,
  }) async {
    final endedAt = DateTime.now();
    final seconds = endedAt.difference(startedAt).inSeconds;
    if (seconds < 10) return;
    await (await _db).insert('academy_study_sessions', {
      'course_id': courseId,
      'lesson_id': lessonId,
      'started_at': startedAt.toIso8601String(),
      'ended_at': endedAt.toIso8601String(),
      'duration_seconds': seconds,
    });
    final dates = <String>{
      for (final row in await (await _db).query('academy_study_sessions'))
        (row['ended_at']! as String).substring(0, 10),
    };
    if (_currentStreak(dates) >= 7) {
      await (await _db).transaction((txn) async {
        await _unlock(txn, 'diligent_student', endedAt.toIso8601String());
      });
    }
  }

  Future<List<Map<String, Object?>>> attemptsForCourse(String courseId) =>
      _db.then(
        (db) => db.query(
          'academy_attempts',
          where: 'course_id=?',
          whereArgs: [courseId],
          orderBy: 'submitted_at DESC',
        ),
      );

  Future<List<Map<String, Object?>>> certificates() async =>
      (await _db).query('academy_certificates', orderBy: 'completion_date DESC');

  Future<Map<String, Object?>?> certificateForCourse(String courseId) async {
    final rows = await (await _db).query(
      'academy_certificates',
      where: 'course_id=?',
      whereArgs: [courseId],
      limit: 1,
    );
    return rows.firstOrNull;
  }

  Future<void> saveCertificatePath(String courseId, String filePath) async =>
      (await _db).update(
        'academy_certificates',
        {'file_path': filePath},
        where: 'course_id=?',
        whereArgs: [courseId],
      );

  Future<Set<String>> achievements() async => (await (await _db).query(
    'academy_achievements',
    columns: ['achievement_id'],
  )).map((row) => row['achievement_id']! as String).toSet();

  Future<void> resetCourseProgress(String courseId) async {
    final db = await _db;
    await db.transaction((txn) async {
      await txn.delete(
        'academy_lesson_progress',
        where: 'course_id=?',
        whereArgs: [courseId],
      );
      await txn.delete(
        'academy_attempts',
        where: 'course_id=?',
        whereArgs: [courseId],
      );
      await txn.delete(
        'academy_certificates',
        where: 'course_id=?',
        whereArgs: [courseId],
      );
      await txn.update(
        'academy_enrollments',
        {'completed_at': null},
        where: 'course_id=?',
        whereArgs: [courseId],
      );
    });
  }

  Future<void> resetAllProgress() async {
    final db = await _db;
    await db.transaction((txn) async {
      for (final table in const [
        'academy_enrollments',
        'academy_lesson_progress',
        'academy_notes',
        'academy_bookmarks',
        'academy_attempts',
        'academy_achievements',
        'academy_certificates',
        'academy_study_sessions',
      ]) {
        await txn.delete(table);
      }
    });
  }
}
