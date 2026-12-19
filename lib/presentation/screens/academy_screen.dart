import 'dart:async';
import 'dart:math' as math;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/download_bytes.dart';
import '../../data/repositories/academy_repository.dart';
import '../../data/services/academy_certificate_service.dart';
import '../../domain/academy/academy_models.dart';
import '../providers/app_providers.dart';

typedef AcademyOpenReference =
    Future<void> Function(AcademyScriptureReference reference);

class AcademyScreen extends ConsumerStatefulWidget {
  const AcademyScreen({required this.openReference, super.key});
  final AcademyOpenReference openReference;

  @override
  ConsumerState<AcademyScreen> createState() => _AcademyScreenState();
}

class _AcademyScreenState extends ConsumerState<AcademyScreen> {
  late Future<_AcademyDashboardData> _dashboard;
  String _query = '';
  AcademyLevel? _level;

  @override
  void initState() {
    super.initState();
    _dashboard = _load();
  }

  Future<_AcademyDashboardData> _load() async {
    final repository = ref.read(academyRepositoryProvider);
    final catalog = await repository.catalog();
    return _AcademyDashboardData(
      catalog,
      await repository.dashboardStats(catalog),
    );
  }

  void _refresh() => setState(() => _dashboard = _load());

  Future<void> _openCourse(
    AcademyCourse course, {
    String? initialLessonId,
  }) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AcademyCourseScreen(
          course: course,
          openReference: widget.openReference,
          onChanged: _refresh,
          initialLessonId: initialLessonId,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  Future<void> _openOther(Widget page) async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => page));
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Veralume Academy'),
      actions: [
        IconButton(
          tooltip: 'My learning',
          onPressed: () => _openOther(
            _MyLearningScreen(openReference: widget.openReference),
          ),
          icon: const Icon(Icons.school_outlined),
        ),
        PopupMenuButton<String>(
          tooltip: 'Academy tools',
          onSelected: (value) {
            switch (value) {
              case 'certificates':
                _openOther(const _CertificatesScreen());
                break;
              case 'achievements':
                _openOther(const _AchievementsScreen());
                break;
              case 'settings':
                _openOther(const _AcademySettingsScreen());
                break;
              case 'notes':
                _openOther(
                  _AcademySavedItemsScreen(
                    openReference: widget.openReference,
                    bookmarks: false,
                  ),
                );
                break;
              case 'bookmarks':
                _openOther(
                  _AcademySavedItemsScreen(
                    openReference: widget.openReference,
                    bookmarks: true,
                  ),
                );
                break;
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'certificates', child: Text('Certificates')),
            PopupMenuItem(value: 'achievements', child: Text('Achievements')),
            PopupMenuItem(value: 'notes', child: Text('My lesson notes')),
            PopupMenuItem(
              value: 'bookmarks',
              child: Text('Bookmarked lessons'),
            ),
            PopupMenuItem(value: 'settings', child: Text('Academy settings')),
          ],
        ),
      ],
    ),
    body: FutureBuilder<_AcademyDashboardData>(
      future: _dashboard,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _AcademyError(
            message: 'Academy courses could not be loaded offline.',
            onRetry: _refresh,
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final data = snapshot.data!;
        final courses = data.catalog.courses.where((course) {
          final query = _query.trim().toLowerCase();
          final matchesText =
              query.isEmpty ||
              course.title.toLowerCase().contains(query) ||
              course.description.toLowerCase().contains(query) ||
              course.category.toLowerCase().contains(query);
          return matchesText && (_level == null || course.level == _level);
        }).toList();
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 112),
          children: [
            _AcademyHero(stats: data.stats),
            const SizedBox(height: 16),
            _StatsGrid(stats: data.stats),
            const SizedBox(height: 22),
            if (data.stats.continueCourseId != null &&
                data.stats.continueLessonId != null)
              _ContinueLearningCard(
                course: data.catalog.courses
                    .where((course) => course.id == data.stats.continueCourseId)
                    .firstOrNull,
                lessonId: data.stats.continueLessonId!,
                onTap: (course, lesson) => _openCourseAt(course, lesson),
              ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Course library',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Text(
                  '${data.catalog.courses.length} courses',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: (value) => setState(() => _query = value),
              decoration: InputDecoration(
                hintText: 'Search courses',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _LevelChip(
                    label: 'All',
                    selected: _level == null,
                    onTap: () => setState(() => _level = null),
                  ),
                  for (final level in AcademyLevel.values)
                    _LevelChip(
                      label: _levelName(level),
                      selected: _level == level,
                      onTap: () => setState(() => _level = level),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (courses.isEmpty)
              const _AcademyEmpty(
                icon: Icons.search_off_rounded,
                title: 'No courses found',
                body: 'Try a different search or level filter.',
              )
            else
              for (final course in courses)
                FutureBuilder<Map<String, Map<String, Object?>>>(
                  future: ref
                      .read(academyRepositoryProvider)
                      .progressForCourse(course.id),
                  builder: (context, progressSnapshot) => _CourseCard(
                    course: course,
                    completedLessons: (progressSnapshot.data?.values ?? [])
                        .where((row) => row['completed_at'] != null)
                        .length,
                    onTap: () => _openCourse(course),
                  ),
                ),
          ],
        );
      },
    ),
  );

  Future<void> _openCourseAt(AcademyCourse? course, String lessonId) async {
    if (course == null) return;
    await _openCourse(course, initialLessonId: lessonId);
  }
}

