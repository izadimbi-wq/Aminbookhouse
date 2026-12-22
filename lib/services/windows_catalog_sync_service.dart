
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

import '../data/catalog_database.dart';

class WindowsCatalogSyncResult {
  const WindowsCatalogSyncResult({
    required this.added,
    required this.updated,
    required this.deleted,
    required this.total,
  });

  final int added;
  final int updated;
  final int deleted;
  final int total;
}

class WindowsCatalogSyncService {
  WindowsCatalogSyncService._();

  static final WindowsCatalogSyncService instance =
      WindowsCatalogSyncService._();

  static const String snapshotAsset =
      'assets/data/catalog_windows_sync.json';

  static const String _managedTable =
      'windows_catalog_sync_managed';

  String _makeLocalId(String prefix, String value) {
    final encoded = base64Url
        .encode(utf8.encode(value))
        .replaceAll('=', '');

    return '${prefix}_$encoded';
  }

  Object? _preserveLocalValue(
    dynamic incoming,
    Object? previous,
  ) {
    if (incoming == null) return previous;

    if (incoming is String && incoming.trim().isEmpty) {
      return previous;
    }

    return incoming;
  }

  Future<void> _ensureCompatibleSchema(
    DatabaseExecutor db,
  ) async {
    final info = await db.rawQuery(
      'PRAGMA table_info(editions)',
    );

    final existing = info
        .map((row) => row['name'] as String)
        .toSet();

    const requiredColumns = <String, String>{
      'catalog_id': 'TEXT',
      'isbn': 'TEXT',
      'status': 'TEXT',
      'cover_image_path': 'TEXT',
      'summary_text': 'TEXT',
      'author': 'TEXT',
      'editor': 'TEXT',
      'edition': 'TEXT',
      'printing_number': 'TEXT',
      'series': 'TEXT',
      'volume_number': 'TEXT',
      'subjects': 'TEXT',
      'hashtags': 'TEXT',
      'subject_categories': 'TEXT',
      'audiobook_asset_path': 'TEXT',
    };

    for (final entry in requiredColumns.entries) {
      if (existing.contains(entry.key)) continue;

      await db.execute(
        'ALTER TABLE editions ADD COLUMN '
        '${entry.key} ${entry.value}',
      );
    }
  }

