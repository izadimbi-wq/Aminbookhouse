import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/book.dart';
import '../services/pdf_source.dart';

/// Local SQLite catalog. Bibliographic metadata is stored separately from PDFs.
/// PDF delivery can later switch from bundled assets to a remote resource ID.
class CatalogDatabase {
  CatalogDatabase._();

  static final CatalogDatabase instance = CatalogDatabase._();
  static const _databaseName = 'aminbookhouse_catalog.db';
  static const _databaseVersion = 3;
  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    final directory = await getDatabasesPath();
    final openedDatabase = await openDatabase(
      p.join(directory, _databaseName),
      version: _databaseVersion,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _createSchema,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('ALTER TABLE editions ADD COLUMN cover_image_path TEXT');
        }
        if (oldVersion < 3) {
          // Rebuild the local catalog so the expanded partial seed replaces stale rows.
          await db.execute('DROP TABLE IF EXISTS editions');
          await db.execute('DROP TABLE IF EXISTS works');
          await db.execute('DROP TABLE IF EXISTS languages');
          await _createSchema(db, newVersion);
        }
      },
    );
    await _seedCatalog(openedDatabase);
    _database = openedDatabase;
    return openedDatabase;
  }

  Future<void> _createSchema(Database db, int version) async {
    await db.execute('''
      CREATE TABLE languages (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE works (
        id TEXT PRIMARY KEY,
        persian_title TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE editions (
        id TEXT PRIMARY KEY,
        work_id TEXT NOT NULL,
        language_code TEXT NOT NULL,
        title TEXT NOT NULL,
        translator TEXT,
        publisher TEXT,
        publication_place TEXT,
        publication_year INTEGER,
        page_count INTEGER,
        source_page INTEGER,
        pdf_asset_path TEXT,
        pdf_remote_id TEXT,
        cover_image_path TEXT,
        FOREIGN KEY(work_id) REFERENCES works(id),
        FOREIGN KEY(language_code) REFERENCES languages(code)
      )
    ''');
    await db.execute('CREATE INDEX editions_work_idx ON editions(work_id)');
    await db.execute('CREATE INDEX editions_language_idx ON editions(language_code)');
    await db.execute('CREATE INDEX editions_title_idx ON editions(title)');
  }

  Future<void> _seedCatalog(Database db) async {
    final decoded = jsonDecode(
      await rootBundle.loadString('assets/data/catalog_seed.json'),
    ) as Map<String, dynamic>;
    final records = decoded['records'] as List<dynamic>;
    final batch = db.batch();
    for (final item in records) {
      final row = item as Map<String, dynamic>;
      batch.insert(
        'languages',
        {'code': row['languageCode'], 'name': row['languageName']},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      batch.insert(
        'works',
        {'id': row['workId'], 'persian_title': row['persianTitle']},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
      batch.insert('editions', {
        'id': row['id'],
        'work_id': row['workId'],
        'language_code': row['languageCode'],
        'title': row['title'],
        'translator': row['translator'],
        'publisher': row['publisher'],
        'publication_place': row['publicationPlace'],
        'publication_year': row['publicationYear'],
        'page_count': row['pageCount'],
        'source_page': row['sourcePage'],
        'pdf_asset_path': row['pdfAssetPath'],
        'pdf_remote_id': row['pdfRemoteId'],
        'cover_image_path': row['coverImagePath'],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<List<Book>> getBooks({String query = '', String? languageCode}) async {
    final db = await database;
    final conditions = <String>[];
    final args = <Object?>[];
    if (query.trim().isNotEmpty) {
      conditions.add('''(e.title LIKE ? OR w.persian_title LIKE ? OR
          e.translator LIKE ? OR e.publisher LIKE ? OR e.publication_place LIKE ?)''');
      final pattern = '%${query.trim()}%';
      args.addAll(List<Object?>.filled(5, pattern));
    }
    if (languageCode != null && languageCode.isNotEmpty) {
      conditions.add('e.language_code = ?');
      args.add(languageCode);
    }
    final where = conditions.isEmpty ? '' : 'WHERE ${conditions.join(' AND ')}';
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

  Future<Book?> getBook(String id) async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT e.*, w.persian_title, l.name AS language_name
      FROM editions e
      JOIN works w ON w.id = e.work_id
      JOIN languages l ON l.code = e.language_code
      WHERE e.id = ? LIMIT 1
    ''', [id]);
    return rows.isEmpty ? null : _mapBook(rows.first);
  }

  Future<List<Map<String, String>>> getLanguages() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT l.code, l.name, COUNT(e.id) AS edition_count
      FROM languages l LEFT JOIN editions e ON e.language_code = l.code
      GROUP BY l.code, l.name ORDER BY l.name COLLATE NOCASE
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
        title: row['title'] as String,
        originalTitle: row['persian_title'] as String?,
        persianTitle: row['persian_title'] as String?,
        language: row['language_name'] as String?,
        languageCode: row['language_code'] as String?,
        translator: row['translator'] as String?,
        publisher: row['publisher'] as String?,
        publicationPlace: row['publication_place'] as String?,
        publicationYear: row['publication_year'] as int?,
        pageCount: row['page_count'] as int?,
        sourcePage: row['source_page'] as int?,
        coverImagePath: coverImagePath,
        pdfSource: assetPath != null
            ? AssetPdfSource(assetPath)
            : remoteId != null
                ? RemotePdfSource(remoteId)
                : null,
      );
  }
}
