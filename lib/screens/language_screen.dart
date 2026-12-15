
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../l10n/app_strings.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

const Map<String, Map<String, String>> _localizedLanguageNames = {
  'en': {
    'en': 'English',
    'ar': 'Arabic',
    'ur': 'Urdu',
    'es': 'Spanish',
    'az': 'Azerbaijani',
    'tr': 'Turkish',
  },
  'ar': {
    'en': 'الإنجليزية',
    'ar': 'العربية',
    'ur': 'الأردية',
    'es': 'الإسبانية',
    'az': 'الأذربيجانية',
    'tr': 'التركية',
  },
  'ur': {
    'en': 'انگریزی',
    'ar': 'عربی',
    'ur': 'اردو',
    'es': 'ہسپانوی',
    'az': 'آذربائیجانی',
    'tr': 'ترکی',
  },
  'es': {
    'en': 'Inglés',
    'ar': 'Árabe',
    'ur': 'Urdu',
    'es': 'Español',
    'az': 'Azerbaiyano',
    'tr': 'Turco',
  },
  'az': {
    'en': 'İngilis dili',
    'ar': 'Ərəb dili',
    'ur': 'Urdu dili',
    'es': 'İspan dili',
    'az': 'Azərbaycan dili',
    'tr': 'Türk dili',
  },
  'tr': {
    'en': 'İngilizce',
    'ar': 'Arapça',
    'ur': 'Urduca',
    'es': 'İspanyolca',
    'az': 'Azerbaycanca',
    'tr': 'Türkçe',
  },
};

String _displayLanguageName(
  BuildContext context,
  String code,
  String? storedName,
  String unknownName,
) {
  final interfaceLanguage =
      Localizations.localeOf(context).languageCode;

  final localizedNames =
      _localizedLanguageNames[interfaceLanguage] ??
          _localizedLanguageNames['en']!;

  final localizedName = localizedNames[code.trim().toLowerCase()];

  if (localizedName != null) {
    return localizedName;
  }

  final name = storedName?.trim();
  return name != null && name.isNotEmpty ? name : unknownName;
}

class LanguageScreen extends StatefulWidget {
  const LanguageScreen({super.key});

  @override
  State<LanguageScreen> createState() => _LanguageScreenState();
}

class _LanguageScreenState extends State<LanguageScreen> {
  late final Future<List<Map<String, String>>> _languagesFuture;
  final Map<String, Future<List<Book>>> _booksByLanguage = {};

  @override
  void initState() {
    super.initState();
    _languagesFuture = CatalogDatabase.instance.getLanguages();
  }

  void _loadLanguageBooks(String code) {
    _booksByLanguage.putIfAbsent(
      code,
      () => CatalogDatabase.instance.getBooks(languageCode: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = (String key) => AppStrings.get(context, key);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings('languages')),
      ),
      body: FutureBuilder<List<Map<String, String>>>(
        future: _languagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(strings('language_load_error')),
            );
          }

          final languages = snapshot.data ?? const [];

          if (languages.isEmpty) {
            return Center(
              child: Text(strings('no_languages_found')),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: languages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final language = languages[index];
              final code = language['code'] ?? '';

              final name = _displayLanguageName(
                context,
                code,
                language['name'],
                strings('unknown_language'),
              );

              final count = language['count'] ?? '0';

              return Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  key: PageStorageKey<String>('language_$code'),
                  leading: const Icon(Icons.translate),
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    '$count ${strings('books')}',
                  ),
                  children: [
                    if (_booksByLanguage.containsKey(code))
                      _LanguageBooks(
                        future: _booksByLanguage[code]!,
                      )
                    else
                      const SizedBox.shrink(),
                  ],
                  onExpansionChanged: (expanded) {
                    if (expanded &&
                        !_booksByLanguage.containsKey(code)) {
                      setState(() => _loadLanguageBooks(code));
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _LanguageBooks extends StatelessWidget {
  const _LanguageBooks({required this.future});

  final Future<List<Book>> future;

  @override
  Widget build(BuildContext context) {
    final strings = (String key) => AppStrings.get(context, key);

    return FutureBuilder<List<Book>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return ListTile(
            title: Text(strings('books_load_error')),
          );
        }

        final books = snapshot.data ?? const <Book>[];

        if (books.isEmpty) {
          return ListTile(
            title: Text(strings('no_books_available')),
          );
        }

        return Column(
          children: books.map((book) {
            return ListTile(
              contentPadding: const EdgeInsetsDirectional.only(
                start: 56,
                end: 16,
              ),
              leading: _LanguageBookCover(
                path: book.coverImagePath,
              ),
              title: Text(
                book.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                book.author ?? book.translator ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BookDetailScreen(book: book),
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }
}

class _LanguageBookCover extends StatelessWidget {
  const _LanguageBookCover({required this.path});

  final String? path;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        width: 38,
        height: 54,
        child: path != null && path!.isNotEmpty
            ? Image.asset(
                path!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _placeholder(),
              )
            : _placeholder(),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: const Color(0xFFE9E4D8),
      alignment: Alignment.center,
      child: const Icon(
        Icons.menu_book_rounded,
        color: Color(0xFF17324D),
      ),
    );
  }
}
