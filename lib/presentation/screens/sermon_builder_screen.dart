import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/download_bytes.dart';
import '../../data/models/bible_models.dart';
import '../../data/models/journey_models.dart';
import '../../data/repositories/bible_repository.dart';
import '../../data/repositories/sermon_builder_repository.dart';
import '../../data/services/sermon_pdf_service.dart';
import '../providers/app_providers.dart';
import 'journey_screens.dart';

class SermonBuilderScreen extends ConsumerStatefulWidget {
  const SermonBuilderScreen({super.key, required this.openPassage});
  final OpenJourneyPassage openPassage;

  @override
  ConsumerState<SermonBuilderScreen> createState() =>
      _SermonBuilderScreenState();
}

class _SermonBuilderScreenState extends ConsumerState<SermonBuilderScreen> {
  String _query = '';
  String _status = 'All';
  late Future<List<Map<String, Object?>>> _sermons;

  SermonBuilderRepository get _repo =>
      ref.read(sermonBuilderRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() {
    _sermons = _repo.sermons(query: _query, status: _status);
  }

  Future<void> _openEditor(String id) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _SermonEditorScreen(sermonId: id, openPassage: widget.openPassage),
      ),
    );
    if (!mounted) return;
    setState(_refresh);
  }

  Future<void> _create() async {
    final id = await _repo.createSermon();
    if (mounted) await _openEditor(id);
  }

  Future<void> _templates() async {
    final templates = await _repo.templates();
    if (!mounted) return;
    final selected = await showModalBottomSheet<Map<String, Object?>>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text(
              'Start with a template',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            for (final template in templates)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppTheme.gold.withValues(alpha: .15),
                  foregroundColor: AppTheme.gold,
                  child: Icon(_templateIcon(template['title']! as String)),
                ),
                title: Text(template['title']! as String),
                subtitle: Text(template['description']! as String),
                onTap: () => Navigator.pop(context, template),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    final id = await _repo.createFromTemplate(selected);
    if (mounted) await _openEditor(id);
  }

  Future<void> _backup() async {
    try {
      final path = await _repo.createBackup();
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], subject: 'Veralume sermon backup'),
      );
    } catch (error) {
      _message('Backup failed: $error');
    }
  }

  Future<void> _restore() async {
    final files = await _repo.backups();
    if (!mounted) return;
    final selected = await showModalBottomSheet<File>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(
              title: Text('Restore a local backup'),
              subtitle: Text(
                'Restoring replaces the Sermon Studio data on this device.',
              ),
            ),
            if (files.isEmpty)
              const ListTile(title: Text('No local backups found')),
            for (final file in files)
              ListTile(
                title: Text(file.uri.pathSegments.last),
                leading: const Icon(Icons.backup_rounded),
                onTap: () => Navigator.pop(context, file),
              ),
          ],
        ),
      ),
    );
    if (selected == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Replace Sermon Studio data?'),
        content: const Text(
          'This restores the backup and replaces current sermons, outlines, slides, and saved resources on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Restore backup'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await _repo.restoreBackup(selected);
      if (mounted) setState(_refresh);
      _message('Sermon backup restored.');
    } catch (error) {
      _message('Could not restore backup: $error');
    }
  }

  void _message(String value) {
    if (mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(value)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Sermon Studio'),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Sermon backup options',
          onSelected: (value) => value == 'backup' ? _backup() : _restore(),
          itemBuilder: (_) => const [
            PopupMenuItem(
              value: 'backup',
              child: Row(
                children: [
                  Icon(Icons.backup_outlined),
                  SizedBox(width: 12),
                  Text('Create backup'),
                ],
              ),
            ),
            PopupMenuItem(
              value: 'restore',
              child: Row(
                children: [
                  Icon(Icons.settings_backup_restore_rounded),
                  SizedBox(width: 12),
                  Text('Restore backup'),
                ],
              ),
            ),
          ],
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _create,
      icon: const Icon(Icons.add_rounded),
      label: const Text('New sermon'),
    ),
    body: SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => setState(_refresh),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
          children: [
            _StudioIntro(onTemplates: _templates),
            const SizedBox(height: 16),
            TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: 'Search sermons or passages',
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) => setState(() {
                _query = value;
                _refresh();
              }),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final value in [
                    'All',
                    'Draft',
                    'In Progress',
                    'Ready to Preach',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(value),
                        selected: _status == value,
                        onSelected: (_) => setState(() {
                          _status = value;
                          _refresh();
                        }),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            FutureBuilder<List<Map<String, Object?>>>(
              future: _sermons,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData)
                  return const Padding(
                    padding: EdgeInsets.all(32),
                    child: Center(child: CircularProgressIndicator()),
                  );
                final rows = snapshot.data ?? [];
                if (rows.isEmpty)
                  return _EmptySermons(
                    onCreate: _create,
                    onTemplate: _templates,
                  );
                return Column(
                  children: [
                    for (final sermon in rows)
                      _SermonCard(
                        sermon: sermon,
                        onTap: () => _openEditor(sermon['id']! as String),
                        onMore: (value) async {
                          final id = sermon['id']! as String;
                          if (value == 'duplicate')
                            await _repo.duplicateSermon(id);
                          if (value == 'favorite')
                            await _repo.toggleFavorite(
                              id,
                              (sermon['is_favorite'] as int? ?? 0) == 0,
                            );
                          if (value == 'archive')
                            await _repo.archive(
                              id,
                              (sermon['is_archived'] as int? ?? 0) == 0,
                            );
                          if (value == 'delete') await _repo.deleteSermon(id);
                          if (mounted) setState(_refresh);
                        },
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    ),
  );
}

IconData _templateIcon(String title) {
  final name = title.toLowerCase();
  if (name.contains('expository')) return Icons.menu_book_rounded;
  if (name.contains('topical')) return Icons.category_rounded;
  if (name.contains('textual')) return Icons.format_quote_rounded;
  if (name.contains('narrative')) return Icons.auto_stories_rounded;
  if (name.contains('evangelistic')) return Icons.campaign_rounded;
  if (name.contains('youth')) return Icons.groups_rounded;
  if (name.contains('devotional')) return Icons.self_improvement_rounded;
  if (name.contains('thanksgiving')) return Icons.volunteer_activism_rounded;
  if (name.contains('revival')) return Icons.local_fire_department_rounded;
  if (name.contains('funeral')) return Icons.spa_rounded;
  return Icons.article_rounded;
}

class _StudioIntro extends StatelessWidget {
  const _StudioIntro({required this.onTemplates});
  final VoidCallback onTemplates;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
    decoration: BoxDecoration(
      color: Theme.of(
        context,
      ).colorScheme.surfaceContainerHighest.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Row(
      children: [
        const Icon(Icons.menu_book_rounded, color: AppTheme.gold, size: 26),
        const SizedBox(width: 12),
        const Expanded(
          child: Text(
            'Plan, outline, and write your next sermon.',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton.filledTonal(
          tooltip: 'Browse sermon templates',
          onPressed: onTemplates,
          icon: const Icon(Icons.dashboard_customize_rounded),
        ),
      ],
    ),
  );
}

class _EmptySermons extends StatelessWidget {
  const _EmptySermons({required this.onCreate, required this.onTemplate});
  final VoidCallback onCreate;
  final VoidCallback onTemplate;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Column(
      children: [
        const Icon(Icons.edit_note_rounded, size: 44, color: AppTheme.gold),
        const SizedBox(height: 10),
        const Text('Your sermon workspace starts here.'),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(
              onPressed: onCreate,
              child: const Text('Create a sermon'),
            ),
            TextButton(
              onPressed: onTemplate,
              child: const Text('Use a template'),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SermonCard extends StatelessWidget {
  const _SermonCard({
    required this.sermon,
    required this.onTap,
    required this.onMore,
  });
  final Map<String, Object?> sermon;
  final VoidCallback onTap;
  final ValueChanged<String> onMore;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 10),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: ListTile(
      contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: AppTheme.gold.withValues(alpha: .16),
        child: const Icon(Icons.article_outlined, color: AppTheme.gold),
      ),
      title: Text(
        sermon['title'] as String? ?? 'Untitled sermon',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          sermon['main_scripture'],
          sermon['status'],
          sermon['sermon_type'],
        ].whereType<String>().where((e) => e.isNotEmpty).join('  ·  '),
        maxLines: 2,
      ),
      trailing: PopupMenuButton<String>(
        onSelected: onMore,
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'favorite', child: Text('Toggle favorite')),
          PopupMenuItem(value: 'duplicate', child: Text('Make a copy')),
          PopupMenuItem(value: 'archive', child: Text('Archive / restore')),
          PopupMenuItem(value: 'delete', child: Text('Delete')),
        ],
      ),
    ),
  );
}

class _EditorSectionHeading extends StatelessWidget {
  const _EditorSectionHeading({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, color: AppTheme.gold),
      const SizedBox(width: 9),
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
      ),
    ],
  );
}

