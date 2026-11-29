import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../services/pdf_source.dart';

class CatalogDatabase {
  CatalogDatabase._();

  static final CatalogDatabase instance = CatalogDatabase._();
  static const _databaseName = 'aminbookhouse_catalog.db';
  static const _databaseVersion = 10;

  /// Prefixes used to create language-specific public catalog IDs.
  static const Map<String, String> _languagePrefixes = {
    'ar': 'AR',
    'en': 'EN',
    'fa': 'FA',
    'ur': 'UR',
    'tr': 'TR',
    'kk': 'KK',
    'ha': 'HA',
    'sw': 'SW',
    'ps': 'PS',
    'ku': 'KU',
    'ku-sor': 'KS',
    'sq': 'SQ',
    'de': 'DE',
    'es': 'ES',
    'it': 'IT',
    'sv': 'SV',
    'ms': 'MS',
    'bn': 'BN',
    'bs': 'BS',
    'az': 'AZ',
    'th': 'TH',
    'zh': 'ZH',
    'ru': 'RU',
    'fr': 'FR',
    'hi': 'HI',
    'el': 'EL',
  };

  Database? _database;
  Future<Database>? _databaseFuture;

  Future<Database> get database {
    if (_database != null) return Future.value(_database!);
    return _databaseFuture ??= _openDatabase();
  }

