import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/gratitude_entry.dart';
import '../../data/repositories/gratitude_jar_repository.dart';
import '../widgets/glass_card.dart';

class GratitudeJarScreen extends StatefulWidget {
  const GratitudeJarScreen({super.key});

  @override
  State<GratitudeJarScreen> createState() => _GratitudeJarScreenState();
}

class _GratitudeJarScreenState extends State<GratitudeJarScreen> {
  final _repository = GratitudeJarRepository();
  late Future<List<GratitudeEntry>> _entries;
  DateTime? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _entries = _repository.entries();
  }

  void _refresh() => setState(() => _entries = _repository.entries());

  Future<void> _addEntry() async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _GratitudeEntryDialog(repository: _repository),
    );
    if (saved == true && mounted) _refresh();
  }

  Future<void> _editEntry(GratitudeEntry entry) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _GratitudeEntryDialog(
        repository: _repository,
        entry: entry,
      ),
    );
    if (saved == true && mounted) _refresh();
  }

  Future<void> _deleteEntry(GratitudeEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this gratitude?'),
        content: const Text('This entry will be deleted from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repository.delete(entry.id);
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Gratitude Jar'),
      actions: [
        IconButton(
          tooltip: 'Add gratitude',
          onPressed: _addEntry,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: _addEntry,
      icon: const Icon(Icons.add_rounded),
      label: const Text('Add gratitude'),
    ),
    body: FutureBuilder<List<GratitudeEntry>>(
      future: _entries,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Your Gratitude Jar could not be opened: ${snapshot.error}'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final allEntries = snapshot.data!;
        final months = <String, DateTime>{};
        for (final entry in allEntries) {
          months.putIfAbsent(_monthKey(entry.date), () => entry.date);
        }
        final selectedKey = _selectedMonth == null
            ? null
            : _monthKey(_selectedMonth!);
        final visible = selectedKey == null
            ? allEntries
            : allEntries
                  .where((entry) => _monthKey(entry.date) == selectedKey)
                  .toList();
        final grouped = <String, List<GratitudeEntry>>{};
        for (final entry in visible) {
          grouped.putIfAbsent(_monthKey(entry.date), () => []).add(entry);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
          children: [
            GlassCard(
              child: Row(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: AppTheme.gold.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.local_florist_rounded,
                      color: AppTheme.gold,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Text(
                      'Collect the good gifts in your days. Every entry is saved privately on this device.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'MONTHLY COLLECTIONS',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppTheme.gold,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.1,
              ),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterChip(
                  label: const Text('All months'),
                  selected: selectedKey == null,
                  onSelected: (_) => setState(() => _selectedMonth = null),
                ),
                for (final month in months.values)
                  FilterChip(
                    label: Text(_monthLabel(month)),
                    selected: selectedKey == _monthKey(month),
                    onSelected: (_) => setState(() => _selectedMonth = month),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (visible.isEmpty)
              GlassCard(
                child: Column(
                  children: [
                    const Icon(
                      Icons.favorite_border_rounded,
                      size: 42,
                      color: AppTheme.gold,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      allEntries.isEmpty
                          ? 'Your jar is ready for its first note.'
                          : 'No entries in this month yet.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _addEntry,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Add today’s gratitude'),
                    ),
                  ],
                ),
              )
            else
              for (final group in grouped.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 8, 2, 9),
                  child: Text(
                    _monthLabel(DateTime.parse('${group.key}-01')),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                for (final entry in group.value)
                  _GratitudeEntryCard(
                    entry: entry,
                    onEdit: () => _editEntry(entry),
                    onDelete: () => _deleteEntry(entry),
                  ),
              ],
          ],
        );
      },
    ),
  );
}

class _GratitudeEntryCard extends StatelessWidget {
  const _GratitudeEntryCard({
    required this.entry,
    required this.onEdit,
    required this.onDelete,
  });

  final GratitudeEntry entry;
  final VoidCallback onEdit, onDelete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: GlassCard(
      padding: const EdgeInsets.fromLTRB(16, 13, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.today_rounded,
                size: 17,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _dateLabel(entry.date),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10, bottom: 4),
            child: Text(entry.content),
          ),
          if (entry.scriptureReference?.isNotEmpty ?? false)
            Padding(
              padding: const EdgeInsets.only(top: 8, right: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.menu_book_rounded,
                    size: 17,
                    color: AppTheme.gold,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      entry.scriptureReference!,
                      style: const TextStyle(
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

class _GratitudeEntryDialog extends StatefulWidget {
  const _GratitudeEntryDialog({required this.repository, this.entry});

  final GratitudeJarRepository repository;
  final GratitudeEntry? entry;

  @override
  State<_GratitudeEntryDialog> createState() => _GratitudeEntryDialogState();
}

class _GratitudeEntryDialogState extends State<_GratitudeEntryDialog> {
  late final TextEditingController _content = TextEditingController(
    text: widget.entry?.content ?? '',
  );
  late final TextEditingController _scripture = TextEditingController(
    text: widget.entry?.scriptureReference ?? '',
  );
  late DateTime _date = widget.entry?.date ?? DateTime.now();
  bool _saving = false;

  @override
  void dispose() {
    _content.dispose();
    _scripture.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _save() async {
    if (_content.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await widget.repository.save(
        id: widget.entry?.id,
        date: _date,
        content: _content.text,
        scriptureReference: _scripture.text,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save this entry.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.entry == null ? 'Add gratitude' : 'Edit gratitude'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_rounded),
              label: Text(_dateLabel(_date)),
            ),
          ),
          TextField(
            controller: _content,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'What are you thankful for?',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _scripture,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Scripture (optional)',
              hintText: 'Psalm 107:1',
              prefixIcon: Icon(Icons.menu_book_rounded),
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: _saving ? null : () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: _saving ? null : _save,
        child: _saving
            ? const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Save'),
      ),
    ],
  );
}

String _monthKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}';

String _monthLabel(DateTime date) =>
    '${_monthNames[date.month - 1]} ${date.year}';

String _dateLabel(DateTime date) =>
    '${_monthNames[date.month - 1]} ${date.day}, ${date.year}';

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];
