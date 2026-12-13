
import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('keeps the approved 13 categories plus Other', () {
    expect(subjectCategories, hasLength(14));
    expect(subjectCategories.last.id, 'other');

    expect(
      subjectCategories.map((category) => category.id).toSet(),
      hasLength(14),
    );
  });

  test('classifies from Subjects and not from Persian title', () {
    const book = Book(
      id: 'test-1',
      title: 'A Book',
      persianTitle: 'سیاست و اقتصاد',
      subjects: 'احکام;خمس',
    );

    final index = classifyBooks(const [book]);

    final branches =
        index.subjectsByCategory['branches_of_religion']!;

    expect(
      branches.keys.map((item) => item.title),
      containsAll(['احکام', 'خمس']),
    );

    expect(
      index.subjectsByCategory.containsKey(
        'politics_and_economics',
      ),
      isFalse,
    );
  });

  test('preserves the original subject text', () {
    const originalSubject = 'علوم قرآنی';

    const book = Book(
      id: 'preserve-1',
      title: 'Book',
      subjects: originalSubject,
    );

    final index = classifyBooks(const [book]);

    final group = index.subjectsByCategory['quran_and_hadith']!;

    expect(group.keys.single.title, originalSubject);
  });

  test('maps Persian and English subjects to one category', () {
    const books = [
      Book(
        id: 'fa-1',
        title: 'Persian Book',
        subjects: 'سیاست',
      ),
      Book(
        id: 'en-1',
        title: 'English Book',
        subjects: 'Politics',
      ),
    ];

    final index = classifyBooks(books);

    final politics =
        index.subjectsByCategory['politics_and_economics']!;

    expect(
      politics.keys.map((item) => item.title),
      containsAll(['سیاست', 'Politics']),
    );

    expect(
      politics.values.expand((books) => books).length,
      2,
    );
  });

  test('recognizes Arabic and Urdu category aliases', () {
    const books = [
      Book(
        id: 'ar-1',
        title: 'Arabic Book',
        subjects: 'أصول الدين',
      ),
      Book(
        id: 'ur-1',
        title: 'Urdu Book',
        subjects: 'اصولِ دین',
      ),
    ];

    final index = classifyBooks(books);

    final principles =
        index.subjectsByCategory['principles_of_faith']!;

    expect(
      principles.keys.map((item) => item.title),
      containsAll(['أصول الدين', 'اصولِ دین']),
    );
  });

  test('preserves unknown subjects under Other', () {
    const book = Book(
      id: 'unknown-1',
      title: 'Book',
      subjects: 'موضوعی از یک زبان تازه',
    );

    final index = classifyBooks(const [book]);

    final other = index.subjectsByCategory['other']!;

    expect(
      other.keys.single.title,
      'موضوعی از یک زبان تازه',
    );

    expect(
      other.values.single.single.id,
      'unknown-1',
    );
  });

  test('does not classify from Keywords', () {
    const book = Book(
      id: 'keyword-1',
      title: 'Book',
      subjects: 'موضوع ناشناخته',
      hashtags: 'Quran;Hadith',
    );

    final index = classifyBooks(const [book]);

    expect(
      index.subjectsByCategory.containsKey('quran_and_hadith'),
      isFalse,
    );

    expect(
      index.subjectsByCategory['other']!
          .keys
          .any((item) => item.title == 'موضوع ناشناخته'),
      isTrue,
    );
  });

  test('keeps translated editions as separate records', () {
    const books = [
      Book(
        id: 'edition-1',
        title: 'Arabic Edition',
        languageCode: 'ar',
        subjects: 'قرآن',
      ),
      Book(
        id: 'edition-2',
        title: 'English Edition',
        languageCode: 'en',
        subjects: 'Quran',
      ),
    ];

    final index = classifyBooks(books);

    final quran =
        index.subjectsByCategory['quran_and_hadith']!;

    final relatedBooks =
        quran.values.expand((books) => books).toList();

    expect(relatedBooks, hasLength(2));

    expect(
      relatedBooks.map((book) => book.id).toSet(),
      containsAll(['edition-1', 'edition-2']),
    );
  });

  test('supports multiple subjects for one book', () {
    const book = Book(
      id: 'multiple-1',
      title: 'Book',
      subjects: 'سیاست;اقتصاد',
    );

    final index = classifyBooks(const [book]);

    final politics =
        index.subjectsByCategory['politics_and_economics']!;

    expect(
      politics.keys.map((item) => item.title),
      containsAll(['سیاست', 'اقتصاد']),
    );
  });

  test('does not merge different book records', () {
    const books = [
      Book(
        id: 'record-1',
        title: 'First Edition',
        subjects: 'خانواده',
      ),
      Book(
        id: 'record-2',
        title: 'Second Edition',
        subjects: 'خانواده',
      ),
    ];

    final index = classifyBooks(books);

    final family =
        index.subjectsByCategory['family_and_society']!;

    expect(family.values.single, hasLength(2));

    expect(
      family.values.single.map((book) => book.id).toSet(),
      containsAll(['record-1', 'record-2']),
    );
  });

  test('returns no invented subject when Subjects is empty', () {
    const book = Book(
      id: 'empty-1',
      title: 'Book',
      persianTitle: 'احکام و سیاست',
    );

    final index = classifyBooks(const [book]);

    expect(index.subjectsByCategory, isEmpty);
  });
}