  Future<Database> _openDatabase() async {
    Database? openedDatabase;

    try {
      final directory = await getDatabasesPath();

      openedDatabase = await openDatabase(
        p.join(directory, _databaseName),
        version: _databaseVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: _createSchema,
        onUpgrade: (db, oldVersion, newVersion) async {
          // Additive migration: preserve existing catalog tables and user data.
          await _createSchema(db, newVersion);
          await _migrateCatalogIdsToThreeDigits(db);
        },
      );

      await _seedCatalog(openedDatabase);

      _database = openedDatabase;
      return openedDatabase;
    } catch (_) {
      if (openedDatabase != null) {
        await openedDatabase.close();
      }

      _databaseFuture = null;
      rethrow;
    }
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS languages (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS works (
        id TEXT PRIMARY KEY,
        persian_title TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS editions (
        id TEXT PRIMARY KEY,
        catalog_id TEXT UNIQUE,
        work_id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        title TEXT NOT NULL,
        translator TEXT,
        author TEXT,
        editor TEXT,
        publisher TEXT,
        publication_place TEXT,
        publication_year INTEGER,
        page_count INTEGER,
        source_page INTEGER,
        pdf_asset_path TEXT,
        pdf_remote_id TEXT,
        cover_image_path TEXT,
        summary_text TEXT,
        subjects TEXT,
        FOREIGN KEY(work_id) REFERENCES works(id),
        FOREIGN KEY(language_code) REFERENCES languages(code)
      )
    ''');

    await _ensureEditionColumns(db);

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_work_idx ON editions(work_id)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_language_idx ON editions(language_code)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_title_idx ON editions(title)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_id_idx ON editions(id)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_publisher_idx ON editions(publisher)',
    );

    await db.execute(
      'CREATE INDEX IF NOT EXISTS editions_author_idx ON editions(author)',
    );

    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS editions_catalog_id_idx '
      'ON editions(catalog_id)',
    );
  }

  /// Adds columns introduced by later app versions without deleting user data.
  Future<void> _ensureEditionColumns(DatabaseExecutor db) async {
    final info = await db.rawQuery('PRAGMA table_info(editions)');
    final existing = info.map((row) => row['name'] as String).toSet();

    const columns = <String, String>{
      'catalog_id': 'TEXT',
      'cover_image_path': 'TEXT',
      'summary_text': 'TEXT',
      'author': 'TEXT',
      'editor': 'TEXT',
      'subjects': 'TEXT',
    };

    for (final entry in columns.entries) {
      if (existing.contains(entry.key)) continue;
      await db.execute(
        'ALTER TABLE editions ADD COLUMN ${entry.key} ${entry.value}',
      );
    }
  }

  String _catalogId(String languageCode, int number) {
    final prefix = _languagePrefixes[languageCode];

    if (prefix == null) {
      throw StateError(
        'No catalog ID prefix configured for language: $languageCode',
      );
    }

    if (number < 1 || number > 999) {
      throw StateError(
        'Catalog ID sequence is out of range for $languageCode: $number',
      );
    }

    return '$prefix${number.toString().padLeft(3, '0')}';
  }

  /// Converts existing four-digit public IDs to the agreed three-digit format.
  /// Internal edition IDs are deliberately left unchanged.
  Future<void> _migrateCatalogIdsToThreeDigits(DatabaseExecutor db) async {
    final rows = await db.query(
      'editions',
      columns: ['id', 'language_code', 'catalog_id'],
      where: 'catalog_id IS NOT NULL',
    );

    final updates = <MapEntry<String, String>>[];
    final targetOwners = <String, String>{};

    for (final row in rows) {
      final internalId = row['id'] as String;
      final languageCode = row['language_code'] as String;
      final current = (row['catalog_id'] as String?)?.trim();
      if (current == null || current.isEmpty) continue;

      final prefix = _languagePrefixes[languageCode];
      if (prefix == null) {
        throw StateError(
          'No catalog ID prefix configured for language: $languageCode',
        );
      }

      final match = RegExp(
     final match = RegExp(
  '^${RegExp.escape(prefix)}(\\d{3,4})\$',
).firstMatch(current);
      ).firstMatch(current);
      if (match == null) {
        throw StateError(
          'Invalid catalog ID "$current" for language $languageCode. '
          'Expected $prefix followed by three digits.',
        );
      }

      final number = int.parse(match.group(1)!);
      final target = _catalogId(languageCode, number);
      final previousOwner = targetOwners[target];
      if (previousOwner != null && previousOwner != internalId) {
        throw StateError(
          'Catalog ID migration conflict: $target is assigned to both '
          '$previousOwner and $internalId.',
        );
      }
      targetOwners[target] = internalId;

      if (target != current) {
        updates.add(MapEntry(internalId, target));
      }
    }

    for (final update in updates) {
      await db.update(
        'editions',
        {'catalog_id': update.value},
        where: 'id = ?',
        whereArgs: [update.key],
      );
    }
  }

  /// Assigns IDs to every edition that does not yet have a public ID.
  /// Existing valid three-digit IDs are never replaced.
  Future<void> _assignMissingCatalogIds(Transaction txn) async {
    final rows = await txn.query(
      'editions',
      columns: ['id', 'language_code', 'catalog_id'],
      orderBy: 'language_code ASC, id ASC',
    );
    final nextNumbers = <String, int>{};

    // Validate existing IDs and find the highest number per language.
    for (final row in rows) {
      final languageCode = row['language_code'] as String;
      final prefix = _languagePrefixes[languageCode];
      if (prefix == null) {
        throw StateError(
          'No catalog ID prefix configured for language: $languageCode',
        );
      }

      final currentCatalogId = (row['catalog_id'] as String?)?.trim();
      if (currentCatalogId == null || currentCatalogId.isEmpty) continue;
final pattern = RegExp(
  '^${RegExp.escape(prefix)}(\\d{3})\$',
);
      final pattern = RegExp(
        '^${RegExp.escape(prefix)}(\\d{3})$',
      );
      final match = pattern.firstMatch(currentCatalogId);
      if (match == null) {
        throw StateError(
          'Invalid catalog ID "$currentCatalogId" for language $languageCode. '
          'Expected $prefix followed by three digits.',
        );
      }

      final number = int.parse(match.group(1)!);
      if (number > (nextNumbers[languageCode] ?? 0)) {
        nextNumbers[languageCode] = number;
      }
    }

    // Assign IDs to all missing rows, including editions absent from the seed.
    for (final row in rows) {
      final currentCatalogId = (row['catalog_id'] as String?)?.trim();
      if (currentCatalogId != null && currentCatalogId.isNotEmpty) continue;

      final internalId = row['id'] as String;
      final languageCode = row['language_code'] as String;
      final nextNumber = (nextNumbers[languageCode] ?? 0) + 1;
      final newCatalogId = _catalogId(languageCode, nextNumber);

      await txn.update(
        'editions',
        {'catalog_id': newCatalogId},
        where: 'id = ? AND (catalog_id IS NULL OR TRIM(catalog_id) = ?)',
        whereArgs: [internalId, ''],
      );

      nextNumbers[languageCode] = nextNumber;
    }
  }

  Future<void> _seedCatalog(Database db) async {
    final decoded = jsonDecode(
      await rootBundle.loadString('assets/data/catalog_seed.json'),
    ) as Map<String, dynamic>;

    final records = (decoded['records'] as List<dynamic>)
        .cast<Map<String, dynamic>>();

    await db.transaction((txn) async {
      final languageNames = <String, String>{};
      final workTitles = <String, String?>{};

      for (final row in records) {
        final code = row['languageCode'] as String;
        languageNames[code] = row['languageName'] as String;

        final workId = row['workId'] as String;
        final candidate = row['persianTitle'] as String?;

        if (!workTitles.containsKey(workId) ||
            ((workTitles[workId] == null ||
                    workTitles[workId]!.trim().isEmpty) &&
                candidate != null &&
                candidate.trim().isNotEmpty)) {
          workTitles[workId] = candidate;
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
        await txn.rawInsert('''
          INSERT INTO editions(
            id, work_id, language_code, title, translator, author, editor,
            publisher, publication_place, publication_year, page_count,
            source_page, pdf_asset_path, pdf_remote_id, cover_image_path,
            summary_text, subjects
          ) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)

          ON CONFLICT(id) DO UPDATE SET
            language_code = COALESCE(excluded.language_code, editions.language_code),
            title = COALESCE(excluded.title, editions.title),
            translator = COALESCE(excluded.translator, editions.translator),
            author = COALESCE(excluded.author, editions.author),
            editor = COALESCE(excluded.editor, editions.editor),
            publisher = COALESCE(excluded.publisher, editions.publisher),
            publication_place = COALESCE(excluded.publication_place, editions.publication_place),
            publication_year = COALESCE(excluded.publication_year, editions.publication_year),
            page_count = COALESCE(excluded.page_count, editions.page_count),
            source_page = COALESCE(excluded.source_page, editions.source_page),
            pdf_asset_path = COALESCE(excluded.pdf_asset_path, editions.pdf_asset_path),
            pdf_remote_id = COALESCE(excluded.pdf_remote_id, editions.pdf_remote_id),
            cover_image_path = COALESCE(excluded.cover_image_path, editions.cover_image_path),
            summary_text = COALESCE(excluded.summary_text, editions.summary_text),
            subjects = COALESCE(excluded.subjects, editions.subjects)
        ''', [
          row['id'],
          row['workId'],
          row['languageCode'],
          row['title'],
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
        ]);
      }

      // Ensure every edition, including records outside the seed, has an ID.
      await _assignMissingCatalogIds(txn);

      // PDF asset paths for selected editions.
      final pdfAssetOverrides = <String, String>{
        // Blood and Heart — Kazakh
        'kk-edition-0bd1e20551b9':
            'lib/pdf/خون دل قزاق.PDF',

        // Blood and Heart — Swahili (first record for testing)
        'sw-edition-438823b46176':
            'lib/pdf/منتخب خون دل سواحیلی.PDF',

        // Blood and Heart — Hausa
        'ha-edition-46aa3f372ccf':
            'lib/pdf/منتخب خون دل هوسا.PDF',

        // Blood and Heart — Pashto
        'ps-edition-d06bc92ca25f':
            'lib/pdf/منتخب خون دل پشتو.PDF',

        // Blood and Heart — Kurdish
        'ku-sor-edition-2df82ba222a8':
            'lib/pdf/منتخب خون دل کوردی.PDF',

        // Blood and Heart — English
        'en-edition-2687e35a5d30':
            'lib/pdf/منتخب سلول شماره ۱۴ .PDF',
      };

      for (final entry in pdfAssetOverrides.entries) {
        await txn.update(
          'editions',
          {'pdf_asset_path': entry.value},
          where: 'id = ? AND (pdf_asset_path IS NULL OR TRIM(pdf_asset_path) = ?)',
          whereArgs: [entry.key, ''],
        );
      }
    });

    final seeded = Sqflite.firstIntValue(
      await db.rawQuery('SELECT COUNT(*) FROM editions'),
    ) ?? 0;

    if (seeded < records.length) {
      throw StateError(
        'Catalog seed incomplete: expected at least ${records.length}, loaded $seeded.',
      );
    }

    final missingIds = Sqflite.firstIntValue(
      await db.rawQuery(
        'SELECT COUNT(*) FROM editions '
        'WHERE catalog_id IS NULL OR TRIM(catalog_id) = ""',
      ),
    ) ?? 0;

    if (missingIds > 0) {
      throw StateError(
        'Catalog ID assignment incomplete: $missingIds editions have no catalog ID.',
      );
    }
  }

  Future<List<Book>> getBooks({
    String query = '',
    String? languageCode,
    String? publicationPlace,
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    if (query.trim().isNotEmpty) {
      final pattern = '%${query.trim()}%';

      conditions.add('''
        (
          e.id LIKE ? OR
          e.catalog_id LIKE ? OR
          e.title LIKE ? OR
          w.persian_title LIKE ? OR
          e.author LIKE ? OR
          e.translator LIKE ? OR
          e.editor LIKE ? OR
          e.publisher LIKE ? OR
          e.publication_place LIKE ? OR
          e.subjects LIKE ? OR
          l.name LIKE ? OR
          e.language_code LIKE ? OR
          CAST(e.publication_year AS TEXT) LIKE ?
        )
      ''');

      args.addAll(List<Object?>.filled(13, pattern));
    }

    if (languageCode != null && languageCode.isNotEmpty) {
      conditions.add('e.language_code = ?');
      args.add(languageCode);
    }

    if (publicationPlace != null &&
        publicationPlace.isNotEmpty) {
      conditions.add('e.publication_place = ?');
      args.add(publicationPlace);
    }

    final where = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Book>> advancedSearch({
    String title = '',
    String authors = '',
    String publisher = '',
    String publicationPlace = '',
    String years = '',
    String subjects = '',
  }) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];

    void addCondition(
      String column,
      String value, {
      String? alternateColumn,
    }) {
      final normalized = value.trim();
      if (normalized.isEmpty) return;

      if (alternateColumn == null) {
        conditions.add('$column LIKE ?');
        args.add('%$normalized%');
      } else {
        conditions.add(
          '($column LIKE ? OR $alternateColumn LIKE ?)',
        );
        args.addAll([
          '%$normalized%',
          '%$normalized%',
        ]);
      }
    }

    addCondition(
      'e.title',
      title,
      alternateColumn: 'w.persian_title',
    );

    final creator = authors.trim();

    if (creator.isNotEmpty) {
      conditions.add(
        '(e.author LIKE ? OR e.translator LIKE ? OR e.editor LIKE ?)',
      );

      final pattern = '%$creator%';
      args.addAll([pattern, pattern, pattern]);
    }

    addCondition('e.publisher', publisher);
    addCondition('e.publication_place', publicationPlace);
    addCondition('e.subjects', subjects);

    final yearQuery = years.trim();

    if (yearQuery.isNotEmpty) {
      final range = RegExp(
        r'^(\d{1,4})\s*-\s*(\d{1,4})$',
      ).firstMatch(yearQuery);

      if (range != null) {
        final first = int.parse(range.group(1)!);
        final second = int.parse(range.group(2)!);

        conditions.add(
          'e.publication_year BETWEEN ? AND ?',
        );

        args.addAll([
          first < second ? first : second,
          first > second ? first : second,
        ]);
      } else {
        final year = int.tryParse(yearQuery);

        if (year != null) {
          conditions.add('e.publication_year = ?');
          args.add(year);
        } else {
          conditions.add(
            'CAST(e.publication_year AS TEXT) LIKE ?',
          );
          args.add('%$yearQuery%');
        }
      }
    }

    final where = conditions.isEmpty
        ? ''
        : 'WHERE ${conditions.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      $where
      ORDER BY l.name COLLATE NOCASE, e.title COLLATE NOCASE, e.id
    ''', args);

    return rows.map(_mapBook).toList(growable: false);
  }

