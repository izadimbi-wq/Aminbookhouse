
import '../models/book.dart';

class SubjectDefinition {
  const SubjectDefinition({
    required this.id,
    required this.title,
    required this.tags,
    required this.keywords,
    required this.languageCode,
  });

  final String id;
  final String title;
  final List<String> tags;
  final List<String> keywords;
  final String languageCode;

  bool matches(Book book) {
    if (book.languageCode != languageCode) return false;

    final values = _subjectValues(book.subjects);
    return values.any(
      (value) => keywords.any(
        (keyword) => _normalize(value) == _normalize(keyword),
      ),
    );
  }
}

String _normalize(String value) {
  return value
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'^#+'), '')
      .toLowerCase();
}

/// Subjects are read from the bibliographic subjects field.
/// No Persian fallback vocabulary or title-based guessing is used.
List<String> _subjectValues(String? raw) {
  if (raw == null || raw.trim().isEmpty) return const [];

  final value = raw.trim();

  // Support JSON arrays stored as text, as well as common spreadsheet separators.
  if (value.startsWith('[') && value.endsWith(']')) {
    try {
      final inner = value.substring(1, value.length - 1);
      return inner
          .split(',')
          .map((item) => item.trim())
          .map((item) => item.replaceAll(RegExp(r'''^["']|["']$'''), ''))
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    } catch (_) {
      // Fall through to delimiter-based parsing.
    }
  }

  return value
      .split(RegExp(r'[,;|\n\r]+'))
      .map((item) => item.trim())
      .where((item) => item.isNotEmpty)
      .toList(growable: false);
}

Map<SubjectDefinition, List<Book>> classifyBooks(List<Book> books) {
  final grouped = <String, List<Book>>{};
  final labels = <String, String>{};
  final languages = <String, String>{};

  for (final book in books) {
    final languageCode = (book.languageCode ?? '').trim().toLowerCase();
    if (languageCode.isEmpty) continue;

    for (final subject in _subjectValues(book.subjects)) {
      final normalized = _normalize(subject);
      if (normalized.isEmpty) continue;

      final key = '$languageCode::$normalized';
      grouped.putIfAbsent(key, () => <Book>[]);

      if (!grouped[key]!.any((item) => item.id == book.id)) {
        grouped[key]!.add(book);
      }

      labels[key] = subject.trim();
      languages[key] = languageCode;
    }
  }

  final result = <SubjectDefinition, List<Book>>{};

  final keys = grouped.keys.toList()
    ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));

  for (final key in keys) {
    final label = labels[key]!;
    final languageCode = languages[key]!;

    final definition = SubjectDefinition(
      id: key,
      title: label,
      tags: [label.startsWith('#') ? label : '#$label'],
      keywords: [label],
      languageCode: languageCode,
    );

    result[definition] = List<Book>.unmodifiable(grouped[key]!);
  }

  return result;
}
