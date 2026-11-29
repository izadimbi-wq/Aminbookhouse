
import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('subject index uses the bibliographic subjects field', () {
    const book = Book(
      id: 'test-1',
      title: 'Palestine and the Resistance',
      languageCode: 'en',
      subjects: 'Palestine',
    );

    final classified = classifyBooks(const [book]);

    expect(classified, hasLength(1));

    final entry = classified.entries.single;

    expect(entry.key.id, 'en::palestine');
    expect(entry.key.title, 'Palestine');
    expect(entry.key.languageCode, 'en');
    expect(entry.key.tags, contains('#Palestine'));
    expect(entry.value.single.id, 'test-1');
  });

  test('books without subjects are not assigned invented subjects', () {
    const book = Book(
      id: 'test-2',
      title: 'A Bibliographic Record Without Subject Keywords',
      languageCode: 'en',
    );

    expect(classifyBooks(const [book]), isEmpty);
  });

  test('subjects are kept separate by bibliographic language', () {
    const englishBook = Book(
      id: 'test-en',
      title: 'English edition',
      languageCode: 'en',
      subjects: 'History',
    );

    const arabicBook = Book(
      id: 'test-ar',
      title: 'Arabic edition',
      languageCode: 'ar',
      subjects: 'History',
    );

    final classified = classifyBooks(
      const [englishBook, arabicBook],
    );

    expect(classified, hasLength(2));

    final languageCodes = classified.keys
        .map((subject) => subject.languageCode)
        .toSet();

    expect(languageCodes, containsAll(['en', 'ar']));
  });
}