class _AcademyDashboardData {
  const _AcademyDashboardData(this.catalog, this.stats);
  final AcademyCatalog catalog;
  final AcademyDashboardStats stats;
}

class _AcademyHero extends ConsumerWidget {
  const _AcademyHero({required this.stats});
  final AcademyDashboardStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    padding: const EdgeInsets.all(19),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(26),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Theme.of(context).colorScheme.primary.withValues(alpha: .20),
          AppTheme.gold.withValues(alpha: .11),
          Theme.of(context).colorScheme.surfaceContainerHighest,
        ],
      ),
      border: Border.all(
        color: Theme.of(context).colorScheme.primary.withValues(alpha: .18),
      ),
    ),
    child: FutureBuilder<String>(
      future: ref.read(academyRepositoryProvider).studentName(),
      builder: (context, snapshot) {
        final name = snapshot.data?.trim() ?? '';
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.school_rounded, color: AppTheme.gold, size: 30),
            const SizedBox(height: 10),
            Text(
              name.isEmpty
                  ? 'Welcome to Offline Bible School'
                  : 'Welcome, $name',
              style: Theme.of(
                context,
              ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 5),
            Text(
              'Learn at your pace. Your courses and progress stay on this device.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: LinearProgressIndicator(
                minHeight: 8,
                value: stats.totalLessons == 0
                    ? 0
                    : stats.completedLessons / stats.totalLessons,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${stats.completedLessons} of ${stats.totalLessons} lessons completed',
              style: Theme.of(context).textTheme.labelMedium,
            ),
          ],
        );
      },
    ),
  );
}

class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.stats});
  final AcademyDashboardStats stats;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 10) / 2;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          _StatTile(
            width: width,
            label: 'Enrolled',
            value: '${stats.enrolledCourses}',
            icon: Icons.menu_book_rounded,
          ),
          _StatTile(
            width: width,
            label: 'Courses complete',
            value: '${stats.completedCourses}',
            icon: Icons.task_alt_rounded,
          ),
          _StatTile(
            width: width,
            label: 'Study time',
            value: '${stats.studyMinutes} min',
            icon: Icons.schedule_rounded,
          ),
          _StatTile(
            width: width,
            label: 'Study streak',
            value: '${stats.streakDays} days',
            icon: Icons.local_fire_department_rounded,
          ),
          _StatTile(
            width: width,
            label: 'Exam average',
            value: stats.examAverage == 0
                ? '—'
                : '${stats.examAverage.toStringAsFixed(0)}%',
            icon: Icons.fact_check_rounded,
          ),
          _StatTile(
            width: width,
            label: 'Awards · certificates',
            value: '${stats.achievementCount} · ${stats.certificateCount}',
            icon: Icons.workspace_premium_rounded,
          ),
        ],
      );
    },
  );
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.width,
    required this.label,
    required this.value,
    required this.icon,
  });
  final double width;
  final String label, value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: .35),
      ),
    ),
    child: Row(
      children: [
        Icon(icon, color: AppTheme.gold, size: 20),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LevelChip extends StatelessWidget {
  const _LevelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 7),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}

class _CourseCard extends StatelessWidget {
  const _CourseCard({
    required this.course,
    required this.completedLessons,
    required this.onTap,
  });
  final AcademyCourse course;
  final int completedLessons;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fraction = course.lessons.isEmpty
        ? 0.0
        : completedLessons / course.lessons.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: Theme.of(
            context,
          ).colorScheme.outlineVariant.withValues(alpha: .35),
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      color: AppTheme.gold,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      course.title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                course.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  height: 1.4,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 6,
                children: [
                  _MetaPill(_levelName(course.level)),
                  _MetaPill(course.category),
                  _MetaPill('${course.lessons.length} lessons'),
                  _MetaPill('${course.durationMinutes} min'),
                ],
              ),
              if (completedLessons > 0) ...[
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: fraction,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(9),
                ),
                const SizedBox(height: 4),
                Text(
                  '$completedLessons of ${course.lessons.length} lessons complete',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, style: Theme.of(context).textTheme.labelSmall),
  );
}

