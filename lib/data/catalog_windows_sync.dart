
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

class CatalogWindowsSync {
  CatalogWindowsSync._();

  static const String _assetPath =
      'assets/data/catalog_windows_sync.json';

  static const Set<String> _requiredFields = {
    'id',
    'catalogId',
    'workId',
    'languageCode',
    'languageName',
    'title',
  };

  static Future<void> apply(Database db) async {
    final source = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(source);

    if (decoded is! Map) {
      throw const FormatException(
        'Invalid Windows catalog snapshot.',
      );
    }

    final rawRecords = decoded['records'];

    if (rawRecords is! List || rawRecords.isEmpty) {
      throw const FormatException(
        'Windows catalog snapshot has no records.',
      );
    }

    final records = <Map<String, dynamic>>[];
    final ids = <String>{};
    final catalogIds = <String>{};

    for (var i = 0; i < rawRecords.length; i++) {
      final item = rawRecords[i];

      if (item is! Map) {
        throw FormatException(
          'Invalid record at index $i.',
        );
      }

      final row = Map<String, dynamic>.from(item);

      final missing = _requiredFields
          .where((key) => !row.containsKey(key));

      if (missing.isNotEmpty) {
        throw FormatException(
          'Record $i missing: ${missing.join(', ')}',
        );
      }

      for (final key in [
        'id',
        'catalogId',
        'workId',
        'languageCode',
        'languageName',
        'title',
      ]) {
        final value = row[key];

        if (value is! String || value.trim().isEmpty) {
          throw FormatException(
            'Invalid $key in record $i.',
          );
        }

        row[key] = value.trim();
      }

      final id = row['id'] as String;
      final catalogId = row['catalogId'] as String;

      if (!ids.add(id)) {
        throw FormatException(
          'Duplicate internal ID: $id',
        );
      }

      if (!catalogIds.add(catalogId)) {
        throw FormatException(
          'Duplicate Book ID: $catalogId',
        );
      }

      final categories = row['subjectCategories'];

      if (categories != null && categories is! String) {
        throw FormatException(
          'Invalid subjectCategories for $catalogId.',
        );
      }

      records.add(row);
    }

    await db.transaction((txn) async {
      await _ensureColumns(txn);

      final oldRows = await txn.query('editions');

      final oldByCatalogId =
          <String, Map<String, Object?>>{};

      for (final old in oldRows) {
        final key =
            old['catalog_id']?.toString().trim() ?? '';

        if (key.isNotEmpty) {
          oldByCatalogId[key] = old;
        }
      }

      final languages = <String, String>{};
      final works = <String, String?>{};

      for (final row in records) {
        final code = row['languageCode'] as String;
        final name = row['languageName'] as String;

        languages[code] = name;

        final workId = row['workId'] as String;
        final persianTitle =
            row['persianTitle']?.toString();

        if (!works.containsKey(workId) ||
            ((works[workId] == null ||
                    works[workId]!.trim().isEmpty) &&
                persianTitle?.trim().isNotEmpty == true)) {
          works[workId] = persianTitle;
        }
      }

      for (final entry in languages.entries) {
        await txn.insert(
          'languages',
          {
            'code': entry.key,
            'name': entry.value,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final entry in works.entries) {
        await txn.insert(
          'works',
          {
            'id': entry.key,
            'persian_title': entry.value,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      Object? preserved(
        Map<String, dynamic> row,
        Map<String, Object?>? old,
        String field,
        String column, {
        String? clearKey,
      }) {
        final clearFields = (row['clearFields'] ?? '')
            .toString()
            .split(RegExp(r'[,;|،؛\n]+'))
            .map((item) => item.trim())
            .where((item) => item.isNotEmpty)
            .toSet();
        if (clearKey != null && clearFields.contains(clearKey)) {
          return null;
        }

        final incoming = row[field];

        if (incoming is String &&
            incoming.trim().isNotEmpty) {
          return incoming.trim();
        }

        return old?[column];
      }

      for (final row in records) {
        final catalogId = row['catalogId'] as String;
        final old = oldByCatalogId[catalogId];

        var title = (row['title'] as String).trim();

        if (title.isEmpty) {
          title = old?['title']?.toString() ?? catalogId;
        }

        final values = <String, Object?>{
          'id': old?['id'] ?? row['id'],
          'catalog_id': catalogId,
          'work_id': row['workId'],
          'language_code': row['languageCode'],
          'title': title,
          'translator': row['translator'],
          'author': row['author'],
          'editor': row['editor'],
          // Preserve and synchronize the four extended bibliographic fields
          // introduced in the shared Excel template.
          'edition': preserved(
            row, old, 'edition', 'edition', clearKey: 'edition',
          ),
          'printing_number': preserved(
            row, old, 'printingNumber', 'printing_number',
            clearKey: 'printingNumber',
          ),
          'series': preserved(
            row, old, 'series', 'series', clearKey: 'series',
          ),
          'volume_number': preserved(
            row, old, 'volumeNumber', 'volume_number',
            clearKey: 'volumeNumber',
          ),
          'publisher': row['publisher'],
          'isbn': preserved(
            row, old, 'isbn', 'isbn',
            clearKey: 'isbn',
          ),
          'edition': preserved(
            row, old, 'edition', 'edition',
            clearKey: 'edition',
          ),
          'printing_number': preserved(
            row, old, 'printingNumber', 'printing_number',
            clearKey: 'printingNumber',
          ),
          'series': preserved(
            row, old, 'series', 'series',
            clearKey: 'series',
          ),
          'volume_number': preserved(
            row, old, 'volumeNumber', 'volume_number',
            clearKey: 'volumeNumber',
          ),
          'publication_place': row['publicationPlace'],
          'publication_year': row['publicationYear'],
          'page_count': row['pageCount'],
          'source_page': row['sourcePage'],
          'pdf_asset_path': preserved(
            row, old, 'pdfAssetPath', 'pdf_asset_path',
            clearKey: 'pdfAssetPath',
          ),
          'pdf_remote_id': preserved(
            row, old, 'pdfRemoteId', 'pdf_remote_id',
            clearKey: 'pdfRemoteId',
          ),
          'cover_image_path': preserved(
            row, old, 'coverImagePath', 'cover_image_path',
            clearKey: 'coverImagePath',
          ),
          'summary_text': preserved(
            row, old, 'summaryText', 'summary_text',
            clearKey: 'summary',
          ),
          'subjects': row['subjects'],
          'hashtags': row['hashtags'],
          // Empty or null status means active; only explicit inactive is inactive.
          'status': row['status']?.toString().trim().toLowerCase() == 'inactive'
              ? 'inactive'
              : 'active',
          'subject_categories': preserved(
            row,
            old,
            'subjectCategories',
            'subject_categories',
            clearKey: 'subjectCategories',
          ),
          'audiobook_asset_path': preserved(
            row,
            old,
            'audiobookAssetPath',
            'audiobook_asset_path',
            clearKey: 'audiobookAssetPath',
          ),
        };

        if (old == null) {
          await txn.insert(
            'editions',
            values,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        } else {
          await txn.update(
            'editions',
            values,
            where: 'catalog_id = ?',
            whereArgs: [catalogId],
          );
        }
      }

      final count = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM editions '
              'WHERE catalog_id IN '
              '(${List.filled(records.length, '?').join(',')})',
              records.map((e) => e['catalogId']).toList(),
            ),
          ) ??
          0;

      if (count != records.length) {
        throw StateError(
          'Catalog sync verification failed. '
          'Expected ${records.length}; actual $count.',
        );
      }
    });
  }

  static Future<void> _ensureColumns(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery(
      'PRAGMA table_info(editions)',
    );

    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const columns = <String, String>{
      'hashtags': 'TEXT',
      'edition': 'TEXT',
      'printing_number': 'TEXT',
      'series': 'TEXT',
      'volume_number': 'TEXT',
      'subject_categories': 'TEXT',
      'text_asset_path': 'TEXT',
      'isbn': 'TEXT',
      'status': 'TEXT',
    };

    for (final entry in columns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN '
        '${entry.key} ${entry.value}',
      );
    }
  }
}
