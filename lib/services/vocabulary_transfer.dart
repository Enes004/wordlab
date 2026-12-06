import 'dart:convert';

import '../models/vocabulary.dart';

typedef ImportEntry = ({
  WordDraft word,
  List<String> collections,
  bool favorite,
});

class ImportPreview {
  const ImportPreview(
    this.entries,
    this.issues,
    this.collections,
    this.membershipUpdates,
  );
  final List<ImportEntry> entries;
  final List<ImportEntry> membershipUpdates;
  final List<String> issues;
  final List<Map<String, Object?>> collections;
}

const csvTemplate =
    'english,turkish,example,level,part_of_speech,example_translation,cefr,synonyms,antonyms,notes\n'
    'investigate,araştırmak,We investigate the question.,intermediate,verb,Soruyu araştırıyoruz.,B1,examine,,';

ImportPreview previewImport(
  String source,
  List<Word> existing, {
  bool pasted = false,
}) {
  final content = source.replaceFirst(RegExp('^\uFEFF'), '').trim();
  final issues = <String>[];
  final entries = <ImportEntry>[];
  final membershipUpdates = <ImportEntry>[];
  final collections = <Map<String, Object?>>[];
  final List<dynamic> rows;
  if (pasted) {
    rows = [
      for (final line in const LineSplitter().convert(content))
        if (line.trim().isNotEmpty) _pastedRow(line),
    ];
  } else if (content.startsWith('[') || content.startsWith('{')) {
    final dynamic data = jsonDecode(content);
    if (data is List) {
      rows = data;
    } else if (data is Map &&
        data['words'] is List &&
        !data.containsKey('backupVersion')) {
      rows = data['words'] as List;
      final metadata = data['collections'];
      if (metadata is List) {
        for (final item in metadata) {
          if (item is Map<String, dynamic> &&
              item['name'] is String &&
              (item['name'] as String).trim().isNotEmpty) {
            collections.add({
              'name': (item['name'] as String).trim(),
              'description': item['description'] is String
                  ? item['description']
                  : '',
              'icon': item['icon'] is int ? item['icon'] : 0,
              'color': item['color'] is int ? item['color'] : 0,
            });
          } else {
            issues.add('Ignored invalid collection metadata.');
          }
        }
      }
    } else {
      throw const FormatException(
        'Choose a vocabulary file or use Restore backup.',
      );
    }
  } else {
    final csv = _parseCsv(content);
    if (csv.isEmpty) throw const FormatException('The file is empty.');
    final headers = csv.first
        .map((value) => value.trim().toLowerCase())
        .toList();
    if (!headers.contains('english') ||
        !headers.contains('turkish') ||
        headers.toSet().length != headers.length) {
      throw const FormatException(
        'Use unique CSV headers including english and turkish.',
      );
    }
    rows = [
      for (final row in csv.skip(1))
        if (row.length == headers.length)
          Map.fromIterables(headers, row)
        else
          null,
    ];
  }
  final seen = {
    for (final word in existing)
      (normalizeText(word.english), normalizeTurkish(word.turkish)),
  };
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    try {
      if (row is! Map) {
        throw const FormatException('Invalid record or column count.');
      }
      String field(String name) {
        final value = row[name];
        if (value == null) return '';
        if (value is! String) throw FormatException('$name must be text.');
        return value.trim();
      }

      final english = field('english');
      final turkish = field('turkish');
      if (english.isEmpty || turkish.isEmpty) {
        throw const FormatException('Word and meaning are required.');
      }
      final fields = {for (final key in wordFields.keys) key: field(key)};
      final cefr = fields['cefr']!.toUpperCase();
      fields['cefr'] = cefr;
      if (cefr.isNotEmpty && !cefrLevels.contains(cefr)) {
        throw const FormatException('CEFR must be A1 through C2.');
      }
      final levelName = field('level').toLowerCase();
      final level = levelName.isEmpty
          ? switch (cefr) {
              'B1' || 'B2' => Level.intermediate,
              'C1' || 'C2' => Level.advanced,
              _ => Level.beginner,
            }
          : Level.values.where((level) => level.name == levelName).firstOrNull;
      if (level == null) throw const FormatException('Unknown difficulty.');
      final example = field('example');
      final membership = row['collections'];
      if (membership != null &&
          (membership is! List || membership.any((name) => name is! String))) {
        throw const FormatException('Collections must be a list of names.');
      }
      final ImportEntry entry = (
        word: WordDraft(1, english, turkish, example, level, fields: fields),
        collections: membership == null
            ? const []
            : [
                for (final name in (membership as List).cast<String>())
                  if (name.trim().isNotEmpty) name.trim(),
              ],
        favorite: row['favorite'] == true,
      );
      if (seen.add((normalizeText(english), normalizeTurkish(turkish)))) {
        entries.add(entry);
      } else if (entry.collections.isNotEmpty) {
        membershipUpdates.add(entry);
      } else {
        throw const FormatException('Duplicate word and meaning skipped.');
      }
    } on FormatException catch (error) {
      issues.add('Record ${index + 1} · ${error.message}');
    }
  }
  return ImportPreview(
    List.unmodifiable(entries),
    List.unmodifiable(issues),
    List.unmodifiable(collections),
    List.unmodifiable(membershipUpdates),
  );
}

Map<String, String>? _pastedRow(String line) {
  final parts = line.split(line.contains('\t') ? '\t' : ' | ');
  return parts.length == 2
      ? {'english': parts.first, 'turkish': parts.last}
      : null;
}

List<List<String>> _parseCsv(String source) {
  final rows = <List<String>>[];
  var row = <String>[];
  var field = StringBuffer();
  var quoted = false;
  var closed = false;
  void endField() {
    row.add(field.toString());
    field = StringBuffer();
    closed = false;
  }

  for (var index = 0; index < source.length; index++) {
    final char = source[index];
    if (quoted) {
      if (char == '"' &&
          index + 1 < source.length &&
          source[index + 1] == '"') {
        field.write('"');
        index++;
      } else if (char == '"') {
        quoted = false;
        closed = true;
      } else {
        field.write(char);
      }
    } else if (char == ',') {
      endField();
    } else if (char == '\n' || char == '\r') {
      if (char == '\r' &&
          index + 1 < source.length &&
          source[index + 1] == '\n') {
        index++;
      }
      endField();
      if (row.length > 1 || row.first.trim().isNotEmpty) rows.add(row);
      row = [];
    } else if (closed || (char == '"' && field.isNotEmpty)) {
      throw const FormatException('Invalid CSV quoting.');
    } else if (char == '"') {
      quoted = true;
    } else {
      field.write(char);
    }
  }
  if (quoted) throw const FormatException('Unclosed CSV quote.');
  endField();
  if (row.length > 1 || row.first.trim().isNotEmpty) rows.add(row);
  return rows;
}