class _ContinueLearningCard extends StatelessWidget {
  const _ContinueLearningCard({
    required this.course,
    required this.lessonId,
    required this.onTap,
  });
  final AcademyCourse? course;
  final String lessonId;
  final void Function(AcademyCourse course, String lessonId) onTap;
  @override
  Widget build(BuildContext context) {
    final course = this.course;
    if (course == null) return const SizedBox.shrink();
    return Card(
      margin: const EdgeInsets.only(bottom: 20),
      color: Theme.of(
        context,
      ).colorScheme.primaryContainer.withValues(alpha: .55),
      elevation: 0,
      child: ListTile(
        leading: const Icon(
          Icons.play_circle_fill_rounded,
          color: AppTheme.gold,
          size: 34,
        ),
        title: const Text(
          'Continue learning',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          '${course.title} · ${course.lessons.where((lesson) => lesson.id == lessonId).firstOrNull?.title ?? 'Open course'}',
        ),
        trailing: const Icon(Icons.arrow_forward_rounded),
        onTap: () => onTap(course, lessonId),
      ),
    );
  }
}

class _AcademyCourseScreen extends ConsumerStatefulWidget {
  const _AcademyCourseScreen({
    required this.course,
    required this.openReference,
    required this.onChanged,
    this.initialLessonId,
  });
  final AcademyCourse course;
  final AcademyOpenReference openReference;
  final VoidCallback onChanged;
  final String? initialLessonId;
  @override
  ConsumerState<_AcademyCourseScreen> createState() =>
      _AcademyCourseScreenState();
}

class _AcademyCourseScreenState extends ConsumerState<_AcademyCourseScreen> {
  bool _enrolled = false;
  bool _loading = true;
  Map<String, Map<String, Object?>> _progress = {};
  List<Map<String, Object?>> _attempts = [];
  bool _initialLessonOpened = false;

  AcademyRepository get _repo => ref.read(academyRepositoryProvider);

  @override
  void initState() {
    super.initState();
    unawaited(_load(openInitialLesson: true));
  }

  Future<void> _load({bool openInitialLesson = false}) async {
    final values = await Future.wait<Object?>([
      _repo.isEnrolled(widget.course.id),
      _repo.progressForCourse(widget.course.id),
      _repo.attemptsForCourse(widget.course.id),
    ]);
    if (!mounted) return;
    setState(() {
      _enrolled = values[0]! as bool;
      _progress = values[1]! as Map<String, Map<String, Object?>>;
      _attempts = values[2]! as List<Map<String, Object?>>;
      _loading = false;
    });
    if (openInitialLesson &&
        _enrolled &&
        !_initialLessonOpened &&
        widget.initialLessonId != null) {
      _initialLessonOpened = true;
      final lesson = widget.course.lessons
          .where((item) => item.id == widget.initialLessonId)
          .firstOrNull;
      if (lesson != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _openLesson(lesson);
        });
      }
    }
  }

  Future<void> _enroll() async {
    await _repo.enroll(widget.course.id);
    if (!mounted) return;
    setState(() => _enrolled = true);
    widget.onChanged();
  }

  bool get _allLessonsDone =>
      widget.course.lessons.isNotEmpty &&
      widget.course.lessons.every(
        (lesson) => _progress[lesson.id]?['completed_at'] != null,
      );

  Future<void> _openLesson(AcademyLesson lesson) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AcademyLessonScreen(
          course: widget.course,
          lesson: lesson,
          openReference: widget.openReference,
          onChanged: _load,
        ),
      ),
    );
    if (mounted) {
      await _load();
      widget.onChanged();
    }
  }

  Future<void> _startExam() async {
    final questions = [
      for (final lesson in widget.course.lessons) ...lesson.questions,
    ]..shuffle(math.Random());
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _AcademyAssessmentScreen(
          course: widget.course,
          title: 'Final examination',
          questions: questions,
          type: 'final',
          passingPercent: 85,
          onFinished: _load,
        ),
      ),
    );
    if (mounted) {
      await _load();
      widget.onChanged();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.course.title)),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(17, 10, 17, 40),
            children: [
              _CourseCard(
                course: widget.course,
                completedLessons: _progress.values
                    .where((row) => row['completed_at'] != null)
                    .length,
                onTap: () {},
              ),
              _SectionTitle('About this course'),
              _PlainCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.course.description),
                    const SizedBox(height: 12),
                    Text(
                      'Objectives',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final objective in widget.course.objectives)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text('•  $objective'),
                      ),
                    const SizedBox(height: 5),
                    Text(
                      '${widget.course.modules.length} modules · ${widget.course.lessons.length} lessons · ${widget.course.durationMinutes} minutes',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (!_enrolled)
                FilledButton.icon(
                  onPressed: _enroll,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Enroll in course'),
                )
              else ...[
                _SectionTitle('Course outline'),
                for (final module in widget.course.modules)
                  _PlainCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          module.title,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          module.description,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const Divider(height: 18),
                        for (final lesson in module.lessons)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              _progress[lesson.id]?['completed_at'] != null
                                  ? Icons.check_circle_rounded
                                  : Icons.menu_book_rounded,
                              color:
                                  _progress[lesson.id]?['completed_at'] != null
                                  ? Colors.green
                                  : AppTheme.gold,
                            ),
                            title: Text(lesson.title),
                            subtitle: Text(
                              '${lesson.durationMinutes} min · ${lesson.questions.length}-question check',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () => _openLesson(lesson),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 5),
                if (_allLessonsDone)
                  FilledButton.icon(
                    onPressed: _startExam,
                    icon: const Icon(Icons.fact_check_rounded),
                    label: const Text('Take final examination · 85% to pass'),
                  )
                else
                  _PlainCard(
                    child: Text(
                      'Complete all ${widget.course.lessons.length} lessons to unlock the final examination.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                if (_attempts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _SectionTitle('Examination history'),
                  for (final attempt in _attempts.where(
                    (item) => item['attempt_type'] == 'final',
                  ))
                    ListTile(
                      leading: Icon(
                        attempt['passed'] == 1
                            ? Icons.verified_rounded
                            : Icons.history_rounded,
                      ),
                      title: Text(
                        '${(attempt['percentage'] as num).toStringAsFixed(0)}% · ${(attempt['passed'] == 1) ? 'Passed' : 'Not passed'}',
                      ),
                      subtitle: Text(
                        'Attempt on ${(attempt['submitted_at']! as String).substring(0, 10)}',
                      ),
                    ),
                ],
              ],
            ],
          ),
  );
}

