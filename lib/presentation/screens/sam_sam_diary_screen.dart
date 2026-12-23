import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/repositories/sam_sam_diary_repository.dart';
import '../widgets/glass_card.dart';
import 'gratitude_jar_screen.dart';

class SamSamDiaryScreen extends StatefulWidget {
  const SamSamDiaryScreen({
    super.key,
    required this.openConversation,
  });

  final Future<void> Function(String id) openConversation;

  @override
  State<SamSamDiaryScreen> createState() => _SamSamDiaryScreenState();
}

class _SamSamDiaryScreenState extends State<SamSamDiaryScreen> {
  final _repository = SamSamDiaryRepository();
  late Future<(List<SamSamConversation>, List<SamSamDiaryNote>)> _data;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  void _refresh() => _data = Future.wait<Object?>([
    _repository.conversations(),
    _repository.notes(),
  ]).then((values) => (
    values[0] as List<SamSamConversation>,
    values[1] as List<SamSamDiaryNote>,
  ));

  Future<void> _addNote([SamSamDiaryNote? note]) async {
    final controller = TextEditingController(text: note?.content ?? '');
    final content = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(note == null ? 'A note for your diary' : 'Edit note'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 7,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Write a thought, reflection, or prayer…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save note'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (content == null || content.trim().isEmpty) return;
    await _repository.saveNote(id: note?.id, content: content);
    if (mounted) setState(_refresh);
  }

  Future<void> _deleteNote(SamSamDiaryNote note) async {
    await _repository.deleteNote(note.id);
    if (mounted) setState(_refresh);
  }

  Future<void> _deleteConversation(SamSamConversation conversation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this conversation?'),
        content: const Text('It will be removed from this device.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _repository.deleteConversation(conversation.id);
    if (mounted) setState(_refresh);
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Sam-Sam Companion Diary'),
        bottom: const TabBar(
          tabs: [
            Tab(icon: Icon(Icons.forum_outlined), text: 'Conversations'),
            Tab(icon: Icon(Icons.edit_note_rounded), text: 'Notes'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'New note',
            onPressed: _addNote,
            icon: const Icon(Icons.note_add_outlined),
          ),
        ],
      ),
      body: FutureBuilder<(List<SamSamConversation>, List<SamSamDiaryNote>)>(
        future: _data,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('The diary could not be loaded.'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return TabBarView(
            children: [
              _ConversationList(
                conversations: snapshot.data!.$1,
                onOpen: (id) async {
                  await widget.openConversation(id);
                  if (mounted) setState(_refresh);
                },
                onDelete: _deleteConversation,
                onOpenGratitude: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const GratitudeJarScreen(),
                  ),
                ),
              ),
              _NoteList(
                notes: snapshot.data!.$2,
                onAdd: _addNote,
                onEdit: _addNote,
                onDelete: _deleteNote,
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _ConversationList extends StatelessWidget {
  const _ConversationList({
    required this.conversations,
    required this.onOpen,
    required this.onDelete,
    required this.onOpenGratitude,
  });

  final List<SamSamConversation> conversations;
  final ValueChanged<String> onOpen;
  final ValueChanged<SamSamConversation> onDelete;
  final VoidCallback onOpenGratitude;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
    children: [
      _DiaryFeatureCard(
        icon: Icons.local_florist_rounded,
        title: 'Gratitude Jar',
        subtitle: 'Revisit the good gifts you have collected.',
        onTap: onOpenGratitude,
      ),
      const SizedBox(height: 16),
      Text(
        'SAVED CONVERSATIONS',
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: AppTheme.gold,
          fontWeight: FontWeight.w900,
          letterSpacing: 1,
        ),
      ),
      const SizedBox(height: 8),
      if (conversations.isEmpty)
        const _DiaryEmpty(
          icon: Icons.forum_outlined,
          message: 'Your Sam-Sam conversations will be saved here on this device.',
        )
      else
        for (final conversation in conversations)
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.chat_bubble_outline_rounded),
              ),
              title: Text(
                conversation.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                '${conversation.messages.length} messages · ${_diaryDate(conversation.updatedAt)}',
              ),
              trailing: IconButton(
                tooltip: 'Delete conversation',
                onPressed: () => onDelete(conversation),
                icon: const Icon(Icons.delete_outline_rounded),
              ),
              onTap: () => onOpen(conversation.id),
            ),
          ),
    ],
  );
}

class _NoteList extends StatelessWidget {
  const _NoteList({
    required this.notes,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  final List<SamSamDiaryNote> notes;
  final VoidCallback onAdd;
  final ValueChanged<SamSamDiaryNote> onEdit, onDelete;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 32),
    children: [
      if (notes.isEmpty)
        _DiaryEmpty(
          icon: Icons.edit_note_rounded,
          message: 'Save personal reflections and reminders in your private diary.',
          action: onAdd,
        )
      else
        for (final note in notes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: GlassCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.edit_note_rounded, color: AppTheme.gold),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_diaryDate(note.updatedAt))),
                      PopupMenuButton<String>(
                        onSelected: (action) => action == 'edit'
                            ? onEdit(note)
                            : onDelete(note),
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'edit', child: Text('Edit')),
                          PopupMenuItem(value: 'delete', child: Text('Delete')),
                        ],
                      ),
                    ],
                  ),
                  Text(note.content),
                ],
              ),
            ),
          ),
      if (notes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a diary note'),
          ),
        ),
    ],
  );
}

class _DiaryFeatureCard extends StatelessWidget {
  const _DiaryFeatureCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title, subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GlassCard(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: AppTheme.gold, size: 30),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
              Text(subtitle),
            ],
          ),
        ),
        const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      ],
    ),
  );
}

class _DiaryEmpty extends StatelessWidget {
  const _DiaryEmpty({
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final VoidCallback? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 42, color: AppTheme.gold),
        const SizedBox(height: 10),
        Text(message, textAlign: TextAlign.center),
        if (action != null) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: action,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add a diary note'),
          ),
        ],
      ],
    ),
  );
}

String _diaryDate(DateTime date) =>
    '${date.month}/${date.day}/${date.year}';
