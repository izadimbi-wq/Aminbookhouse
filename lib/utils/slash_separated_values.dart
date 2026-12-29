/// Shared parsing and normalization for slash-separated bibliographic metadata.
class SlashSeparatedValues {
  SlashSeparatedValues._();

  static const Set<String> fields = {
    'author',
    'translator',
    'editor',
    'publisher',
    'subjects',
    'subject_categories',
  };

  /// Parses slash-separated values, trims whitespace, removes empty parts,
  /// and de-duplicates case-insensitively while preserving first-seen order.
  static List<String> parse(String? raw) {
    if (raw == null || raw.trim().isEmpty) return const [];

    final result = <String>[];
    final seen = <String>{};
    for (final part in raw.split('/')) {
      final value = part.trim();
      if (value.isEmpty) continue;
      if (seen.add(value.toLowerCase())) result.add(value);
    }
    return List<String>.unmodifiable(result);
  }

  /// Returns a stable storage representation using " / " between values.
  static String normalize(String? raw) => parse(raw).join(' / ');

  /// Applies slash normalization only to the explicitly approved metadata
  /// fields. Attachment paths and all other fields are returned unchanged.
  static String normalizeField(String field, String? raw) =>
      fields.contains(field) ? normalize(raw) : (raw ?? '');
}
