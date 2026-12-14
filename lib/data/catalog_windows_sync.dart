
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

class CatalogWindowsSync {
  CatalogWindowsSync._();

  static const String _assetPath =
      'assets/data/catalog_windows_sync.json';

  static const Set<String> _requiredFields = {
    'id', 'catalogId', 'workId', 'languageCode', 'languageName',
    'title', 'persianTitle', 'translator', 'author', 'editor',
    'publisher', 'publicationPlace', 'publicationYear',
    'pageCount', 'sourcePage', 'pdfAssetPath', 'pdfRemoteId',
    'coverImagePath', 'summaryText', 'subjects', 'hashtags',
    'audiobookAssetPath',
  };

  static Future<void> _ensureHashtagsColumn(
  DatabaseExecutor db,
) async {
  final columns =
      await db.rawQuery('PRAGMA table_info(editions)');

  final existing = columns
      .map((row) => row['name'])
      .toSet();

  if (!existing.contains('hashtags')) {
    await db.execute(
      'ALTER TABLE editions ADD COLUMN hashtags TEXT',
    );
  }

  if (!existing.contains('subject_categories')) {
    await db.execute(
      'ALTER TABLE editions ADD COLUMN subject_categories TEXT',
    );
  }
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
        throw FormatException('Invalid record at index $i.');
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
        throw FormatException('Duplicate internal ID: $id');
      }

      if (!catalogIds.add(catalogId)) {
        throw FormatException(
          'Duplicate Book ID: $catalogId',
        );
      }

      records.add(row);
    }

    await db.transaction((txn) async {
      // Preserve Android-local values using Book ID,
      // never using the internal database ID.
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
        languages[row['languageCode'] as String] =
            row['languageName'] as String;

        final workId = row['workId'] as String;
        final persianTitle = row['persianTitle'] as String?;

        if (!works.containsKey(workId) ||
            ((works[workId] == null ||
                    works[workId]!.trim().isEmpty) &&
                persianTitle?.trim().isNotEmpty == true)) {
          works[workId] = persianTitle;
        }
      }

      // Replace the entire catalog atomically.
      // This removes stale seed records and old ID collisions.
      await txn.delete('editions');
      await txn.delete('works');
      await txn.delete('languages');

      for (final entry in languages.entries) {
        await txn.insert('languages', {
          'code': entry.key,
          'name': entry.value,
        });
      }

      for (final entry in works.entries) {
        await txn.insert('works', {
          'id': entry.key,
          'persian_title': entry.value,
        });
      }

      for (final row in records) {
        final catalogId = row['catalogId'] as String;
        final old = oldByCatalogId[catalogId];

        Object? preserved(String field, String column) {
          final incoming = row[field];

          if (incoming is String &&
              incoming.trim().isNotEmpty) {
            return incoming;
          }

          return old?[column];
        }

        var title = row['title'] is String
            ? (row['title'] as String).trim()
            : '';

        if (title.isEmpty) {
          title = old?['title']?.toString().trim() ?? '';
        }

        if (title.isEmpty) {
          final persianTitle =
              row['persianTitle']?.toString().trim() ?? '';

          title = persianTitle.isNotEmpty
              ? persianTitle
              : catalogId;
        }

        await txn.insert('editions', {
          'id': row['id'],
          'catalog_id': catalogId,
          'work_id': row['workId'],
          'language_code': row['languageCode'],
          'title': title,
          'translator': row['translator'],
          'author': row['author'],
          'editor': row['editor'],
          'publisher': row['publisher'],
          'publication_place': row['publicationPlace'],
          'publication_year': row['publicationYear'],
          'page_count': row['pageCount'],
          'source_page': row['sourcePage'],
          'pdf_asset_path':
              preserved('pdfAssetPath', 'pdf_asset_path'),
          'pdf_remote_id':
              preserved('pdfRemoteId', 'pdf_remote_id'),
          'cover_image_path':
              preserved('coverImagePath', 'cover_image_path'),
          'summary_text':
              preserved('summaryText', 'summary_text'),
          'subjects': row['subjects'],
          'hashtags': row['hashtags'],
          'audiobook_asset_path':
              preserved(
                'audiobookAssetPath',
                'audiobook_asset_path',
              ),
        });
      }

      final count = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM editions',
            ),
          ) ??
          0;

      final distinctCount = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(DISTINCT catalog_id) FROM editions',
            ),
          ) ??
          0;

      if (count != records.length ||
          distinctCount != records.length) {
        throw StateError(
          'Catalog synchronization failed. '
          'Expected ${records.length}; '
          'actual $count; unique IDs $distinctCount.',
        );
      }
    });
  }

  static Future<void> _ensureHashtagsColumn(
    DatabaseExecutor db,
  ) async {
    final columns =
        await db.rawQuery('PRAGMA table_info(editions)');

    final exists = columns.any(
      (row) => row['name'] == 'hashtags',
    );

    if (!exists) {
      await db.execute(
        'ALTER TABLE editions ADD COLUMN hashtags TEXT',
      );
    }
  }
}
