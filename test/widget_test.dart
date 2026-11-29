
import 'dart:convert';

import 'package:aminbookhouse/app.dart';
import 'package:aminbookhouse/appearance/appearance_controller.dart';
import 'package:aminbookhouse/l10n/bibliographic_labels.dart';
import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/screens/book_detail_screen.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('catalog seed records retain their source page references', () async {
    final source = await rootBundle.loadString(
      'assets/data/catalog_seed.json',
    );

    final data = jsonDecode(source) as Map<String, dynamic>;
    final records = data['records'] as List<dynamic>;

    expect(records, hasLength(597));
    expect(records.first['languageCode'], 'ar');

    expect(
      records.every((record) => record['sourcePage'] != null),
      isTrue,
    );

    expect(
      records.every(
        (record) => (record['title'] as String).trim().isNotEmpty,
      ),
      isTrue,
    );

    expect(
      records.any((record) => record['persianTitle'] == null),
      isTrue,
    );

    final withCovers = records
        .where((record) => record['coverImagePath'] != null)
        .toList();

    expect(withCovers.length, 567);

    expect(
      withCovers.every(
        (record) => (record['coverImagePath'] as String)
            .startsWith('assets/books/'),
      ),
      isTrue,
    );
  });

  test('official transparent logo source is included in assets', () async {
    final image = await rootBundle.load(
      'assets/brand/1000175512.png',
    );

    expect(image.lengthInBytes, greaterThan(100));
  });

  testWidgets(
    'home screen displays the updated application sections',
    (WidgetTester tester) async {
      await tester.pumpWidget(const AminbookhouseApp());

      expect(find.text('Aminbookhouse'), findsOneWidget);
      expect(find.text('Digital Bibliography Library'), findsOneWidget);
      expect(find.text('Browse the Catalog'), findsOneWidget);
      expect(find.text('Books'), findsOneWidget);
      expect(find.text('Languages'), findsOneWidget);
      expect(find.text('Subjects & Hashtags'), findsOneWidget);
      expect(find.text('Advanced Search'), findsNWidgets(2));

      expect(find.text('Articles'), findsNothing);
      expect(find.text('Countries'), findsNothing);
    },
  );

  testWidgets(
    'navigation drawer displays settings and version information',
    (WidgetTester tester) async {
      await tester.pumpWidget(const AminbookhouseApp());

      await tester.tap(
        find.byTooltip('Open navigation menu'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Reports & Export'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('About'), findsOneWidget);
      expect(find.text('Version 0.1.27+28'), findsOneWidget);
      expect(find.text('Last updated: 2026-11-29'), findsOneWidget);
    },
  );

  test(
    'bibliographic labels follow edition language and text direction',
    () {
      expect(bibliographicLabel('translator', 'ar'), 'المترجم');
      expect(bibliographicLabel('publisher', 'ur'), 'ناشر');
      expect(bibliographicLabel('year', 'en'), 'Publication year');

      expect(bookTextDirection('ar'), TextDirection.rtl);
      expect(bookTextDirection('ur'), TextDirection.rtl);
      expect(bookTextDirection('en'), TextDirection.ltr);
    },
  );

  test('appearance palettes are available', () {
    expect(
      AppearanceController.palettes.length,
      greaterThanOrEqualTo(6),
    );
  });

  testWidgets(
    'book details hide summary section when no summary exists',
    (WidgetTester tester) async {
      const book = Book(
        id: 'test-book',
        title: 'Test bibliographic record',
        language: 'English',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: BookDetailScreen(book: book),
        ),
      );

      expect(
        find.text('Test bibliographic record'),
        findsOneWidget,
      );

      expect(find.text('Book ID'), findsOneWidget);
      expect(find.text('test-book'), findsOneWidget);

      expect(find.text('Read the book'), findsOneWidget);
      expect(find.text('Summary & Description'), findsNothing);
      expect(find.text('Book summary'), findsNothing);

      expect(
        find.byTooltip('Add or edit summary'),
        findsNothing,
      );

      expect(
        find.text('PDF file is not available yet.'),
        findsOneWidget,
      );

      expect(find.text('Read PDF'), findsNothing);
    },
  );

  testWidgets(
    'book details display summary when summary data exists',
    (WidgetTester tester) async {
      const book = Book(
        id: 'test-book-with-summary',
        title: 'Book with summary',
        language: 'English',
        summaryText: 'This is a test book summary.',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: BookDetailScreen(book: book),
        ),
      );

      await tester.ensureVisible(
        find.text('This is a test book summary.'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Summary & Description'), findsOneWidget);
      expect(
        find.text('This is a test book summary.'),
        findsOneWidget,
      );

      expect(
        find.byTooltip('Add or edit summary'),
        findsNothing,
      );
    },
  );
}
