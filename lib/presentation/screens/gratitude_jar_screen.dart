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
    if (saved == true && mounted) {
      await _playSaveAnimation();
      if (mounted) _refresh();
    }
  }

  Future<void> _editEntry(GratitudeEntry entry) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _GratitudeEntryDialog(
        repository: _repository,
        entry: entry,
      ),
    );
    if (saved == true && mounted) {
      await _playSaveAnimation();
      if (mounted) _refresh();
    }
  }

  Future<void> _playSaveAnimation() => showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Saving gratitude',
    barrierColor: Colors.black.withValues(alpha: .12),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => const _GratitudeSaveAnimation(),
  );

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

class _GratitudeSaveAnimation extends StatefulWidget {
  const _GratitudeSaveAnimation();

  @override
  State<_GratitudeSaveAnimation> createState() =>
      _GratitudeSaveAnimationState();
}

class _GratitudeSaveAnimationState extends State<_GratitudeSaveAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..forward();

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pop();
      }
    });
  }

  double _value(double begin, double end, Curve curve) {
    final progress = ((_controller.value - begin) / (end - begin))
        .clamp(0.0, 1.0);
    return curve.transform(progress);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final progress = _controller.value;
            final jarPop = _value(0, .34, Curves.easeOutBack);
            final lidOpening = _value(.24, .43, Curves.easeOutBack);
            final lidClosing = _value(.72, .90, Curves.easeInCubic);
            final lidAngle = -.82 * (lidOpening - lidClosing);
            final fold = _value(.02, .25, Curves.easeInOutCubic);
            final flight = _value(.40, .80, Curves.easeInCubic);
            final fade = 1 - _value(.72, .84, Curves.easeInCubic);
            final centerX = constraints.maxWidth / 2;
            final jarTop = constraints.maxHeight * .53;
            final paperStart = constraints.maxHeight * .34;
            final paperTop = paperStart +
                (jarTop + 30 - paperStart) * flight;
            final jarScale = .62 + .38 * jarPop;
            final paperScale = 1 - .64 * flight;

            return Stack(
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: .5 * (1 - progress),
                    child: const ColoredBox(color: Colors.black12),
                  ),
                ),
                Positioned(
                  left: centerX - 66,
                  top: jarTop,
                  width: 132,
                  height: 148,
                  child: Transform.scale(
                    scale: jarScale,
                    alignment: Alignment.bottomCenter,
                    child: _AnimatedGratitudeJar(lidAngle: lidAngle),
                  ),
                ),
                Positioned(
                  left: centerX - 35,
                  top: paperTop,
                  width: 70,
                  height: 88,
                  child: Opacity(
                    opacity: fade,
                    child: Transform.rotate(
                      angle: -.12 * (1 - flight),
                      child: Transform.scale(
                        scale: paperScale,
                        alignment: Alignment.topCenter,
                        child: Transform(
                          alignment: Alignment.center,
                          transform: Matrix4.diagonal3Values(
                            1 - .48 * fold,
                            1 - .30 * fold,
                            1,
                          ),
                          child: const _FoldedGratitudePaper(),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: constraints.maxHeight * .76,
                  child: Opacity(
                    opacity: (1 - _value(.78, 1, Curves.easeInCubic)) * .8,
                    child: Text(
                      'Tucking your gratitude away',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
}

class _FoldedGratitudePaper extends StatelessWidget {
  const _FoldedGratitudePaper();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFFFFFDF5),
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: const Color(0xFFD7CDAF)),
      boxShadow: const [
        BoxShadow(color: Colors.black26, blurRadius: 12, offset: Offset(0, 5)),
      ],
    ),
    child: CustomPaint(
      painter: _PaperFoldPainter(),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.favorite_rounded,
              size: 18,
              color: AppTheme.gold.withValues(alpha: .9),
            ),
            const SizedBox(height: 5),
            Container(height: 2, color: const Color(0xFFD8D0BC)),
            const SizedBox(height: 5),
            Container(height: 2, width: 32, color: const Color(0xFFD8D0BC)),
          ],
        ),
      ),
    ),
  );
}

class _PaperFoldPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final fold = Path()
      ..moveTo(size.width - 18, 0)
      ..lineTo(size.width, 18)
      ..lineTo(size.width - 18, 18)
      ..close();
    canvas.drawPath(fold, Paint()..color = const Color(0xFFEAE4D5));
  }

  @override
  bool shouldRepaint(covariant _PaperFoldPainter oldDelegate) => false;
}

class _AnimatedGratitudeJar extends StatelessWidget {
  const _AnimatedGratitudeJar({required this.lidAngle});

  final double lidAngle;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.topCenter,
    clipBehavior: Clip.none,
    children: [
      Positioned(
        top: 31,
        child: Container(
          width: 126,
          height: 111,
          decoration: BoxDecoration(
            color: const Color(0xFF8A5CB5).withValues(alpha: .25),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.white.withValues(alpha: .58),
                const Color(0xFFD8C5F0).withValues(alpha: .52),
                const Color(0xFF8A5CB5).withValues(alpha: .68),
              ],
            ),
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(25),
              bottom: Radius.circular(34),
            ),
            border: Border.all(color: Colors.white70, width: 2),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 18,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: const Center(
            child: Icon(
              Icons.favorite_rounded,
              color: Color(0xFF7251B5),
              size: 40,
            ),
          ),
        ),
      ),
      Positioned(
        top: 23,
        child: Container(
          width: 92,
          height: 16,
          decoration: BoxDecoration(
            color: const Color(0xFF51406D),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFE8DBF7), width: 2),
          ),
        ),
      ),
      Positioned(
        top: 16,
        child: Transform.rotate(
          angle: lidAngle,
          alignment: Alignment.centerLeft,
          child: Container(
            width: 106,
            height: 14,
            decoration: BoxDecoration(
              color: AppTheme.gold,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white70, width: 1.5),
              boxShadow: const [
                BoxShadow(color: Colors.black26, blurRadius: 7, offset: Offset(0, 3)),
              ],
            ),
          ),
        ),
      ),
    ],
  );
}
