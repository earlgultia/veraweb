class GratitudeEntry {
  const GratitudeEntry({
    required this.id,
    required this.date,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.scriptureReference,
  });

  final int id;
  final DateTime date;
  final String content;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? scriptureReference;

  factory GratitudeEntry.fromRow(Map<String, Object?> row) => GratitudeEntry(
    id: row['id'] as int,
    date: DateTime.parse(row['gratitude_date'] as String),
    content: row['content'] as String,
    scriptureReference: row['scripture_reference'] as String?,
    createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
    updatedAt: DateTime.parse(row['updated_at'] as String).toLocal(),
  );
}