class _AcademyLessonScreen extends ConsumerStatefulWidget {
  const _AcademyLessonScreen({
    required this.course,
    required this.lesson,
    required this.openReference,
    required this.onChanged,
  });
  final AcademyCourse course;
  final AcademyLesson lesson;
  final AcademyOpenReference openReference;
  final VoidCallback onChanged;
  @override
  ConsumerState<_AcademyLessonScreen> createState() =>
      _AcademyLessonScreenState();
}

class _AcademyLessonScreenState extends ConsumerState<_AcademyLessonScreen> {
  final ScrollController _scroll = ScrollController();
  final TextEditingController _note = TextEditingController();
  Timer? _positionTimer;
  late final DateTime _startedAt = DateTime.now();
  bool _bookmarked = false;
  bool _completed = false;
  bool _restoredPosition = false;
  double _savedPosition = 0;
  double _fontSize = 18;
  late final AcademyRepository _repo;

  @override
  void initState() {
    super.initState();
    _repo = ref.read(academyRepositoryProvider);
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    await _repo.touchLesson(widget.course.id, widget.lesson.id);
    final values = await Future.wait<Object?>([
      _repo.isBookmarked(widget.lesson.id),
      _repo.noteFor(widget.lesson.id),
      _repo.progressForCourse(widget.course.id),
    ]);
    if (!mounted) return;
    final progress = values[2]! as Map<String, Map<String, Object?>>;
    setState(() {
      _bookmarked = values[0]! as bool;
      _note.text = values[1]! as String;
      _completed = progress[widget.lesson.id]?['completed_at'] != null;
      _savedPosition =
          (progress[widget.lesson.id]?['reading_position'] as num?)
              ?.toDouble() ??
          0;
    });
  }