class _SermonEditorScreen extends ConsumerStatefulWidget {
  const _SermonEditorScreen({
    required this.sermonId,
    required this.openPassage,
  });
  final String sermonId;
  final OpenJourneyPassage openPassage;
  @override
  ConsumerState<_SermonEditorScreen> createState() =>
      _SermonEditorScreenState();
}

class _SermonEditorScreenState extends ConsumerState<_SermonEditorScreen>
    with SingleTickerProviderStateMixin {
  final Map<String, TextEditingController> _fields = {};
  final _manuscript = TextEditingController();
  final _pdf = SermonPdfService();
  late final TabController _tabs = TabController(length: 4, vsync: this);
  late Future<Map<String, Object?>?> _sermon;
  late Future<List<Map<String, Object?>>> _outline;
  late Future<List<Map<String, Object?>>> _scriptures;
  late Future<List<Map<String, Object?>>> _slides;
  late Future<(List<Map<String, Object?>>, List<Map<String, Object?>>)>
  _resources;
  Timer? _saveDebounce;
  bool _saving = false;
  bool _loaded = false;
  String _status = 'Draft';
  String _moreSection = 'Slides';

  SermonBuilderRepository get _repo =>
      ref.read(sermonBuilderRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _sermon = _repo.sermon(widget.sermonId);
    _outline = _repo.outline(widget.sermonId);
    _scriptures = _repo.scriptures(widget.sermonId);
    _slides = _repo.slides(widget.sermonId);
    _resources = _loadResources();
  }

  Future<(List<Map<String, Object?>>, List<Map<String, Object?>>)>
  _loadResources() async => (
    await _repo.library('sermon_illustrations'),
    await _repo.library('sermon_insights'),
  );

  void _controllers(Map<String, Object?> sermon) {
    if (_loaded) return;
    for (final field in [
      'title',
      'description',
      'main_scripture',
      'sermon_type',
      'category',
      'target_audience',
      'language',
      'occasion',
      'theme',
      'objective',
      'key_message',
    ]) {
      _fields[field] = TextEditingController(
        text: sermon[field]?.toString() ?? '',
      );
      _fields[field]!.addListener(_scheduleSave);
    }
    _fields['estimated_minutes'] = TextEditingController(
      text: (sermon['estimated_minutes'] ?? 30).toString(),
    );
    _fields['estimated_minutes']!.addListener(_scheduleSave);
    _manuscript.text = sermon['manuscript'] as String? ?? '';
    _manuscript.addListener(_onManuscriptChanged);
    _status = sermon['status'] as String? ?? 'Draft';
    _loaded = true;
  }

  void _scheduleSave() {
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 550), _save);
  }

  void _onManuscriptChanged() {
    _scheduleSave();
    if (mounted) setState(() {});
  }

  Future<void> _save() async {
    if (!_loaded) return;
    if (mounted) setState(() => _saving = true);
    final values = {
      for (final entry in _fields.entries) entry.key: entry.value.text,
    };
    final mins = int.tryParse(values.remove('estimated_minutes') ?? '') ?? 30;
    await _repo.saveSermon(widget.sermonId, {
      ...values,
      'estimated_minutes': mins,
      'manuscript': _manuscript.text,
      'status': _status,
    });
    if (mounted) setState(() => _saving = false);
  }

  void _reloadOutline() =>
      setState(() => _outline = _repo.outline(widget.sermonId));
  void _reloadScriptures() =>
      setState(() => _scriptures = _repo.scriptures(widget.sermonId));
  void _reloadSlides() =>
      setState(() => _slides = _repo.slides(widget.sermonId));
  void _reloadResources() => setState(() => _resources = _loadResources());

  Future<void> _addResource({required bool illustration}) async {
    final title = TextEditingController();
    final reference = TextEditingController();
    final first = TextEditingController();
    final second = TextEditingController();
    final third = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          illustration ? 'Save an illustration' : 'Save a study insight',
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: reference,
                decoration: InputDecoration(
                  labelText: illustration
                      ? 'Related Scripture'
                      : 'Bible reference',
                ),
              ),
              TextField(
                controller: first,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: illustration ? 'Description' : 'Observation',
                ),
              ),
              TextField(
                controller: second,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: illustration ? 'Main lesson' : 'Interpretation',
                ),
              ),
              if (!illustration)
                TextField(
                  controller: third,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(labelText: 'Application'),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save locally'),
          ),
        ],
      ),
    );
    if (saved != true || title.text.trim().isEmpty) return;
    final values = illustration
        ? {
            'title': title.text.trim(),
            'related_scripture': reference.text.trim(),
            'description': first.text.trim(),
            'main_lesson': second.text.trim(),
            'reflection': second.text.trim(),
          }
        : {
            'title': title.text.trim(),
            'bible_reference': reference.text.trim(),
            'observation': first.text.trim(),
            'interpretation': second.text.trim(),
            'application': third.text.trim(),
            'reflection': third.text.trim(),
          };
    final id = await _repo.saveLibraryItem(
      illustration ? 'sermon_illustrations' : 'sermon_insights',
      values,
    );
    await _repo.linkLibraryItem(
      table: illustration
          ? 'sermon_illustration_links'
          : 'sermon_insight_links',
      sermonId: widget.sermonId,
      itemId: id,
    );
    _reloadResources();
  }

  Future<void> _addOutline({String? parentId}) async {
    final title = await _textDialog('Outline section', initial: 'New section');
    if (title == null || title.trim().isEmpty) return;
    await _repo.addOutlineItem(
      widget.sermonId,
      title: title.trim(),
      parentId: parentId,
    );
    _reloadOutline();
  }

  Future<String?> _textDialog(String title, {String initial = ''}) async {
    final controller = TextEditingController(text: initial);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 1,
          maxLines: 4,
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
  }

  Future<void> _addScripture() async {
    final passage = await showModalBottomSheet<Map<String, Object?>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) =>
          _OfflinePassagePicker(repository: ref.read(bibleRepositoryProvider)),
    );
    if (passage == null) return;
    await _repo.addScripture(widget.sermonId, passage);
    _reloadScriptures();
  }

  Future<void> _editOutline(Map<String, Object?> item) async {
    final title = await _textDialog(
      'Edit outline section',
      initial: item['title'] as String? ?? '',
    );
    if (title == null) return;
    await _repo.updateOutlineItem(item['id']! as String, {'title': title});
    _reloadOutline();
  }

  Future<void> _editSlide(Map<String, Object?>? slide) async {
    final title = TextEditingController(
      text: slide?['title'] as String? ?? 'New slide',
    );
    final content = TextEditingController(
      text: slide?['content'] as String? ?? '',
    );
    final notes = TextEditingController(
      text: slide?['speaker_notes'] as String? ?? '',
    );
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(slide == null ? 'New slide' : 'Edit slide'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: title,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              TextField(
                controller: content,
                minLines: 3,
                maxLines: 7,
                decoration: const InputDecoration(labelText: 'Slide text'),
              ),
              TextField(
                controller: notes,
                minLines: 2,
                maxLines: 5,
                decoration: const InputDecoration(labelText: 'Presenter notes'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result != true) return;
    if (slide == null) {
      final id = await _repo.addSlide(widget.sermonId);
      await _repo.saveSlide(id, {
        'title': title.text,
        'content': content.text,
        'speaker_notes': notes.text,
      });
    } else {
      await _repo.saveSlide(slide['id']! as String, {
        'title': title.text,
        'content': content.text,
        'speaker_notes': notes.text,
      });
    }
    _reloadSlides();
  }

  Future<void> _export({bool slides = false}) async {
    await _save();
    final sermon = await _repo.sermon(widget.sermonId);
    if (sermon == null) return;
    final title = sermon['title'] as String? ?? 'Sermon';
    File? file;
    Uint8List? bytes;
    if (slides) {
      final rows = await _repo.slides(widget.sermonId);
      if (kIsWeb) {
        bytes = _pdf.exportSlidesBytes(title: title, slides: rows);
      } else {
        file = await _pdf.exportSlides(title: title, slides: rows);
      }
    } else {
      final outline = await _repo.outline(widget.sermonId);
      final sections = <(String, String)>[
        (
          'Sermon details',
          'Main Scripture: ${sermon['main_scripture'] ?? ''}\nTheme: ${sermon['theme'] ?? ''}\nKey message: ${sermon['key_message'] ?? ''}\nObjective: ${sermon['objective'] ?? ''}\nStatus: ${sermon['status'] ?? 'Draft'}',
        ),
        for (final item in outline)
          (
            item['title'] as String? ?? 'Section',
            item['content'] as String? ?? '',
          ),
        ('Manuscript', sermon['manuscript'] as String? ?? ''),
      ];
      if (kIsWeb) {
        bytes = _pdf.exportDocumentBytes(title: title, sections: sections);
      } else {
        file = await _pdf.exportDocument(title: title, sections: sections);
      }
    }
    final fileName =
        '${title.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')}-${DateTime.now().millisecondsSinceEpoch}.pdf';
    await _repo.recordExport(
      sermonId: widget.sermonId,
      title: title,
      type: slides ? 'slides-pdf' : 'sermon-pdf',
      filePath: kIsWeb ? 'browser-download:$fileName' : file!.path,
    );
    if (kIsWeb) {
      await downloadBytesOnWeb(bytes!, fileName, 'application/pdf');
    } else {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file!.path)], subject: title),
      );
    }
  }

  Future<void> _present(List<Map<String, Object?>> slides) async {
    if (slides.isEmpty) {
      await _editSlide(null);
      return;
    }
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => _PresenterScreen(slides: slides)));
  }

  @override
  void dispose() {
    _saveDebounce?.cancel();
    if (_loaded) _save();
    for (final controller in _fields.values) {
      controller.removeListener(_scheduleSave);
      controller.dispose();
    }
    _manuscript.removeListener(_onManuscriptChanged);
    _manuscript.dispose();
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, Object?>?>(
    future: _sermon,
    builder: (context, snapshot) {
      final sermon = snapshot.data;
      if (sermon == null)
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: CircularProgressIndicator()),
        );
      _controllers(sermon);
      final title = _fields['title']!;
      return Scaffold(
        appBar: AppBar(
          title: Text(
            title.text.isEmpty ? 'Sermon editor' : title.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            if (_saving)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              const Tooltip(
                message: 'Saved on this device',
                child: Icon(Icons.check_circle_rounded, color: AppTheme.gold),
              ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'export') _export();
                if (value == 'slides') _export(slides: true);
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'export',
                  child: Text('Export sermon PDF'),
                ),
                PopupMenuItem(
                  value: 'slides',
                  child: Text('Export presentation PDF'),
                ),
              ],
            ),
          ],
        ),
        body: Column(
          children: [
            TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: const [
                Tab(text: 'Plan'),
                Tab(text: 'Outline'),
                Tab(text: 'Write'),
                Tab(text: 'More'),
              ],
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _detailsTab(),
                  _outlineTab(),
                  _manuscriptTab(),
                  _moreTab(),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _detailsTab() => ListView(
    padding: const EdgeInsets.all(18),
    children: [
      const _EditorSectionHeading(
        icon: Icons.edit_note_rounded,
        title: 'Message plan',
      ),
      const SizedBox(height: 10),
      TextFormField(
        controller: _fields['title'],
        decoration: const InputDecoration(
          labelText: 'Sermon title',
          prefixIcon: Icon(Icons.title_rounded),
        ),
      ),
      const SizedBox(height: 10),
      DropdownButtonFormField<String>(
        initialValue: _status,
        decoration: const InputDecoration(labelText: 'Preparation status'),
        items: const [
          DropdownMenuItem(value: 'Draft', child: Text('Draft')),
          DropdownMenuItem(value: 'In Progress', child: Text('In Progress')),
          DropdownMenuItem(
            value: 'Ready to Preach',
            child: Text('Ready to Preach'),
          ),
        ],
        onChanged: (value) {
          if (value != null) {
            setState(() => _status = value);
            _scheduleSave();
          }
        },
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _fields['main_scripture'],
        decoration: const InputDecoration(
          labelText: 'Main Bible passage',
          prefixIcon: Icon(Icons.menu_book_rounded),
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _fields['key_message'],
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Main message',
          hintText: 'What should listeners remember?',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: TextField(
              controller: _fields['target_audience'],
              decoration: const InputDecoration(labelText: 'For whom?'),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 112,
            child: TextField(
              controller: _fields['estimated_minutes'],
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Minutes'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _fields['objective'],
        decoration: const InputDecoration(
          labelText: 'Purpose',
          hintText: 'What response are you inviting?',
        ),
      ),
      const SizedBox(height: 10),
      TextField(
        controller: _fields['description'],
        minLines: 2,
        maxLines: 4,
        decoration: const InputDecoration(
          labelText: 'Preparation notes',
          alignLabelWithHint: true,
        ),
      ),
      const SizedBox(height: 10),
      Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('More details'),
          subtitle: const Text('Type, topic, occasion, and language'),
          children: [
            for (final field in [
              'sermon_type',
              'category',
              'language',
              'occasion',
              'theme',
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: _fields[field],
                  decoration: InputDecoration(labelText: _label(field)),
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      const _EditorSectionHeading(
        icon: Icons.auto_stories_rounded,
        title: 'Bible passages',
      ),
      const SizedBox(height: 4),
      const Text('Choose passages from the bundled offline Bible.'),
      const SizedBox(height: 8),
      _scriptureList(),
    ],
  );

  Widget _moreTab() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: SegmentedButton<String>(
          segments: const [
            ButtonSegment(
              value: 'Slides',
              icon: Icon(Icons.slideshow_rounded),
              label: Text('Slides'),
            ),
            ButtonSegment(
              value: 'Library',
              icon: Icon(Icons.collections_bookmark_rounded),
              label: Text('Idea library'),
            ),
          ],
          selected: {_moreSection},
          onSelectionChanged: (value) =>
              setState(() => _moreSection = value.first),
        ),
      ),
      Expanded(
        child: _moreSection == 'Slides' ? _slidesTab() : _resourcesTab(),
      ),
    ],
  );

  Widget _outlineTab() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Expanded(
              child: Text(
                'Build the message structure; drag to reorder sections.',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              onPressed: _addOutline,
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: _outline,
          builder: (context, snapshot) {
            final items = snapshot.data ?? [];
            if (items.isEmpty)
              return const Center(
                child: Text('Add your first outline section.'),
              );
            return ReorderableListView.builder(
              itemCount: items.length,
              onReorderItem: (oldIndex, newIndex) {
                final reordered = [...items];
                final item = reordered.removeAt(oldIndex);
                reordered.insert(newIndex, item);
                _repo
                    .reorderOutline(
                      widget.sermonId,
                      reordered.map((e) => e['id']! as String).toList(),
                    )
                    .then((_) => _reloadOutline());
              },
              itemBuilder: (context, index) {
                final item = items[index];
                final depth = _depth(item, items);
                return ListTile(
                  key: ValueKey(item['id']),
                  contentPadding: EdgeInsets.only(
                    left: 16 + depth * 22,
                    right: 8,
                  ),
                  leading: const Icon(Icons.drag_handle_rounded),
                  title: Text(item['title'] as String? ?? 'Section'),
                  subtitle: Text(item['section_type'] as String? ?? 'Point'),
                  onTap: () => _editOutline(item),
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'child')
                        await _addOutline(parentId: item['id']! as String);
                      if (value == 'delete') {
                        await _repo.deleteOutlineItem(item['id']! as String);
                        _reloadOutline();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'child',
                        child: Text('Add nested point'),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete section'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );

  int _depth(Map<String, Object?> item, List<Map<String, Object?>> all) {
    var depth = 0;
    var parent = item['parent_id'];
    var guard = 0;
    while (parent != null && guard++ < all.length) {
      final found = all.where((row) => row['id'] == parent);
      if (found.isEmpty) break;
      parent = found.first['parent_id'];
      depth++;
    }
    return depth.clamp(0, 4);
  }

  Widget _scriptureList() => FutureBuilder<List<Map<String, Object?>>>(
    future: _scriptures,
    builder: (context, snapshot) {
      final rows = snapshot.data ?? [];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final passage in rows)
            Card(
              margin: const EdgeInsets.only(bottom: 7),
              child: ListTile(
                dense: true,
                leading: const Icon(
                  Icons.menu_book_rounded,
                  color: AppTheme.gold,
                ),
                title: Text(
                  '${passage['book_name']} ${passage['chapter']}:${passage['start_verse']}${passage['end_verse'] == passage['start_verse'] ? '' : '-${passage['end_verse']}'}',
                ),
                subtitle: Text(
                  '${passage['role']} · ${passage['explanation'] ?? ''}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () async => widget.openPassage(
                  PassageReference(
                    passage['book_order']! as int,
                    passage['chapter']! as int,
                    startVerse: passage['start_verse']! as int,
                    endVerse: passage['end_verse']! as int,
                  ),
                ),
                trailing: IconButton(
                  tooltip: 'Remove passage',
                  onPressed: () async {
                    await _repo.deleteScripture(passage['id']! as String);
                    _reloadScriptures();
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(
                'No passages added yet.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: _addScripture,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add passage'),
            ),
          ),
        ],
      );
    },
  );
  Widget _manuscriptTab() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${_manuscript.text.trim().isEmpty ? 0 : _manuscript.text.trim().split(RegExp(r'\s+')).length} words · auto-saved on this device',
              ),
            ),
            IconButton(
              tooltip: 'Export sermon PDF',
              onPressed: _export,
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
          ],
        ),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: TextField(
            controller: _manuscript,
            expands: true,
            minLines: null,
            maxLines: null,
            textAlignVertical: TextAlignVertical.top,
            decoration: InputDecoration(
              hintText:
                  'Write your sermon manuscript…\n\nUse clear paragraphs and headings. Your changes are saved automatically.',
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
      ),
    ],
  );

  Widget _slidesTab() => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const Expanded(child: Text('Presentation and speaker notes')),
            IconButton(
              onPressed: () => _editSlide(null),
              icon: const Icon(Icons.add_circle_outline_rounded),
            ),
            IconButton(
              tooltip: 'Present slides',
              onPressed: () async =>
                  _present(await _repo.slides(widget.sermonId)),
              icon: const Icon(Icons.present_to_all_rounded),
            ),
            IconButton(
              tooltip: 'Export slide PDF',
              onPressed: () => _export(slides: true),
              icon: const Icon(Icons.picture_as_pdf_outlined),
            ),
          ],
        ),
      ),
      Expanded(
        child: FutureBuilder<List<Map<String, Object?>>>(
          future: _slides,
          builder: (context, snapshot) {
            final rows = snapshot.data ?? [];
            if (rows.isEmpty)
              return const Center(
                child: Text('Add slides for a simple offline presentation.'),
              );
            return ReorderableListView.builder(
              itemCount: rows.length,
              onReorderItem: (oldIndex, newIndex) async {
                final reordered = [...rows];
                final item = reordered.removeAt(oldIndex);
                reordered.insert(newIndex, item);
                await _repo.reorderSlides(
                  widget.sermonId,
                  reordered.map((e) => e['id']! as String).toList(),
                );
                _reloadSlides();
              },
              itemBuilder: (context, index) {
                final slide = rows[index];
                return ListTile(
                  key: ValueKey(slide['id']),
                  leading: const Icon(Icons.drag_handle_rounded),
                  title: Text(slide['title'] as String? ?? 'Slide'),
                  subtitle: Text(
                    slide['content'] as String? ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _editSlide(slide),
                  trailing: IconButton(
                    onPressed: () async {
                      await _repo.deleteSlide(slide['id']! as String);
                      _reloadSlides();
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );

  Widget _resourcesTab() =>
      FutureBuilder<(List<Map<String, Object?>>, List<Map<String, Object?>>)>(
        future: _resources,
        builder: (context, snapshot) {
          final resources = snapshot.data;
          if (resources == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              const Text(
                'Save reusable ideas on this device and attach them to your sermon.',
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _addResource(illustration: true),
                    icon: const Icon(Icons.lightbulb_outline_rounded),
                    label: const Text('New illustration'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _addResource(illustration: false),
                    icon: const Icon(Icons.psychology_alt_rounded),
                    label: const Text('New study insight'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _resourceGroup(
                title: 'Illustration library',
                table: 'sermon_illustration_links',
                rows: resources.$1,
                icon: Icons.lightbulb_outline_rounded,
              ),
              _resourceGroup(
                title: 'Study insights',
                table: 'sermon_insight_links',
                rows: resources.$2,
                icon: Icons.psychology_alt_rounded,
              ),
            ],
          );
        },
      );

  Widget _resourceGroup({
    required String title,
    required String table,
    required List<Map<String, Object?>> rows,
    required IconData icon,
  }) => FutureBuilder<List<Map<String, Object?>>>(
    future: _repo.linkedLibraryItems(table: table, sermonId: widget.sermonId),
    builder: (context, linkedSnapshot) {
      final linked = (linkedSnapshot.data ?? [])
          .map((row) => row['id'])
          .toSet();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('No saved items yet.'),
            ),
          for (final row in rows)
            Card(
              child: ListTile(
                leading: Icon(icon, color: AppTheme.gold),
                title: Text(row['title'] as String? ?? ''),
                subtitle: Text(
                  (row['description'] ??
                          row['observation'] ??
                          row['reflection'] ??
                          '')
                      .toString(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: IconButton(
                  tooltip: linked.contains(row['id'])
                      ? 'Remove from sermon'
                      : 'Attach to sermon',
                  icon: Icon(
                    linked.contains(row['id'])
                        ? Icons.link_off_rounded
                        : Icons.link_rounded,
                  ),
                  onPressed: () async {
                    final itemId = row['id']! as String;
                    if (linked.contains(itemId)) {
                      await _repo.unlinkLibraryItem(
                        table: table,
                        sermonId: widget.sermonId,
                        itemId: itemId,
                      );
                    } else {
                      await _repo.linkLibraryItem(
                        table: table,
                        sermonId: widget.sermonId,
                        itemId: itemId,
                      );
                    }
                    _reloadResources();
                  },
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _OfflinePassagePicker extends StatefulWidget {
  const _OfflinePassagePicker({required this.repository});
  final BibleRepository repository;
  @override
  State<_OfflinePassagePicker> createState() => _OfflinePassagePickerState();
}

class _OfflinePassagePickerState extends State<_OfflinePassagePicker> {
  late Future<List<BibleVersion>> _versions;
  List<BibleBook> _books = [];
  List<int> _chapterCounts = [];
  List<int> _verseNumbers = [];
  int? _versionId;
  int? _bookId;
  int _bookOrder = 1;
  int _chapter = 1;
  int _start = 1;
  int _end = 1;
  @override
  void initState() {
    super.initState();
    _versions = widget.repository.versions().then((versions) {
      if (versions.isNotEmpty) _loadBooks(versions.first.id);
      return versions;
    });
  }

  Future<void> _loadBooks(int versionId) async {
    _versionId = versionId;
    _books = await widget.repository.books(versionId);
    if (_books.isNotEmpty) await _loadChapters(_books.first);
    if (mounted) setState(() {});
  }

  Future<void> _loadChapters(BibleBook book) async {
    _bookId = book.id;
    _bookOrder = book.order;
    final count = await widget.repository.chapterCount(book.id);
    _chapterCounts = List.generate(count, (i) => i + 1);
    if (_chapterCounts.isNotEmpty) await _loadVerses(book, 1);
  }

  Future<void> _loadVerses(BibleBook book, int chapter) async {
    _chapter = chapter;
    final verses = await widget.repository.chapter(book.id, chapter);
    _verseNumbers = verses.map((v) => v.number).toList();
    if (_verseNumbers.isEmpty) _verseNumbers = [1];
    _start = _verseNumbers.first;
    _end = _verseNumbers.last;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        MediaQuery.viewInsetsOf(context).bottom + 18,
      ),
      child: FutureBuilder<List<BibleVersion>>(
        future: _versions,
        builder: (context, snapshot) {
          final versions = snapshot.data ?? [];
          if (snapshot.connectionState == ConnectionState.waiting)
            return const SizedBox(
              height: 240,
              child: Center(child: CircularProgressIndicator()),
            );
          if (versions.isEmpty || _books.isEmpty)
            return const SizedBox(
              height: 240,
              child: Center(child: Text('Offline Bible data is unavailable.')),
            );
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose an offline passage',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  initialValue: _versionId,
                  decoration: const InputDecoration(labelText: 'Translation'),
                  items: [
                    for (final version in versions)
                      DropdownMenuItem(
                        value: version.id,
                        child: Text(version.name),
                      ),
                  ],
                  onChanged: (id) {
                    if (id != null) _loadBooks(id);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _bookId,
                  decoration: const InputDecoration(labelText: 'Book'),
                  items: [
                    for (final book in _books)
                      DropdownMenuItem(value: book.id, child: Text(book.name)),
                  ],
                  onChanged: (id) {
                    final book = _books.where((b) => b.id == id).firstOrNull;
                    if (book != null) _loadChapters(book);
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _chapterCounts.contains(_chapter)
                            ? _chapter
                            : null,
                        decoration: const InputDecoration(labelText: 'Chapter'),
                        items: [
                          for (final chapter in _chapterCounts)
                            DropdownMenuItem(
                              value: chapter,
                              child: Text('$chapter'),
                            ),
                        ],
                        onChanged: (chapter) {
                          final book = _books
                              .where((b) => b.id == _bookId)
                              .firstOrNull;
                          if (book != null && chapter != null)
                            _loadVerses(book, chapter);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _verseNumbers.contains(_start)
                            ? _start
                            : null,
                        decoration: const InputDecoration(
                          labelText: 'From verse',
                        ),
                        items: [
                          for (final verse in _verseNumbers)
                            DropdownMenuItem(
                              value: verse,
                              child: Text('$verse'),
                            ),
                        ],
                        onChanged: (value) {
                          if (value != null)
                            setState(() {
                              _start = value;
                              if (_end < value) _end = value;
                            });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  initialValue: _verseNumbers.contains(_end) ? _end : null,
                  decoration: const InputDecoration(labelText: 'To verse'),
                  items: [
                    for (final verse in _verseNumbers.where((n) => n >= _start))
                      DropdownMenuItem(value: verse, child: Text('$verse')),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _end = value);
                  },
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _bookId == null
                        ? null
                        : () => Navigator.pop(context, {
                            'version_id': _versionId,
                            'book_id': _bookId,
                            'book_order': _bookOrder,
                            'book_name': _books
                                .firstWhere((b) => b.id == _bookId)
                                .name,
                            'chapter': _chapter,
                            'start_verse': _start,
                            'end_verse': _end,
                          }),
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add passage'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}

class _PresenterScreen extends StatefulWidget {
  const _PresenterScreen({required this.slides});
  final List<Map<String, Object?>> slides;
  @override
  State<_PresenterScreen> createState() => _PresenterScreenState();
}

class _PresenterScreenState extends State<_PresenterScreen> {
  int _index = 0;
  @override
  Widget build(BuildContext context) {
    final slide = widget.slides[_index];
    return Scaffold(
      backgroundColor: const Color(0xff10192b),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'SLIDE ${_index + 1} / ${widget.slides.length}',
                    style: const TextStyle(
                      color: AppTheme.gold,
                      letterSpacing: 1.3,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    color: Colors.white,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                slide['title'] as String? ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                slide['content'] as String? ?? '',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 23,
                  height: 1.5,
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    color: Colors.white,
                    onPressed: _index == 0
                        ? null
                        : () => setState(() => _index--),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                  Text(
                    '${_index + 1} of ${widget.slides.length}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  IconButton(
                    color: Colors.white,
                    onPressed: _index == widget.slides.length - 1
                        ? null
                        : () => setState(() => _index++),
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

String _label(String key) => key
    .split('_')
    .map(
      (word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}',
    )
    .join(' ');
