import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../l10n/bibliographic_labels.dart';
import '../l10n/language_localization.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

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

  String _ui(String key) {
    return languageUi(context, key);
  }

  String _languageName(Map<String, String> language) {
    final code = language['code'] ?? '';
    final fallback = language['name'] ?? _ui('unknown_language');

    return localizedLanguageName(
      context,
      code,
      fallback,
    );
  }

  void _loadLanguageBooks(String code) {
    _booksByLanguage.putIfAbsent(
      code,
      () => CatalogDatabase.instance.getBooks(languageCode: code),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_ui('page_title')),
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
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _ui('load_error'),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          final languages = snapshot.data ?? const [];

          if (languages.isEmpty) {
            return Center(
              child: Text(_ui('no_languages')),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: languages.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final language = languages[index];
              final code = language['code'] ?? '';
              final name = _languageName(language);
              final count = language['count'] ?? '0';

              return Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  key: PageStorageKey<String>('language_$code'),
                  leading: const Icon(Icons.translate),
                  title: Text(
                    name,
                    textDirection: bookTextDirection(code),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text('$count ${_ui('books')}'),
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
  const _LanguageBooks({
    required this.future,
  });

  final Future<List<Book>> future;

  @override
  Widget build(BuildContext context) {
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
            title: Text(
              languageUi(context, 'books_error'),
            ),
          );
        }

        final books = snapshot.data ?? const <Book>[];

        if (books.isEmpty) {
          return ListTile(
            title: Text(
              languageUi(context, 'no_books'),
            ),
          );
        }

        return Column(
          children: books.map((book) {
            final direction =
                bookTextDirection(book.languageCode);

            return ListTile(
              contentPadding:
                  const EdgeInsetsDirectional.only(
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
                textDirection: direction,
              ),
              subtitle: Text(
                book.author ?? book.translator ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textDirection: direction,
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
  const _LanguageBookCover({
    required this.path,
  });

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
