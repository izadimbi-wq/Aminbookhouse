import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/utils/slash_separated_values.dart';

void main() {
  group('SlashSeparatedValues', () {
    test('splits values with or without surrounding spaces', () {
      expect(
        SlashSeparatedValues.parse('فلسطین/ سیاست /اقتصاد'),
        ['فلسطین', 'سیاست', 'اقتصاد'],
      );
    });

    test('drops empty segments and preserves first-seen order', () {
      expect(
        SlashSeparatedValues.parse(' / نویسنده اول // نویسنده دوم / '),
        ['نویسنده اول', 'نویسنده دوم'],
      );
    });

    test('removes case-insensitive duplicates without changing first value', () {
      expect(
        SlashSeparatedValues.parse('Ali / ali / ALI / Sara'),
        ['Ali', 'Sara'],
      );
    });

    test('normalizes storage representation', () {
      expect(
        SlashSeparatedValues.normalize('فلسطین/ سیاست // اقتصاد /'),
        'فلسطین / سیاست / اقتصاد',
      );
    });

    test('limits normalization to approved metadata fields', () {
      expect(SlashSeparatedValues.normalizeField('author', 'A/B'), 'A / B');
      expect(SlashSeparatedValues.normalizeField('publisher', 'X/X'), 'X');
      expect(
        SlashSeparatedValues.normalizeField('pdf_asset_path', 'folder/a/b.pdf'),
        'folder/a/b.pdf',
      );
      expect(
        SlashSeparatedValues.normalizeField('hashtags', 'one/two'),
        'one/two',
      );
    });

    test('handles null and whitespace-only input', () {
      expect(SlashSeparatedValues.parse(null), isEmpty);
      expect(SlashSeparatedValues.normalize('   /  / '), isEmpty);
    });
  });
}
