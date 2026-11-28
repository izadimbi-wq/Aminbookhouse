import 'package:flutter_test/flutter_test.dart';

import 'package:aminbookhouse/models/book.dart';
import 'package:aminbookhouse/services/subject_index.dart';

void main() {
  test('subject index links matching catalog titles to books', () {
    const book = Book(
      id: 'test-1',
      title: 'Palestine and the Resistance',
      languageCode: 'en',
    );

    final classified = classifyBooks(const [book]);
    final palestine = subjectDefinitions.firstWhere((s) => s.id == 'palestine');

    expect(classified[palestine], isNotNull);
    expect(classified[palestine]!.single.id, 'test-1');
  });

  test('unmatched books are not assigned an invented subject', () {
    const book = Book(
      id: 'test-2',
      title: 'A Bibliographic Record Without Subject Keywords',
      languageCode: 'en',
    );

    expect(classifyBooks(const [book]), isEmpty);
  });
}
