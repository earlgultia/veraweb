import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class SermonPdfService {
  Future<File> exportDocument({
    required String title,
    required List<(String, String)> sections,
    bool landscape = false,
  }) async {
    return _write(
      title: title,
      lines: _documentLines(sections),
      landscape: landscape,
    );
  }

  Uint8List exportDocumentBytes({
    required String title,
    required List<(String, String)> sections,
    bool landscape = false,
  }) => Uint8List.fromList(
    _buildPdf(
      title: title,
      lines: _documentLines(sections),
      landscape: landscape,
    ),
  );

  Future<File> exportSlides({
    required String title,
    required List<Map<String, Object?>> slides,
  }) async {
    return _write(title: title, lines: _slideLines(slides), landscape: true);
  }

  Uint8List exportSlidesBytes({
    required String title,
    required List<Map<String, Object?>> slides,
  }) => Uint8List.fromList(
    _buildPdf(title: title, lines: _slideLines(slides), landscape: true),
  );

  List<(String, bool)> _documentLines(List<(String, String)> sections) {
    final lines = <(String, bool)>[];
    for (final (heading, body) in sections) {
      if (heading.trim().isNotEmpty) lines.add((heading.trim(), true));
      for (final paragraph in body.split(RegExp(r'\r?\n'))) {
        lines.addAll(_wrap(paragraph, 92).map((line) => (line, false)));
      }
      lines.add(('', false));
    }
    return lines;
  }

  List<(String, bool)> _slideLines(List<Map<String, Object?>> slides) {
    final lines = <(String, bool)>[];
    for (var i = 0; i < slides.length; i++) {
      final slide = slides[i];
      lines.add((
        'SLIDE ${i + 1}  ·  ${slide['slide_type'] ?? 'Message'}',
        true,
      ));
      lines.addAll(
        _wrap(
          (slide['title'] as String? ?? '').trim(),
          56,
        ).map((line) => (line, true)),
      );
      lines.addAll(
        _wrap(
          (slide['content'] as String? ?? '').trim(),
          74,
        ).map((line) => (line, false)),
      );
      final notes = (slide['speaker_notes'] as String? ?? '').trim();
      if (notes.isNotEmpty) {
        lines.add(('Speaker notes', true));
        lines.addAll(_wrap(notes, 78).map((line) => (line, false)));
      }
      lines.add(('', false));
    }
    return lines;
  }

  Future<File> _write({
    required String title,
    required List<(String, bool)> lines,
    required bool landscape,
  }) async {
    final bytes = _buildPdf(title: title, lines: lines, landscape: landscape);
    final directory = Directory(
      path.join(await getDatabasesPath(), 'sermon_exports'),
    );
    await directory.create(recursive: true);
    final safeTitle = title
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final file = File(
      path.join(
        directory.path,
        '${safeTitle.isEmpty ? 'sermon' : safeTitle}-${DateTime.now().millisecondsSinceEpoch}.pdf',
      ),
    );
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  List<int> _buildPdf({
    required String title,
    required List<(String, bool)> lines,
    required bool landscape,
  }) {
    const portrait = (595.0, 842.0);
    const pageSize = portrait;
    final width = landscape ? pageSize.$2 : pageSize.$1;
    final height = landscape ? pageSize.$1 : pageSize.$2;
    final perPage = landscape ? 30 : 43;
    final pages = <List<(String, bool)>>[];
    for (var offset = 0; offset < lines.length; offset += perPage) {
      pages.add(lines.skip(offset).take(perPage).toList());
    }
    if (pages.isEmpty) pages.add([(title, true)]);
    final objects = <String>[
      '<< /Type /Catalog /Pages 2 0 R >>',
      '<< /Type /Pages /Kids [${[for (var i = 0; i < pages.length; i++) '${4 + i * 2} 0 R'].join(' ')}] /Count ${pages.length} >>',
      '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>',
    ];
    for (var index = 0; index < pages.length; index++) {
      final content = _pageContent(
        title: title,
        lines: pages[index],
        width: width,
        height: height,
        pageNumber: index + 1,
        pageCount: pages.length,
      );
      final streamLength = utf8.encode(content).length;
      objects.add(
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 $width $height] /Resources << /Font << /F1 3 0 R >> >> /Contents ${5 + index * 2} 0 R >>',
      );
      objects.add('<< /Length $streamLength >>\nstream\n${content}endstream');
    }
    final output = StringBuffer('%PDF-1.4\n%VERALUME SERMON STUDIO\n');
    final offsets = <int>[0];
    for (var i = 0; i < objects.length; i++) {
      offsets.add(utf8.encode(output.toString()).length);
      output
        ..write('${i + 1} 0 obj\n')
        ..write('${objects[i]}\nendobj\n');
    }
    final xref = utf8.encode(output.toString()).length;
    output..write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
    for (final offset in offsets.skip(1)) {
      output.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
    }
    output
      ..write('trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n')
      ..write('startxref\n$xref\n%%EOF');
    return utf8.encode(output.toString());
  }

  String _pageContent({
    required String title,
    required List<(String, bool)> lines,
    required double width,
    required double height,
    required int pageNumber,
    required int pageCount,
  }) {
    final out = StringBuffer()
      ..writeln('q 0.98 0.97 0.94 rg 0 0 $width $height re f Q')
      ..writeln(
        '0.67 0.49 0.2 RG 1.2 w 34 34 ${width - 68} ${height - 68} re S',
      )
      ..writeln(
        '0.08 0.14 0.22 rg BT /F1 9 Tf 1 0 0 1 48 ${height - 48} Tm (VERALUME SERMON BUILDER STUDIO) Tj ET',
      );
    var y = height - 84.0;
    for (final (text, heading) in lines) {
      if (y < 62) break;
      final safe = _pdfText(text);
      if (safe.isEmpty) {
        y -= 10;
        continue;
      }
      final fontSize = heading ? 12 : 9.5;
      final verticalSpace = heading ? 23 : 15;
      if (heading) {
        out.writeln('0.48 0.34 0.13 rg');
      } else {
        out.writeln('0.1 0.13 0.18 rg');
      }
      out.writeln('BT /F1 $fontSize Tf 1 0 0 1 48 $y Tm ($safe) Tj ET');
      y -= verticalSpace;
    }
    out
      ..writeln(
        '0.3 0.31 0.32 rg BT /F1 8 Tf 1 0 0 1 48 45 Tm (Prepared with Veralume · ${pageNumber} / $pageCount) Tj ET',
      )
      ..writeln(
        '0.08 0.14 0.22 rg BT /F1 10 Tf 1 0 0 1 48 ${height - 66} Tm (${_pdfText(title)}) Tj ET',
      );
    return out.toString();
  }

  List<String> _wrap(String text, int width) {
    final words = text
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty);
    final lines = <String>[];
    var current = '';
    for (final word in words) {
      if (current.isNotEmpty && current.length + word.length + 1 > width) {
        lines.add(current);
        current = '';
      }
      current = current.isEmpty ? word : '$current $word';
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  String _pdfText(String text) => text
      .replaceAll('’', "'")
      .replaceAll('‘', "'")
      .replaceAll('“', '"')
      .replaceAll('”', '"')
      .replaceAll('–', '-')
      .replaceAll('—', '-')
      .replaceAll('·', '-')
      .replaceAll(RegExp(r'[^\x20-\x7E]'), '?')
      .replaceAll('\\', r'\\')
      .replaceAll('(', r'\(')
      .replaceAll(')', r'\)');
}