  Future<List<Map<String, Object?>>> getPublicationPlaces() async {
    final db = await database;

    return db.rawQuery('''
      SELECT e.publication_place AS place,
             COUNT(e.id) AS edition_count,
             COUNT(DISTINCT e.language_code) AS language_count
      FROM editions e
      WHERE e.publication_place IS NOT NULL
        AND TRIM(e.publication_place) <> ''
      GROUP BY e.publication_place
      ORDER BY e.publication_place COLLATE NOCASE
    ''');
  }

  Future<void> updateBookSummary(String id, String? summary) async {
    final db = await database;

    await db.update(
      'editions',
      {
        'summary_text':
            summary?.trim().isEmpty == true
                ? null
                : summary?.trim(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Book?> getBook(String id) async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      WHERE e.id = ? OR e.catalog_id = ?
      LIMIT 1
    ''', [id, id]);

    return rows.isEmpty ? null : _mapBook(rows.first);
  }

  Future<List<Map<String, String>>> getLanguages() async {
    final db = await database;

    final rows = await db.rawQuery('''
      SELECT l.code, l.name, COUNT(e.id) AS edition_count
      FROM languages l
      LEFT JOIN editions e ON e.language_code = l.code
      GROUP BY l.code, l.name
      ORDER BY l.name COLLATE NOCASE
    ''');

    return rows.map((row) => {
      'code': row['code'] as String,
      'name': row['name'] as String,
      'count': '${row['edition_count']}',
    }).toList(growable: false);
  }

  Book _mapBook(Map<String, Object?> row) {
    final assetPath = row['pdf_asset_path'] as String?;
    final remoteId = row['pdf_remote_id'] as String?;
    final coverImagePath = row['cover_image_path'] as String?;

    return Book(
      id: row['id'] as String,
      catalogId: row['catalog_id'] as String?,
      title: row['title'] as String,
      originalTitle: row['persian_title'] as String?,
      persianTitle: row['persian_title'] as String?,
      language: row['language_name'] as String?,
      languageCode: row['language_code'] as String?,
      translator: row['translator'] as String?,
      author: row['author'] as String?,
      editor: row['editor'] as String?,
      publisher: row['publisher'] as String?,
      publicationPlace: row['publication_place'] as String?,
      publicationYear: row['publication_year'] as int?,
      pageCount: row['page_count'] as int?,
      sourcePage: row['source_page'] as int?,
      coverImagePath: coverImagePath,
      summaryText: row['summary_text'] as String?,
      subjects: row['subjects'] as String?,
      pdfSource: assetPath != null
          ? AssetPdfSource(assetPath)
          : remoteId != null
              ? RemotePdfSource(remoteId)
              : null,
    );
  }
}
