import 'dart:convert';
import 'dart:io';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/pdf_source.dart';
import 'package:aminbookhouse/services/subject_index.dart';

int? _asInt(dynamic value) => value is num ? value.toInt() : null;

Book _bookFromSnapshot(Map<String, dynamic> row) {
  final assetPath = row['pdfAssetPath'] as String?;
  final remoteId = row['pdfRemoteId'] as String?;
  final persianTitle = row['persianTitle'] as String?;
  return Book(
    id: row['id'] as String,
    catalogId: row['catalogId'] as String?,
    title: row['title'] as String,
    originalTitle: persianTitle,
    persianTitle: persianTitle,
    language: row['languageName'] as String?,
    languageCode: row['languageCode'] as String?,
    translator: row['translator'] as String?,
    author: row['author'] as String?,
    editor: row['editor'] as String?,
    publisher: row['publisher'] as String?,
    isbn: row['isbn'] as String?,
    publicationPlace: row['publicationPlace'] as String?,
    publicationYear: _asInt(row['publicationYear']),
    pageCount: _asInt(row['pageCount']),
    sourcePage: _asInt(row['sourcePage']),
    pdfSource: assetPath != null
        ? AssetPdfSource(assetPath)
        : remoteId != null
            ? RemotePdfSource(remoteId)
            : null,
    audiobookAssetPath: row['audiobookAssetPath'] as String?,
    coverImagePath: row['coverImagePath'] as String?,
    summaryText: row['summaryText'] as String?,
    subjects: row['subjects'] as String?,
    hashtags: row['hashtags'] as String?,
    subjectCategories: row['subjectCategories'] as String?,
    status: row['status'] as String?,
  );
}

String _fingerprint(String value) {
  // Stable FNV-1a 64-bit fingerprint; independent of Dart's randomized hashCode.
  var hash = BigInt.parse('cbf29ce484222325', radix: 16);
  final prime = BigInt.parse('100000001b3', radix: 16);
  final mask = (BigInt.one << 64) - BigInt.one;
  for (final byte in utf8.encode(value)) {
    hash = ((hash ^ BigInt.from(byte)) * prime) & mask;
  }
  return hash.toRadixString(16).padLeft(16, '0');
}

Future<void> main(List<String> args) async {
  final checkOnly = args.contains('--check');
  final snapshotFile = File('assets/data/catalog_windows_sync.json');
  final outputFile = File('assets/data/subject_index.json');

  if (!await snapshotFile.exists()) {
    throw StateError('Missing catalog snapshot: ${snapshotFile.path}');
  }

  final source = await snapshotFile.readAsString();
  final decoded = jsonDecode(source) as Map<String, dynamic>;
  final rawRecords = decoded['records'] as List<dynamic>;
  if (rawRecords.isEmpty) {
    throw StateError('Catalog snapshot contains no records.');
  }

  final books = rawRecords
      .map((item) => _bookFromSnapshot(
            Map<String, dynamic>.from(item as Map),
          ))
      .toList(growable: false);

  final index = classifyBooks(books);
  final payload = index.toJson()
    ..['sourceFingerprint'] = _fingerprint(source)
    ..['sourceRecordCount'] = books.length;

  // Verify a complete serialize/deserialize round-trip before writing.
  final restored = SubjectIndex.fromJson(
    jsonDecode(jsonEncode(payload)) as Map<String, dynamic>,
  );
  final originalJson = jsonEncode(index.toJson());
  final restoredJson = jsonEncode(restored.toJson());
  if (originalJson != restoredJson) {
    throw StateError('Prebuilt subject index round-trip verification failed.');
  }

  final subjectBookLinks = index.subjectsByCategory.values
      .expand((group) => group.values)
      .fold<int>(0, (total, linkedBooks) => total + linkedBooks.length);

  final output = '${const JsonEncoder.withIndent('  ').convert(payload)}\n';
  if (checkOnly) {
    if (!await outputFile.exists() ||
        await outputFile.readAsString() != output) {
      throw StateError(
        'Generated subject index is stale. Run '
        'dart run scripts/generate_subject_index.dart.',
      );
    }
    stdout.writeln(
      'Subject index verified: ${books.length} books, '
      '${index.categories.length} categories, '
      '${index.allSubjects.length} subjects, '
      '$subjectBookLinks subject-book links.',
    );
    return;
  }

  await outputFile.writeAsString(output, flush: true);
  stdout.writeln(
    'Generated ${outputFile.path}: ${books.length} books, '
    '${index.categories.length} categories, '
    '${index.allSubjects.length} subjects, '
    '$subjectBookLinks subject-book links.',
  );
}