  Future<WindowsCatalogSyncResult?> synchronize() async {
    final String source;

    try {
      source = await rootBundle.loadString(snapshotAsset);
    } on FlutterError {
      return null;
    }

    final decoded = jsonDecode(source);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'Invalid catalog snapshot.',
      );
    }

    if (decoded['schemaVersion'] != 1) {
      throw const FormatException(
        'Unsupported catalog snapshot version.',
      );
    }

    final rawRecords = decoded['records'];

    if (rawRecords is! List) {
      throw const FormatException(
        'Invalid records in Windows catalog snapshot.',
      );
    }

    if (rawRecords.isEmpty) {
      return null;
    }

    final records = rawRecords.map((item) {
      if (item is! Map) {
        throw const FormatException(
          'Invalid record in Windows catalog snapshot.',
        );
      }

      return Map<String, dynamic>.from(item);
    }).toList();

    final seenCatalogIds = <String>{};

    for (final record in records) {
      final catalogId =
          (record['catalogId'] ?? '').toString().trim();

      if (catalogId.isEmpty) {
        throw const FormatException(
          'A record has no Book ID.',
        );
      }

      if (!seenCatalogIds.add(catalogId)) {
        throw FormatException(
          'Duplicate Book ID: $catalogId',
        );
      }

      for (final field in [
        'languageCode',
        'languageName',
        'title',
        'workId',
      ]) {
        if ((record[field] ?? '').toString().trim().isEmpty) {
          throw FormatException(
            'Required field $field is empty '
            'for Book ID $catalogId.',
          );
        }
      }

      final categories = record['subjectCategories'];

      if (categories != null && categories is! String) {
        throw FormatException(
          'Invalid subjectCategories for Book ID $catalogId.',
        );
      }
    }

    final database =
        await CatalogDatabase.instance.database;

    var added = 0;
    var updated = 0;
    var deleted = 0;

    await database.transaction((txn) async {
      await _ensureCompatibleSchema(txn);

      await txn.execute('''
        CREATE TABLE IF NOT EXISTS $_managedTable (
          catalog_id TEXT PRIMARY KEY,
          last_synced_at TEXT NOT NULL
        )
      ''');

      final managedRows = await txn.query(
        _managedTable,
        columns: ['catalog_id'],
      );

      final previouslyManaged = managedRows
          .map((row) => row['catalog_id'].toString())
          .toSet();

      final existingRows = await txn.query(
        'editions',
        columns: [
          'id',
          'catalog_id',
          'work_id',
          'edition',
          'printing_number',
          'series',
          'volume_number',
          'summary_text',
          'pdf_asset_path',
          'pdf_remote_id',
          'cover_image_path',
          'audiobook_asset_path',
          'subject_categories',
          'isbn',
          'status',
        ],
      );

      final existingByCatalogId =
          <String, Map<String, Object?>>{};

      for (final row in existingRows) {
        final catalogId =
            (row['catalog_id'] ?? '').toString().trim();

        if (catalogId.isNotEmpty) {
          existingByCatalogId[catalogId] = row;
        }
      }

      final now = DateTime.now().toUtc().toIso8601String();

      for (final record in records) {
        final catalogId =
            record['catalogId'].toString().trim();

        final previous = existingByCatalogId[catalogId];

        final internalId = previous?['id']?.toString() ??
            _makeLocalId('win', catalogId);

        final languageCode =
            record['languageCode'].toString().trim();

        final languageName =
            record['languageName'].toString().trim();

        final incomingWorkId =
            record['workId'].toString().trim();

        final localWorkId =
            _makeLocalId('win_work', incomingWorkId);

        await txn.rawInsert(
          '''
          INSERT INTO languages (code, name)
          VALUES (?, ?)
          ON CONFLICT(code) DO UPDATE SET
            name = excluded.name
          ''',
          [languageCode, languageName],
        );

        await txn.rawInsert(
          '''
          INSERT INTO works (id, persian_title)
          VALUES (?, ?)
          ON CONFLICT(id) DO UPDATE SET
            persian_title = excluded.persian_title
          ''',
          [localWorkId, record['persianTitle']],
        );

        final clearFields = (record['clearFields'] ?? '')
            .toString()
            .split(RegExp(r'[,;|،؛\\n]+'))
            .map((field) => field.trim())
            .where((field) => field.isNotEmpty)
            .toSet();
        Object? preserveOrClear(
          String key,
          Object? incoming,
          Object? previousValue,
        ) {
          if (clearFields.contains(key)) return null;
          return _preserveLocalValue(incoming, previousValue);
        }

        final values = <String, Object?>{
          'id': internalId,
          'catalog_id': catalogId,
          'work_id': localWorkId,
          'language_code': languageCode,
          'title': record['title'],
          'translator': record['translator'],
          'author': record['author'],
          'editor': record['editor'],
          // Older snapshots may not contain these keys. Preserve values
          // already on the device until a newer snapshot supplies them.
          'edition': clearFields.contains('edition')
              ? null
              : _preserveLocalValue(record['edition'], previous?['edition']),
          'printing_number': clearFields.contains('printingNumber')
              ? null
              : _preserveLocalValue(record['printingNumber'], previous?['printing_number']),
          'series': clearFields.contains('series')
              ? null
              : _preserveLocalValue(record['series'], previous?['series']),
          'volume_number': clearFields.contains('volumeNumber')
              ? null
              : _preserveLocalValue(record['volumeNumber'], previous?['volume_number']),
          'publisher': record['publisher'],
          'isbn': preserveOrClear('isbn', record['isbn'], previous?['isbn']),
          'status': record['status']?.toString().trim().toLowerCase() == 'inactive'
              ? 'inactive'
              : 'active',
          'publication_place': record['publicationPlace'],
          'publication_year': record['publicationYear'],
          'page_count': record['pageCount'],
          'source_page': record['sourcePage'],
          'pdf_asset_path': preserveOrClear('pdfAssetPath', record['pdfAssetPath'], previous?['pdf_asset_path']),
          'pdf_remote_id': preserveOrClear('pdfRemoteId', record['pdfRemoteId'], previous?['pdf_remote_id']),
          'cover_image_path': preserveOrClear('coverImagePath', record['coverImagePath'], previous?['cover_image_path']),
          'summary_text': preserveOrClear('summary', record['summaryText'], previous?['summary_text']),
          'subjects': record['subjects'],
          'hashtags': record['hashtags'],
          'subject_categories': preserveOrClear('subjectCategories', record['subjectCategories'], previous?['subject_categories']),
          'audiobook_asset_path': preserveOrClear('audiobookAssetPath', record['audiobookAssetPath'], previous?['audiobook_asset_path']),
        };

        if (previous == null) {
          await txn.insert(
            'editions',
            values,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
          added++;
        } else {
          await txn.update(
            'editions',
            values,
            where: 'id = ?',
            whereArgs: [internalId],
          );
          updated++;
        }

        await txn.insert(
          _managedTable,
          {
            'catalog_id': catalogId,
            'last_synced_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final oldCatalogId in previouslyManaged) {
        if (seenCatalogIds.contains(oldCatalogId)) {
          continue;
        }

        final removed = await txn.delete(
          'editions',
          where: 'catalog_id = ?',
          whereArgs: [oldCatalogId],
        );

        if (removed > 0) {
          deleted += removed;
        }

        await txn.delete(
          _managedTable,
          where: 'catalog_id = ?',
          whereArgs: [oldCatalogId],
        );
      }
    });

    return WindowsCatalogSyncResult(
      added: added,
      updated: updated,
      deleted: deleted,
      total: records.length,
    );
  }
}
