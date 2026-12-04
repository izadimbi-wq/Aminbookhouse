
import 'dart:convert';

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

  Future<WindowsCatalogSyncResult?> synchronize() async {
    final String source;

    try {
      source = await rootBundle.loadString(snapshotAsset);
    } on FlutterError {
      // Older APKs do not contain a Windows snapshot.
      return null;
    }

    final decoded = jsonDecode(source);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid catalog snapshot.');
    }

    if (decoded['schemaVersion'] != 1) {
      throw const FormatException(
        'Unsupported catalog snapshot version.',
      );
    }

    final rawRecords = decoded['records'];

    if (rawRecords is! List || rawRecords.isEmpty) {
      throw const FormatException(
        'The Windows catalog snapshot is empty.',
      );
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

      for (final requiredField in [
        'languageCode',
        'languageName',
        'title',
        'workId',
      ]) {
        if ((record[requiredField] ?? '').toString().trim().isEmpty) {
          throw FormatException(
            'Required field $requiredField is empty '
            'for Book ID $catalogId.',
          );
        }
      }
    }

    final database =
        await CatalogDatabase.instance.database;

    var added = 0;
    var updated = 0;
    var deleted = 0;

    await database.transaction((txn) async {
      final existingRows = await txn.query(
        'editions',
        columns: [
          'id',
          'catalog_id',
          'work_id',
          'summary_text',
          'pdf_asset_path',
          'pdf_remote_id',
          'cover_image_path',
          'audiobook_asset_path',
        ],
      );

      final existingByCatalogId =
          <String, Map<String, Object?>>{};

      for (final row in existingRows) {
        final id = (row['catalog_id'] ?? '').toString().trim();

        if (id.isNotEmpty) {
          existingByCatalogId[id] = row;
        }
      }

      final existingIds = <String>{};

      for (final record in records) {
        final catalogId =
            record['catalogId'].toString().trim();

        final previous = existingByCatalogId[catalogId];

        final internalId = previous?['id']?.toString() ??
            record['id']?.toString();

        if (internalId == null || internalId.isEmpty) {
          throw FormatException(
            'Missing internal ID for $catalogId.',
          );
        }

        final languageCode =
            record['languageCode'].toString().trim();

        final languageName =
            record['languageName'].toString().trim();

        final workId =
            record['workId'].toString().trim();

        await txn.insert(
          'languages',
          {
            'code': languageCode,
            'name': languageName,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        await txn.insert(
          'works',
          {
            'id': workId,
            'persian_title': record['persianTitle'],
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );

        final values = <String, Object?>{
          'id': internalId,
          'catalog_id': catalogId,
          'work_id': workId,
          'language_code': languageCode,
          'title': record['title'],
          'translator': record['translator'],
          'author': record['author'],
          'editor': record['editor'],
          'publisher': record['publisher'],
          'publication_place': record['publicationPlace'],
          'publication_year': record['publicationYear'],
          'page_count': record['pageCount'],
          'source_page': record['sourcePage'],
          'pdf_asset_path': record['pdfAssetPath'] ??
              previous?['pdf_asset_path'],
          'pdf_remote_id': record['pdfRemoteId'] ??
              previous?['pdf_remote_id'],
          'cover_image_path': record['coverImagePath'] ??
              previous?['cover_image_path'],
          'summary_text': record['summaryText'] ??
              previous?['summary_text'],
          'subjects': record['subjects'],
          'hashtags': record['hashtags'],
          'audiobook_asset_path':
              record['audiobookAssetPath'] ??
                  previous?['audiobook_asset_path'],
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

        existingIds.add(internalId);
      }

      // Remove records no longer present in the authoritative
      // Windows catalog snapshot.
      for (final previous in existingRows) {
        final internalId = previous['id'].toString();

        if (!existingIds.contains(internalId)) {
          await txn.delete(
            'editions',
            where: 'id = ?',
            whereArgs: [internalId],
          );
          deleted++;
        }
      }

      // Remove unused works after the edition reconciliation.
      await txn.rawDelete('''
        DELETE FROM works
        WHERE id NOT IN (
          SELECT DISTINCT work_id FROM editions
        )
      ''');

      // Remove languages no longer referenced by any edition.
      await txn.rawDelete('''
        DELETE FROM languages
        WHERE code NOT IN (
          SELECT DISTINCT language_code FROM editions
        )
      ''');
    });

    return WindowsCatalogSyncResult(
      added: added,
      updated: updated,
      deleted: deleted,
      total: records.length,
    );
  }
}