  void _queuePositionSave() {
    if (!_scroll.hasClients || _scroll.position.maxScrollExtent <= 0) return;
    _positionTimer?.cancel();
    _positionTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted || !_scroll.hasClients) return;
      final position = (_scroll.offset / _scroll.position.maxScrollExtent)
          .clamp(0.0, 1.0);
      _repo.saveReadingPosition(widget.course.id, widget.lesson.id, position);
    });
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note.text);
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Lesson note'),
        content: TextField(
          controller: controller,
          minLines: 3,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Write a private study note',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == null) return;
    await _repo.saveNote(widget.lesson.id, saved);
    if (mounted) setState(() => _note.text = saved.trim());
  }

  Future<void> _assessment() async {
    final passed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _AcademyAssessmentScreen(
          course: widget.course,
          lessonId: widget.lesson.id,
          title: 'Lesson check',
          questions: widget.lesson.questions,
          type: 'lesson',
          passingPercent: 80,
          onFinished: () {},
        ),
      ),
    );
    if (passed == true && mounted) {
      setState(() => _completed = true);
      widget.onChanged();
    }
  }

  @override
  void dispose() {
    _positionTimer?.cancel();
    if (_scroll.hasClients && _scroll.position.maxScrollExtent > 0) {
      _repo.saveReadingPosition(
        widget.course.id,
        widget.lesson.id,
        (_scroll.offset / _scroll.position.maxScrollExtent).clamp(0.0, 1.0),
      );
    }
    _repo.saveStudySession(
      courseId: widget.course.id,
      lessonId: widget.lesson.id,
      startedAt: _startedAt,
    );
    _scroll.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_restoredPosition && _savedPosition > 0) {
      _restoredPosition = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _scroll.hasClients) {
          _scroll.jumpTo(_scroll.position.maxScrollExtent * _savedPosition);
        }
      });
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
        actions: [
          IconButton(
            tooltip: 'Font size',
            onPressed: () => setState(
              () => _fontSize = _fontSize >= 24 ? 16 : _fontSize + 2,
            ),
            icon: const Icon(Icons.text_fields_rounded),
          ),
          IconButton(
            tooltip: 'Lesson note',
            onPressed: _editNote,
            icon: Icon(
              _note.text.isEmpty
                  ? Icons.edit_note_rounded
                  : Icons.sticky_note_2_rounded,
            ),
          ),
          IconButton(
            tooltip: _bookmarked ? 'Remove bookmark' : 'Bookmark lesson',
            onPressed: () async {
              await _repo.toggleBookmark(widget.lesson.id);
              if (mounted) setState(() => _bookmarked = !_bookmarked);
            },
            icon: Icon(
              _bookmarked
                  ? Icons.bookmark_rounded
                  : Icons.bookmark_outline_rounded,
            ),
          ),
        ],
      ),
      body: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollUpdateNotification) _queuePositionSave();
          return false;
        },
        child: ListView(
          key: PageStorageKey('academy:${widget.lesson.id}'),
          controller: _scroll,
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 40),
          children: [
            Text(
              widget.lesson.introduction,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                height: 1.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 17),
            _SectionTitle('Learning objectives'),
            _PlainCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in widget.lesson.objectives)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text('•  $item'),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            for (final (index, paragraph) in widget.lesson.content.indexed)
              Padding(
                padding: const EdgeInsets.only(bottom: 15),
                child: Text(
                  paragraph,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    fontSize: _fontSize,
                    height: 1.65,
                  ),
                ),
              ),
            if (widget.lesson.references.isNotEmpty) ...[
              _SectionTitle('Scripture references'),
              _PlainCard(
                child: Column(
                  children: [
                    for (final reference in widget.lesson.references)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.menu_book_rounded,
                          color: AppTheme.gold,
                        ),
                        title: Text(reference.label),
                        trailing: const Icon(Icons.open_in_new_rounded),
                        onTap: () => widget.openReference(reference),
                      ),
                  ],
                ),
              ),
            ],
            if (widget.lesson.keyTerms.isNotEmpty) ...[
              const SizedBox(height: 16),
              _SectionTitle('Key terms'),
              _PlainCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final term in widget.lesson.keyTerms.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: RichText(
                          text: TextSpan(
                            style: Theme.of(context).textTheme.bodyMedium,
                            children: [
                              TextSpan(
                                text: '${term.key}: ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(text: term.value),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            _SectionTitle('Reflect'),
            _PlainCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final question in widget.lesson.reflectionQuestions)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('•  $question'),
                    ),
                  if (_note.text.isNotEmpty)
                    Text(
                      'Your note: ${_note.text}',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionTitle('Lesson summary'),
            _PlainCard(
              child: Text(
                widget.lesson.summary,
                style: Theme.of(
                  context,
                ).textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _assessment,
              icon: Icon(
                _completed ? Icons.refresh_rounded : Icons.fact_check_rounded,
              ),
              label: Text(
                _completed ? 'Retake lesson check' : 'Take lesson check',
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Pass the assessment with 70% to complete this lesson.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _AcademyAssessmentScreen extends ConsumerStatefulWidget {
  const _AcademyAssessmentScreen({
    required this.course,
    required this.title,
    required this.questions,
    required this.type,
    required this.passingPercent,
    required this.onFinished,
    this.lessonId,
  });
  final AcademyCourse course;
  final String? lessonId;
  final String title, type;
  final List<AcademyQuestion> questions;
  final int passingPercent;
  final VoidCallback onFinished;
  @override
  ConsumerState<_AcademyAssessmentScreen> createState() =>
      _AcademyAssessmentScreenState();
}

class _AcademyAssessmentScreenState
    extends ConsumerState<_AcademyAssessmentScreen> {
  late final DateTime _startedAt = DateTime.now();
  final Map<int, int> _answers = {};
  int _current = 0;
  bool _submitted = false;
  bool _saving = false;
  int _score = 0;
  bool get _exam => widget.type == 'final';

  Future<void> _submit() async {
    if (_submitted || _saving || _answers.length != widget.questions.length)
      return;
    setState(() => _saving = true);
    final score = widget.questions.indexed
        .where((entry) => _answers[entry.$1] == entry.$2.correctIndex)
        .length;
    final passed =
        (score * 100 / widget.questions.length) >= widget.passingPercent;
    await ref
        .read(academyRepositoryProvider)
        .recordAttempt(
          courseId: widget.course.id,
          lessonId: widget.lessonId,
          type: widget.type,
          score: score,
          total: widget.questions.length,
          selectedAnswers: [
            for (var i = 0; i < widget.questions.length; i++) _answers[i] ?? -1,
          ],
          startedAt: _startedAt,
          passingPercent: widget.passingPercent,
        );
    if (passed && !_exam && widget.lessonId != null) {
      await ref
          .read(academyRepositoryProvider)
          .completeLesson(widget.course.id, widget.lessonId!);
    }
    if (!mounted) return;
    widget.onFinished();
    setState(() {
      _score = score;
      _submitted = true;
      _saving = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.questions.isEmpty)
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const _AcademyEmpty(
          icon: Icons.error_outline_rounded,
          title: 'Assessment unavailable',
          body: 'No questions are included for this course yet.',
        ),
      );
    if (_submitted) return _results(context);
    final question = widget.questions[_current];
    final selected = _answers[_current];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 10, 17, 30),
        children: [
          _PlainCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_exam ? 'Final examination' : 'Lesson check'} · Question ${_current + 1} of ${widget.questions.length}',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: AppTheme.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 9),
                LinearProgressIndicator(
                  value:
                      (_current + (selected == null ? 0 : 1)) /
                      widget.questions.length,
                  minHeight: 6,
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 18),
                Text(
                  question.prompt,
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
                if (question.type == AcademyQuestionType.trueFalse) ...[
                  const SizedBox(height: 6),
                  Text(
                    'True or false',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (final (index, option) in question.options.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: _AnswerOption(
                text: option,
                selected: selected == index,
                onTap: () => setState(() => _answers[_current] = index),
              ),
            ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _current == 0
                    ? null
                    : () => setState(() => _current--),
                icon: const Icon(Icons.chevron_left_rounded),
                label: const Text('Previous'),
              ),
              const Spacer(),
              if (_current + 1 < widget.questions.length)
                FilledButton.icon(
                  onPressed: selected == null
                      ? null
                      : () => setState(() => _current++),
                  icon: const Icon(Icons.chevron_right_rounded),
                  label: const Text('Next'),
                )
              else
                FilledButton.icon(
                  onPressed:
                      _saving || _answers.length != widget.questions.length
                      ? null
                      : _submit,
                  icon: _saving
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(_saving ? 'Saving…' : 'Submit'),
                ),
            ],
          ),
          if (_exam)
            Padding(
              padding: const EdgeInsets.only(top: 13),
              child: Text(
                'Answers are hidden until you submit the examination.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
        ],
      ),
    );
  }

  Widget _results(BuildContext context) {
    final percent = (_score * 100 / widget.questions.length);
    final passed = percent >= widget.passingPercent;
    return Scaffold(
      appBar: AppBar(title: Text('${widget.title} results')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(17, 12, 17, 40),
        children: [
          _PlainCard(
            child: Column(
              children: [
                Icon(
                  passed ? Icons.verified_rounded : Icons.menu_book_rounded,
                  color: passed ? Colors.green : AppTheme.gold,
                  size: 42,
                ),
                const SizedBox(height: 7),
                Text(
                  '${percent.toStringAsFixed(0)}%',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  '$_score of ${widget.questions.length} correct · ${passed ? 'Passed' : 'Keep studying'}',
                ),
                Text('Passing score: ${widget.passingPercent}%'),
              ],
            ),
          ),
          const SizedBox(height: 15),
          for (final (index, question) in widget.questions.indexed)
            _PlainCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Question ${index + 1}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppTheme.gold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    question.prompt,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Your answer: ${_answers[index] == null ? 'Not answered' : question.options[_answers[index]!]}',
                  ),
                  Text(
                    'Correct answer: ${question.correctAnswer}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(question.explanation),
                  const SizedBox(height: 4),
                  Text(
                    'Read: ${question.reference}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(passed),
            child: Text(passed ? 'Continue' : 'Back to course'),
          ),
        ],
      ),
    );
  }
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({
    required this.text,
    required this.selected,
    required this.onTap,
  });
  final String text;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surfaceContainerLow,
    borderRadius: BorderRadius.circular(16),
    child: InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    ),
  );
}

class _MyLearningScreen extends ConsumerWidget {
  const _MyLearningScreen({required this.openReference});
  final AcademyOpenReference openReference;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('My learning')),
    body: FutureBuilder<AcademyCatalog>(
      future: ref.read(academyRepositoryProvider).catalog(),
      builder: (context, catalogSnapshot) {
        if (!catalogSnapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        return FutureBuilder<Set<String>>(
          future: ref.read(academyRepositoryProvider).enrolledCourseIds(),
          builder: (context, enrollmentSnapshot) {
            if (!enrollmentSnapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final courses = catalogSnapshot.data!.courses
                .where((course) => enrollmentSnapshot.data!.contains(course.id))
                .toList();
            if (courses.isEmpty)
              return const _AcademyEmpty(
                icon: Icons.school_outlined,
                title: 'Your learning starts here',
                body: 'Enroll in a course from the library to see it here.',
              );
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final course in courses)
                  FutureBuilder<Map<String, Map<String, Object?>>>(
                    future: ref
                        .read(academyRepositoryProvider)
                        .progressForCourse(course.id),
                    builder: (context, progress) => _CourseCard(
                      course: course,
                      completedLessons: (progress.data?.values ?? [])
                          .where((row) => row['completed_at'] != null)
                          .length,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => _AcademyCourseScreen(
                            course: course,
                            openReference: openReference,
                            onChanged: () {},
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _AcademySavedItemsScreen extends ConsumerWidget {
  const _AcademySavedItemsScreen({
    required this.openReference,
    required this.bookmarks,
  });
  final AcademyOpenReference openReference;
  final bool bookmarks;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Text(bookmarks ? 'Bookmarked lessons' : 'My lesson notes'),
    ),
    body: FutureBuilder<AcademyCatalog>(
      future: ref.read(academyRepositoryProvider).catalog(),
      builder: (context, catalogSnapshot) {
        if (!catalogSnapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final repository = ref.read(academyRepositoryProvider);
        return FutureBuilder<List<Map<String, Object?>>>(
          future: bookmarks
              ? _bookmarkRecords(repository)
              : repository.savedNotes(),
          builder: (context, recordsSnapshot) {
            if (!recordsSnapshot.hasData)
              return const Center(child: CircularProgressIndicator());
            final catalog = catalogSnapshot.data!;
            final records = recordsSnapshot.data!;
            if (records.isEmpty) {
              return _AcademyEmpty(
                icon: bookmarks
                    ? Icons.bookmark_outline_rounded
                    : Icons.edit_note_rounded,
                title: bookmarks
                    ? 'No bookmarked lessons'
                    : 'No lesson notes yet',
                body: bookmarks
                    ? 'Bookmark a lesson to keep it close.'
                    : 'Add a private note while studying a lesson.',
              );
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final record in records)
                  Builder(
                    builder: (context) {
                      final id = record['lesson_id']! as String;
                      final course = catalog.courses
                          .where(
                            (item) =>
                                item.lessons.any((lesson) => lesson.id == id),
                          )
                          .firstOrNull;
                      final lesson = course?.lessons
                          .where((item) => item.id == id)
                          .firstOrNull;
                      if (course == null || lesson == null)
                        return const SizedBox.shrink();
                      return _PlainCard(
                        child: ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            bookmarks
                                ? Icons.bookmark_rounded
                                : Icons.sticky_note_2_rounded,
                            color: AppTheme.gold,
                          ),
                          title: Text(
                            lesson.title,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            bookmarks
                                ? course.title
                                : '${course.title}\n${record['content']}',
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => _AcademyCourseScreen(
                                course: course,
                                openReference: openReference,
                                onChanged: () {},
                                initialLessonId: id,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        );
      },
    ),
  );

  Future<List<Map<String, Object?>>> _bookmarkRecords(
    AcademyRepository repository,
  ) async => [
    for (final lessonId in await repository.bookmarkedLessonIds())
      {'lesson_id': lessonId},
  ];
}

class _AchievementsScreen extends ConsumerWidget {
  const _AchievementsScreen();
  static const achievements = <(String, String, IconData)>[
    ('first_light', 'First Light', Icons.light_mode_rounded),
    ('seeker_of_truth', 'Seeker of Truth', Icons.search_rounded),
    ('rooted_in_word', 'Rooted in the Word', Icons.menu_book_rounded),
    ('scripture_explorer', 'Scripture Explorer', Icons.explore_rounded),
    (
      'diligent_student',
      'Diligent Student',
      Icons.local_fire_department_rounded,
    ),
    ('bible_scholar', 'Bible Scholar', Icons.school_rounded),
    ('perfect_score', 'Perfect Score', Icons.stars_rounded),
    (
      'achievement_master',
      'Achievement Master',
      Icons.workspace_premium_rounded,
    ),
  ];
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: const Text('Achievements')),
    body: FutureBuilder<Set<String>>(
      future: ref.read(academyRepositoryProvider).achievements(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final (id, title, icon) in achievements)
              Card(
                elevation: 0,
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                child: ListTile(
                  leading: Icon(
                    icon,
                    color: snapshot.data!.contains(id)
                        ? AppTheme.gold
                        : Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  title: Text(title),
                  subtitle: Text(
                    snapshot.data!.contains(id)
                        ? 'Unlocked'
                        : 'Keep studying to unlock this achievement',
                  ),
                  trailing: Icon(
                    snapshot.data!.contains(id)
                        ? Icons.check_circle_rounded
                        : Icons.lock_outline_rounded,
                    color: snapshot.data!.contains(id) ? Colors.green : null,
                  ),
                ),
              ),
            const SizedBox(height: 8),
            const Text(
              'Achievements unlock from saved lesson, study-session, and examination activity.',
            ),
          ],
        );
      },
    ),
  );
}

class _CertificatesScreen extends ConsumerStatefulWidget {
  const _CertificatesScreen();
  @override
  ConsumerState<_CertificatesScreen> createState() =>
      _CertificatesScreenState();
}

class _CertificatesScreenState extends ConsumerState<_CertificatesScreen> {
  Future<List<Map<String, Object?>>>? _certificates;
  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() =>
      _certificates = ref.read(academyRepositoryProvider).certificates();

  Future<void> _share(
    Map<String, Object?> certificate,
    AcademyCourse course,
  ) async {
    final repository = ref.read(academyRepositoryProvider);
    final service = AcademyCertificateService();
    final studentName = certificate['student_name']! as String;
    final reference = certificate['reference']! as String;
    final score = (certificate['final_score'] as num).toDouble();
    final completedAt = DateTime.parse(
      certificate['completion_date']! as String,
    );
    if (kIsWeb) {
      final bytes = await service.createBytes(
        course: course,
        studentName: studentName,
        reference: reference,
        score: score,
        completedAt: completedAt,
      );
      await downloadBytesOnWeb(
        bytes,
        'veralume-certificate-$reference.pdf',
        'application/pdf',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Certificate PDF downloaded.')),
      );
      setState(_reload);
      return;
    }
    final file = await AcademyCertificateService().create(
      course: course,
      studentName: studentName,
      reference: reference,
      score: score,
      completedAt: completedAt,
    );
    await repository.saveCertificatePath(course.id, file.path);
    if (!mounted) return;
    final box = context.findRenderObject() as RenderBox?;
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Veralume Academy self-study certificate: ${course.title}',
        sharePositionOrigin: box == null
            ? null
            : box.localToGlobal(Offset.zero) & box.size,
      ),
    );
    if (mounted) setState(_reload);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Certificates')),
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: _certificates,
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty)
          return const _AcademyEmpty(
            icon: Icons.workspace_premium_outlined,
            title: 'No certificates yet',
            body:
                'Complete every lesson and pass a course final examination to earn one.',
          );
        return FutureBuilder<AcademyCatalog>(
          future: ref.read(academyRepositoryProvider).catalog(),
          builder: (context, catalog) {
            if (!catalog.hasData)
              return const Center(child: CircularProgressIndicator());
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final record in snapshot.data!)
                  Builder(
                    builder: (context) {
                      final course = catalog.data!.courses
                          .where((item) => item.id == record['course_id'])
                          .firstOrNull;
                      if (course == null) return const SizedBox.shrink();
                      return _PlainCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: AppTheme.gold,
                              size: 34,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              course.title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            Text(
                              'Completed ${(record['completion_date']! as String).substring(0, 10)} · score ${(record['final_score'] as num).toStringAsFixed(0)}%',
                            ),
                            Text('Reference ${record['reference']}'),
                            const SizedBox(height: 10),
                            FilledButton.icon(
                              onPressed: () => _share(record, course),
                              icon: const Icon(Icons.ios_share_rounded),
                              label: const Text('Generate and share PDF'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            );
          },
        );
      },
    ),
  );
}

class _AcademySettingsScreen extends ConsumerStatefulWidget {
  const _AcademySettingsScreen();
  @override
  ConsumerState<_AcademySettingsScreen> createState() =>
      _AcademySettingsScreenState();
}

class _AcademySettingsScreenState
    extends ConsumerState<_AcademySettingsScreen> {
  final _name = TextEditingController();
  bool _loading = true;
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    _name.text = await ref.read(academyRepositoryProvider).studentName();
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Academy settings')),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionTitle('Learner profile'),
              _PlainCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Display name for certificates'),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _name,
                      maxLength: 60,
                      decoration: const InputDecoration(hintText: 'Your name'),
                    ),
                    const SizedBox(height: 6),
                    FilledButton(
                      onPressed: () async {
                        await ref
                            .read(academyRepositoryProvider)
                            .saveStudentName(_name.text);
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Academy profile saved on this device.',
                              ),
                            ),
                          );
                      },
                      child: const Text('Save profile'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _SectionTitle('Local data'),
              _PlainCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Course content comes with Veralume. Notes, enrollment, attempts, and progress are stored locally.',
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => _confirmReset(context),
                      icon: const Icon(Icons.delete_outline_rounded),
                      label: const Text('Reset all Academy progress'),
                    ),
                  ],
                ),
              ),
            ],
          ),
  );
  Future<void> _confirmReset(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all Academy progress?'),
        content: const Text(
          'This removes Academy enrollments, lesson progress, notes, bookmarks, attempts, achievements, and certificates from this device. Bible data and saved verses are not affected.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset Academy'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await ref.read(academyRepositoryProvider).resetAllProgress();
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Academy progress reset.')));
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 12, 2, 8),
    child: Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
    ),
  );
}

class _PlainCard extends StatelessWidget {
  const _PlainCard({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 9),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(
        color: Theme.of(
          context,
        ).colorScheme.outlineVariant.withValues(alpha: .32),
      ),
    ),
    child: child,
  );
}

class _AcademyEmpty extends StatelessWidget {
  const _AcademyEmpty({
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title, body;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 42, color: AppTheme.gold),
          const SizedBox(height: 10),
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(
            body,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}

class _AcademyError extends StatelessWidget {
  const _AcademyError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 42,
            color: AppTheme.gold,
          ),
          const SizedBox(height: 10),
          Text(
            'Academy unavailable',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 5),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

String _levelName(AcademyLevel level) => switch (level) {
  AcademyLevel.beginner => 'Beginner',
  AcademyLevel.intermediate => 'Intermediate',
  AcademyLevel.advanced => 'Advanced',
  AcademyLevel.specialized => 'Specialized',
};
