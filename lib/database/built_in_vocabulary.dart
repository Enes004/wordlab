import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../models/vocabulary.dart';

class BuiltInVocabulary {
  static const version = 'cefrj-1.5_octanove-1.0_tr-2';

  static Future<void> initialize(Database db, {AssetBundle? assets}) async {
    Future<bool> installed(DatabaseExecutor db) async => (await db.query(
      'dataset_versions',
      where: 'version = ?',
      whereArgs: [version],
    )).isNotEmpty;

    if (await installed(db)) return;
    final bundle = assets ?? rootBundle;
    final lists = <String, List<dynamic>>{};
    for (final source in ['cefrj', 'octanove']) {
      lists[source] = jsonDecode(
        await bundle.loadString('assets/vocabulary/$source.json'),
      ) as List;
    }

    // Kelime seti ve sürüm kaydı tek transaction içinde yazılır; yarım kurulum önlenir.
    await db.transaction((transaction) async {
      if (await installed(transaction)) return;
      final batch = transaction.batch();
      for (final entry in lists.entries) {
        for (final row in entry.value.cast<Map<String, dynamic>>()) {
          final turkish = row['turkish'] as String?;
          final english = row['english'] as String;
          final level = row['level'] as String;
          if (turkish == null ||
              turkish.trim().isEmpty ||
              english.trim().isEmpty ||
              !cefrLevels.contains(level)) {
            continue;
          }
          final values = {
            'english': english,
            'turkish': turkish,
            'level': level,
            'source': entry.key,
            'part_of_speech': row['pos'],
            'sense': row['sense'],
            'english_key': normalizeText(english),
            'turkish_key': normalizeTurkish(turkish),
          };
          // Güncellemelerde kelime kimliği (id) korunur; eski Android SQLite sürümleriyle de uyumludur.
          batch.update(
            'words',
            values,
            where: 'source_key = ?',
            whereArgs: [row['key']],
          );
          batch.insert('words', {
            ...values,
            'source_key': row['key'],
          }, conflictAlgorithm: ConflictAlgorithm.ignore);
        }
      }
      batch.insert('dataset_versions', {'version': version});
      await batch.commit(noResult: true);
    });
  }
}
