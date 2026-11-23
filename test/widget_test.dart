import 'package:aminbookhouse/app.dart';
import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/screens/book_detail_screen.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog seed records retain their source page references', () async {
    final source = await rootBundle.loadString('assets/data/catalog_seed.json');
    final data = jsonDecode(source) as Map<String, dynamic>;
    final records = data['records'] as List<dynamic>;

    expect(records, hasLength(597));
    expect(records.first['languageCode'], 'ar');
    expect(records.every((record) => record['sourcePage'] != null), isTrue);
    expect(records.every((record) => (record['title'] as String).trim().isNotEmpty), isTrue);
    // Some source entries do not provide a Persian title; these must not
    // prevent the rest of the catalog from being imported into SQLite.
    expect(records.any((record) => record['persianTitle'] == null), isTrue);
  });

  testWidgets('home screen displays the application title and sections',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AminbookhouseApp());

    expect(find.text('Aminbookhouse'), findsOneWidget);
    expect(find.text('Digital Bibliography Library'), findsOneWidget);
    expect(find.text('Browse the catalog'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Articles'), findsOneWidget);
    expect(find.text('Languages'), findsOneWidget);
    expect(find.text('Countries'), findsOneWidget);
  });

  testWidgets('book details show a clear state when no PDF is attached',
      (WidgetTester tester) async {
    const book = Book(
      id: 'test-book',
      title: 'Test bibliographic record',
      language: 'English',
    );

    await tester.pumpWidget(
      const MaterialApp(home: BookDetailScreen(book: book)),
    );

    expect(find.text('Test bibliographic record'), findsOneWidget);
    expect(find.text('Read the book'), findsOneWidget);
    expect(find.text('PDF file is not available yet.'), findsOneWidget);
    expect(find.text('Read PDF'), findsNothing);
  });
}
