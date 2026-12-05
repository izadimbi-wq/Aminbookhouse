import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

/// Applies the complete Windows catalog snapshot to the Android catalog DB.
///
/// Windows owns bibliographic metadata. Android keeps its local file paths
/// (PDF, cover, audiobook) and any locally maintained summary when the
/// snapshot does not contain a non-empty replacement.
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
    'persianTitle',
    'translator',
    'author',
    'editor',
    'publisher',
    'publicationPlace',
    'publicationYear',
    'pageCount',
    'sourcePage',
    'pdfAssetPath',
    'pdfRemoteId',
    'coverImagePath',
    'summaryText',
    'subjects',
    'hashtags',
    'audiobookAssetPath',
  };

  /// Call after the normal seed has been loaded.
  static Future<void> apply(Database db) async {
    await _ensureHashtagsColumn(db);

    final raw = await rootBundle.loadString(_assetPath);
    final decoded = jsonDecode(raw);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Windows catalog snapshot is not an object.');
    }
    if (decoded['schemaVersion'] != 1) {
      throw FormatException(
        'Unsupported Windows catalog schemaVersion: '
        '${decoded['schemaVersion']}',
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

    for (var index = 0; index < rawRecords.length; index++) {
      final item = rawRecords[index];
      if (item is! Map) {
        throw FormatException('Invalid catalog record at index $index.');
      }

      final row = Map<String, dynamic>.from(item);
      final missing = _requiredFields.where((key) => !row.containsKey(key));
      if (missing.isNotEmpty) {
        throw FormatException(
          'Catalog record $index is missing fields: ${missing.join(', ')}',
        );
      }

      // A few valid Windows records intentionally have no English/localized
      // title. Their title is resolved safely inside the transaction below.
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
            'Catalog record $index has an empty or invalid $key.',
          );
        }
      }

      final id = (row['id'] as String).trim();
      if (!ids.add(id)) {
        throw FormatException('Duplicate catalog record ID: $id');
      }

      records.add(row);
    }

    await db.transaction((txn) async {
      // Upsert languages and works before editions to satisfy foreign keys.
      final languageNames = <String, String>{};
      final workTitles = <String, String?>{};

      for (final row in records) {
        languageNames[row['languageCode'] as String] =
            row['languageName'] as String;

        final workId = row['workId'] as String;
        final persianTitle = row['persianTitle'] as String?;
        if (!workTitles.containsKey(workId) ||
            ((workTitles[workId] == null ||
                    workTitles[workId]!.trim().isEmpty) &&
                persianTitle?.trim().isNotEmpty == true)) {
          workTitles[workId] = persianTitle;
        }
      }

      for (final entry in languageNames.entries) {
        await txn.rawInsert(
          'INSERT INTO languages(code, name) VALUES(?, ?) '
          'ON CONFLICT(code) DO UPDATE SET name = excluded.name',
          [entry.key, entry.value],
        );
      }

      for (final entry in workTitles.entries) {
        await txn.rawInsert(
          'INSERT INTO works(id, persian_title) VALUES(?, ?) '
          'ON CONFLICT(id) DO UPDATE SET '
          'persian_title = COALESCE(excluded.persian_title, works.persian_title)',
          [entry.key, entry.value],
        );
      }

      for (final row in records) {
        final rawTitle = row['title'];
        var title = rawTitle is String ? rawTitle.trim() : '';

        if (title.isEmpty) {
          final existingRows = await txn.query(
            'editions',
            columns: ['title'],
            where: 'id = ?',
            whereArgs: [row['id']],
            limit: 1,
          );
          final existingTitle = existingRows.isNotEmpty
              ? existingRows.first['title']?.toString().trim() ?? ''
              : '';

          final persianTitle = row['persianTitle'] is String
              ? (row['persianTitle'] as String).trim()
              : '';

          title = existingTitle.isNotEmpty
              ? existingTitle
              : (persianTitle.isNotEmpty
                  ? persianTitle
                  : (row['catalogId'] as String).trim());
        }

        if (title.isEmpty) {
          throw StateError(
            'Cannot resolve a non-empty title for catalog record ${row['id']}.',
          );
        }

        await txn.rawInsert(
          '''
          INSERT INTO editions(
            id, catalog_id, work_id, language_code, title, translator,
            author, editor, publisher, publication_place, publication_year,
            page_count, source_page, pdf_asset_path, pdf_remote_id,
            cover_image_path, summary_text, subjects, hashtags,
            audiobook_asset_path
          ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ON CONFLICT(id) DO UPDATE SET
            catalog_id = excluded.catalog_id,
            work_id = excluded.work_id,
            language_code = excluded.language_code,
            title = excluded.title,
            translator = excluded.translator,
            author = excluded.author,
            editor = excluded.editor,
            publisher = excluded.publisher,
            publication_place = excluded.publication_place,
            publication_year = excluded.publication_year,
            page_count = excluded.page_count,
            source_page = excluded.source_page,
            subjects = excluded.subjects,
            hashtags = excluded.hashtags,
            pdf_asset_path = CASE
              WHEN excluded.pdf_asset_path IS NOT NULL
                   AND TRIM(excluded.pdf_asset_path) <> ''
              THEN excluded.pdf_asset_path
              ELSE editions.pdf_asset_path
            END,
            pdf_remote_id = CASE
              WHEN excluded.pdf_remote_id IS NOT NULL
                   AND TRIM(excluded.pdf_remote_id) <> ''
              THEN excluded.pdf_remote_id
              ELSE editions.pdf_remote_id
            END,
            cover_image_path = CASE
              WHEN excluded.cover_image_path IS NOT NULL
                   AND TRIM(excluded.cover_image_path) <> ''
              THEN excluded.cover_image_path
              ELSE editions.cover_image_path
            END,
            audiobook_asset_path = CASE
              WHEN excluded.audiobook_asset_path IS NOT NULL
                   AND TRIM(excluded.audiobook_asset_path) <> ''
              THEN excluded.audiobook_asset_path
              ELSE editions.audiobook_asset_path
            END,
            summary_text = CASE
              WHEN excluded.summary_text IS NOT NULL
                   AND TRIM(excluded.summary_text) <> ''
              THEN excluded.summary_text
              ELSE editions.summary_text
            END
          ''',
          [
            row['id'],
            row['catalogId'],
            row['workId'],
            row['languageCode'],
            title,
            row['translator'],
            row['author'],
            row['editor'],
            row['publisher'],
            row['publicationPlace'],
            row['publicationYear'],
            row['pageCount'],
            row['sourcePage'],
            row['pdfAssetPath'],
            row['pdfRemoteId'],
            row['coverImagePath'],
            row['summaryText'],
            row['subjects'],
            row['hashtags'],
            row['audiobookAssetPath'],
          ],
        );
      }

      final appliedCount = Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM editions WHERE id IN '
              '(${List.filled(ids.length, '?').join(',')})',
              ids.toList(),
            ),
          ) ??
          0;

      if (appliedCount != records.length) {
        throw StateError(
          'Windows catalog sync incomplete: '
          'expected ${records.length}, found $appliedCount.',
        );
      }
    });
  }

  static Future<void> _ensureHashtagsColumn(DatabaseExecutor db) async {
    final columns = await db.rawQuery('PRAGMA table_info(editions)');
    final exists = columns.any((row) => row['name'] == 'hashtags');
    if (!exists) {
      await db.execute('ALTER TABLE editions ADD COLUMN hashtags TEXT');
    }
  }
}
