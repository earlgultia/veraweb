import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../../domain/academy/academy_models.dart';

class AcademyCertificateService {
  Future<File> create({
    required AcademyCourse course,
    required String studentName,
    required String reference,
    required double score,
    required DateTime completedAt,
  }) async {
    final bytes = await createBytes(
      course: course,
      studentName: studentName,
      reference: reference,
      score: score,
      completedAt: completedAt,
    );
    final root = await getDatabasesPath();
    final directory = Directory(path.join(root, 'academy_certificates'));
    await directory.create(recursive: true);
    final file = File(path.join(directory.path, '$reference.pdf'));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  Future<Uint8List> createBytes({
    required AcademyCourse course,
    required String studentName,
    required String reference,
    required double score,
    required DateTime completedAt,
  }) async => Uint8List.fromList(
    _pdfBytes(
      course: course,
      studentName: studentName,
      reference: reference,
      score: score,
      completedAt: completedAt,
    ),
  );

  List<int> _pdfBytes({
    required AcademyCourse course,
    required String studentName,
    required String reference,
    required double score,
    required DateTime completedAt,
  }) {
    final commands = StringBuffer()
      ..writeln('q')
      ..writeln('0.988 0.980 0.949 rg 0 0 612 792 re f')
      ..writeln('0.66 0.48 0.18 RG 2 w 32 32 548 728 re S')
      ..writeln('0.82 0.70 0.43 RG 0.8 w 42 42 528 708 re S')
      // A restrained corner detail anchors the page and leaves a generous
      // clear zone for long names and course titles.
      ..writeln('0.66 0.48 0.18 RG 1.2 w 58 696 m 58 742 l 104 742 l S')
      ..writeln('58 50 m 58 96 l 104 50 l S')
      ..writeln('554 696 m 554 742 l 508 742 l S')
      ..writeln('554 50 m 554 96 l 508 50 l S');

    _centered(
      commands,
      'VERALUME ACADEMY',
      13,
      696,
      '/F2',
      color: '0.08 0.12 0.21',
    );
    _centered(commands, 'CERTIFICATE', 30, 646, '/F2', color: '0.66 0.48 0.18');
    _centered(
      commands,
      'OF COMPLETION',
      15,
      620,
      '/F1',
      color: '0.42 0.32 0.17',
    );
    commands.writeln('0.82 0.70 0.43 RG 0.8 w 236 599 m 376 599 l S');
    _centered(
      commands,
      'This certificate is presented to',
      13,
      565,
      '/F1',
      color: '0.08 0.12 0.21',
    );

    final studentLines = _wrappedLines(
      _pdfText(studentName),
      460,
      25,
      '/F2',
      maxLines: 2,
    );
    _centeredLines(
      commands,
      studentLines,
      25,
      526,
      '/F2',
      color: '0.08 0.12 0.21',
      maxWidth: 460,
    );

    _centered(
      commands,
      'for completing the self-study course',
      13,
      469,
      '/F1',
      color: '0.08 0.12 0.21',
    );
    final courseLines = _wrappedLines(
      _pdfText(course.title),
      460,
      20,
      '/F2',
      maxLines: 3,
    );
    _centeredLines(
      commands,
      courseLines,
      20,
      432,
      '/F2',
      color: '0.08 0.12 0.21',
      maxWidth: 460,
    );

    _centered(
      commands,
      'FINAL EXAMINATION SCORE  |  ${score.toStringAsFixed(0)}%',
      12,
      340,
      '/F2',
      color: '0.42 0.32 0.17',
    );
    _centered(
      commands,
      'Completed ${_date(completedAt)}',
      12,
      315,
      '/F1',
      color: '0.42 0.32 0.17',
    );

    commands
      ..writeln('0.82 0.70 0.43 RG 1 w 170 251 m 442 251 l S')
      ..writeln('0.66 0.48 0.18 rg 306 268 m 316 258 l 306 248 l 296 258 l f');
    _centered(
      commands,
      'VERALUME ACADEMY',
      11,
      228,
      '/F2',
      color: '0.08 0.12 0.21',
    );
    _centered(
      commands,
      'SELF-STUDY CERTIFICATE',
      9,
      211,
      '/F1',
      color: '0.42 0.32 0.17',
    );

    _centered(
      commands,
      'Self-study completion; not an accredited qualification.',
      9,
      112,
      '/F1',
      color: '0.42 0.32 0.17',
    );
    _centered(
      commands,
      'Certificate reference: ${_pdfText(reference)}',
      9,
      88,
      '/F1',
      color: '0.42 0.32 0.17',
    );
    commands.writeln('Q');

    final stream = commands.toString();
    final objects = <String>[
      '<< /Type /Catalog /Pages 2 0 R >>',
      '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Resources << /Font << /F1 4 0 R /F2 5 0 R >> >> /Contents 6 0 R >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Times-Roman /Encoding /WinAnsiEncoding >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Times-Bold /Encoding /WinAnsiEncoding >>',
      '<< /Length ${utf8.encode(stream).length} >>\nstream\n${stream}endstream',
    ];
    final pdf = StringBuffer('%PDF-1.4\n%VERALUME\n');
    final offsets = <int>[0];
    for (var index = 0; index < objects.length; index++) {
      offsets.add(utf8.encode(pdf.toString()).length);
      pdf
        ..write('${index + 1} 0 obj\n')
        ..write('${objects[index]}\nendobj\n');
    }
    final xrefOffset = utf8.encode(pdf.toString()).length;
    pdf
      ..write('xref\n0 ${objects.length + 1}\n')
      ..write('0000000000 65535 f \n');
    for (final offset in offsets.skip(1)) {
      pdf.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    pdf
      ..write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n')
      ..write('startxref\n$xrefOffset\n%%EOF');
    return utf8.encode(pdf.toString());
  }

  void _centered(
    StringBuffer out,
    String text,
    double size,
    int y,
    String font, {
    String color = '0.08 0.12 0.21',
    double maxWidth = 500,
  }) {
    _centeredLines(
      out,
      [text],
      size,
      y,
      font,
      color: color,
      maxWidth: maxWidth,
    );
  }

  void _centeredLines(
    StringBuffer out,
    List<String> lines,
    double size,
    int firstY,
    String font, {
    required String color,
    double maxWidth = 500,
    double lineHeight = 29,
  }) {
    for (var index = 0; index < lines.length; index++) {
      final text = lines[index];
      var fittedSize = size;
      var width = _estimatedWidth(text, fittedSize, font);
      while (width > maxWidth && fittedSize > 9) {
        fittedSize -= .5;
        width = _estimatedWidth(text, fittedSize, font);
      }
      final x = ((612 - width) / 2).round();
      final y = firstY - (index * lineHeight).round();
      out.writeln(
        '$color rg BT $font ${fittedSize.toStringAsFixed(1)} Tf 1 0 0 1 $x $y Tm ($text) Tj ET',
      );
    }
  }

  List<String> _wrappedLines(
    String text,
    double maxWidth,
    double size,
    String font, {
    required int maxLines,
  }) {
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      final candidate = current.isEmpty ? word : '$current $word';
      if (current.isNotEmpty &&
          _estimatedWidth(candidate, size, font) > maxWidth) {
        lines.add(current);
        current = word;
      } else {
        current = candidate;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    if (lines.length <= maxLines) return lines;
    final visible = lines.take(maxLines).toList();
    var last = visible.last;
    while (last.isNotEmpty &&
        _estimatedWidth('$last...', size, font) > maxWidth) {
      final boundary = last.lastIndexOf(' ');
      if (boundary < 0) {
        last = last.substring(0, last.length - 1);
      } else {
        last = last.substring(0, boundary);
      }
    }
    visible[visible.length - 1] = '$last...';
    return visible;
  }

  double _estimatedWidth(String text, double size, String font) {
    var units = 0.0;
    for (final char in text.runes) {
      final glyph = String.fromCharCode(char);
      if ('ilI.,:;!\'|'.contains(glyph)) {
        units += .25;
      } else if ('mwMW@%&'.contains(glyph)) {
        units += font == '/F2' ? .78 : .82;
      } else if ('frt()[]'.contains(glyph)) {
        units += .34;
      } else if (glyph == ' ') {
        units += .28;
      } else if (glyph.toUpperCase() == glyph &&
          RegExp(r'[A-Z0-9]').hasMatch(glyph)) {
        units += font == '/F2' ? .62 : .59;
      } else {
        units += font == '/F2' ? .52 : .5;
      }
    }
    return units * size;
  }

  String _pdfText(String input) => input
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('…', '...')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '?')
      .replaceAll('\\', r'\\')
      .replaceAll('(', r'\(')
      .replaceAll(')', r'\)');

  String _date(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
}
