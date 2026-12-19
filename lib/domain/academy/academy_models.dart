enum AcademyLevel { beginner, intermediate, advanced, specialized }

enum AcademyQuestionType { multipleChoice, trueFalse }

AcademyLevel _levelFromJson(Object? value) => switch (value) {
  'intermediate' => AcademyLevel.intermediate,
  'advanced' => AcademyLevel.advanced,
  'specialized' => AcademyLevel.specialized,
  _ => AcademyLevel.beginner,
};

AcademyQuestionType _questionTypeFromJson(Object? value) =>
    value == 'true_false'
    ? AcademyQuestionType.trueFalse
    : AcademyQuestionType.multipleChoice;

class AcademyCatalog {
  const AcademyCatalog({required this.version, required this.courses});
  final int version;
  final List<AcademyCourse> courses;

  factory AcademyCatalog.fromJson(Map<String, Object?> json) {
    final rawCourses = json['courses'];
    if (rawCourses is! List) {
      throw const FormatException('Academy catalog is missing its courses.');
    }
    final courses = rawCourses
        .map((value) => AcademyCourse.fromJson(_map(value)))
        .toList(growable: false);
    final ids = <String>{};
    final lessonIds = <String>{};
    for (final course in courses) {
      if (!ids.add(course.id)) {
        throw FormatException('Duplicate Academy course id: ${course.id}');
      }
      for (final module in course.modules) {
        for (final lesson in module.lessons) {
          if (!lessonIds.add(lesson.id)) {
            throw FormatException('Duplicate lesson id: ${lesson.id}');
          }
          if (lesson.questions.isEmpty) {
            throw FormatException('Lesson ${lesson.id} has no assessment.');
          }
        }
      }
    }
    return AcademyCatalog(
      version: (json['content_version'] as num?)?.toInt() ?? 1,
      courses: courses,
    );
  }

  static Map<String, Object?> _map(Object? value) {
    if (value is Map<String, Object?>) return value;
    if (value is Map) return value.cast<String, Object?>();
    throw const FormatException('Academy content contains an invalid object.');
  }
}

class AcademyCourse {
  const AcademyCourse({
    required this.id,
    required this.title,
    required this.description,
    required this.level,
    required this.category,
    required this.durationMinutes,
    required this.objectives,
    required this.modules,
  });

  final String id, title, description, category;
  final AcademyLevel level;
  final int durationMinutes;
  final List<String> objectives;
  final List<AcademyModule> modules;

  List<AcademyLesson> get lessons => [
    for (final module in modules) ...module.lessons,
  ];

  factory AcademyCourse.fromJson(Map<String, Object?> json) => AcademyCourse(
    id: _requiredString(json, 'id'),
    title: _requiredString(json, 'title'),
    description: _requiredString(json, 'description'),
    level: _levelFromJson(json['level']),
    category: _requiredString(json, 'category'),
    durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
    objectives: _stringList(json['objectives']),
    modules: (json['modules'] as List? ?? const [])
        .map((value) => AcademyModule.fromJson(AcademyCatalog._map(value)))
        .toList(growable: false),
  );
}

class AcademyModule {
  const AcademyModule({
    required this.id,
    required this.title,
    required this.description,
    required this.lessons,
  });

  final String id, title, description;
  final List<AcademyLesson> lessons;

  factory AcademyModule.fromJson(Map<String, Object?> json) => AcademyModule(
    id: _requiredString(json, 'id'),
    title: _requiredString(json, 'title'),
    description: _requiredString(json, 'description'),
    lessons: (json['lessons'] as List? ?? const [])
        .map((value) => AcademyLesson.fromJson(AcademyCatalog._map(value)))
        .toList(growable: false),
  );
}

class AcademyScriptureReference {
  const AcademyScriptureReference({
    required this.bookOrder,
    required this.chapter,
    this.startVerse,
    this.endVerse,
    required this.label,
  });

  final int bookOrder, chapter;
  final int? startVerse, endVerse;
  final String label;

  factory AcademyScriptureReference.fromJson(Map<String, Object?> json) =>
      AcademyScriptureReference(
        bookOrder: (json['book_order'] as num).toInt(),
        chapter: (json['chapter'] as num).toInt(),
        startVerse: (json['start_verse'] as num?)?.toInt(),
        endVerse: (json['end_verse'] as num?)?.toInt(),
        label: _requiredString(json, 'label'),
      );
}

class AcademyQuestion {
  const AcademyQuestion({
    required this.id,
    required this.type,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.reference,
  });

  final String id, prompt, explanation, reference;
  final AcademyQuestionType type;
  final List<String> options;
  final int correctIndex;

  String get correctAnswer => options[correctIndex];

  factory AcademyQuestion.fromJson(Map<String, Object?> json) {
    final options = _stringList(json['options']);
    final correctIndex = (json['correct_index'] as num?)?.toInt() ?? -1;
    if (options.length < 2 ||
        correctIndex < 0 ||
        correctIndex >= options.length) {
      throw FormatException(
        'Assessment question ${json['id']} has invalid answer choices.',
      );
    }
    return AcademyQuestion(
      id: _requiredString(json, 'id'),
      type: _questionTypeFromJson(json['type']),
      prompt: _requiredString(json, 'prompt'),
      options: options,
      correctIndex: correctIndex,
      explanation: _requiredString(json, 'explanation'),
      reference: _requiredString(json, 'reference'),
    );
  }
}

class AcademyLesson {
  const AcademyLesson({
    required this.id,
    required this.title,
    required this.introduction,
    required this.objectives,
    required this.content,
    required this.references,
    required this.keyTerms,
    required this.reflectionQuestions,
    required this.summary,
    required this.questions,
    required this.durationMinutes,
  });

  final String id, title, introduction, summary;
  final List<String> objectives, content, reflectionQuestions;
  final List<AcademyScriptureReference> references;
  final Map<String, String> keyTerms;
  final List<AcademyQuestion> questions;
  final int durationMinutes;

  factory AcademyLesson.fromJson(Map<String, Object?> json) => AcademyLesson(
    id: _requiredString(json, 'id'),
    title: _requiredString(json, 'title'),
    introduction: _requiredString(json, 'introduction'),
    objectives: _stringList(json['objectives']),
    content: _stringList(json['content']),
    references: (json['scripture_references'] as List? ?? const [])
        .map(
          (value) => AcademyScriptureReference.fromJson(
            AcademyCatalog._map(value),
          ),
        )
        .toList(growable: false),
    keyTerms: (json['key_terms'] as Map? ?? const {}).map(
      (key, value) => MapEntry(key.toString(), value.toString()),
    ),
    reflectionQuestions: _stringList(json['reflection_questions']),
    summary: _requiredString(json, 'summary'),
    questions: (json['questions'] as List? ?? const [])
        .map(
          (value) => AcademyQuestion.fromJson(AcademyCatalog._map(value)),
        )
        .toList(growable: false),
    durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 10,
  );
}

class AcademyDashboardStats {
  const AcademyDashboardStats({
    required this.enrolledCourses,
    required this.completedCourses,
    required this.completedLessons,
    required this.totalLessons,
    required this.studyMinutes,
    required this.streakDays,
    required this.examAverage,
    required this.achievementCount,
    required this.certificateCount,
    this.continueCourseId,
    this.continueLessonId,
  });

  final int enrolledCourses,
      completedCourses,
      completedLessons,
      totalLessons,
      studyMinutes,
      streakDays,
      achievementCount,
      certificateCount;
  final double examAverage;
  final String? continueCourseId, continueLessonId;
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String || value.trim().isEmpty) {
    throw FormatException('Academy content is missing "$key".');
  }
  return value.trim();
}

List<String> _stringList(Object? value) => (value as List? ?? const [])
    .whereType<String>()
    .map((item) => item.trim())
    .where((item) => item.isNotEmpty)
    .toList(growable: false);
