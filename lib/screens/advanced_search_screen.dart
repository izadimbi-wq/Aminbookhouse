
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() =>
      _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final TextEditingController _query = TextEditingController();

  String _selectedField = 'title';
  bool _hasText = false;
  bool _hasAudio = false;
  Future<List<Book>>? _results;
  String? _searchMessage;

  static const Map<String, String> _fields = {
    'title': 'Title',
    'authors': 'Author / Translator / Editor',
    'publisher': 'Publisher',
    'place': 'Publication Place',
    'years': 'Publication Year',
    'subjects': 'Subjects',
    'keywords': 'Keywords',
    'language': 'Language',
  };

  Future<void> _search() async {
    final value = _query.text.trim();

    if (value.isEmpty) {
      setState(() {
        _results = null;
        _searchMessage = 'Enter a search term first.';
      });
      return;
    }

    setState(() {
      _searchMessage = null;
      _results = null;
    });

    try {
      Future<List<Book>> searchFuture;

      switch (_selectedField) {
        case 'title':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            title: value,
          );
          break;

        case 'authors':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            authors: value,
          );
          break;

        case 'publisher':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            publisher: value,
          );
          break;

        case 'place':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            publicationPlace: value,
          );
          break;

        case 'years':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            years: value,
          );
          break;

        case 'subjects':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            subjects: value,
          );
          break;

        case 'keywords':
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            keywords: value,
          );
          break;

        case 'language':
          searchFuture = _searchLanguage(value);
          break;

        default:
          searchFuture = CatalogDatabase.instance.advancedSearch(
            hasText: _hasText,
            hasAudio: _hasAudio,
            title: value,
          );
      }

      setState(() {
        _results = searchFuture;
      });
    } catch (error) {
      setState(() {
        _searchMessage = 'Search could not be completed: $error';
      });
    }
  }

  Future<List<Book>> _searchLanguage(String value) async {
    final languages = await CatalogDatabase.instance.getLanguages();
    final term = value.toLowerCase();

    final matches = languages.where((language) {
      final name = (language['name'] ?? '').toLowerCase();
      final code = (language['code'] ?? '').toLowerCase();

      return name == term || code == term;
    }).toList();

    if (matches.isEmpty) {
      final partialMatches = languages.where((language) {
        final name = (language['name'] ?? '').toLowerCase();
        final code = (language['code'] ?? '').toLowerCase();

        return name.contains(term) || code.contains(term);
      }).toList();

      if (partialMatches.length != 1) {
        throw StateError(
          partialMatches.isEmpty
              ? 'No language matched this search.'
              : 'More than one language matched. Enter the full language name or code.',
        );
      }

      matches.add(partialMatches.first);
    }

    return CatalogDatabase.instance.getBooks(
      languageCode: matches.first['code'],
      hasText: _hasText,
      hasAudio: _hasAudio,
    );
  }

  void _clear() {
    _query.clear();

    setState(() {
      _selectedField = 'title';
      _hasText = false;
      _hasAudio = false;
      _results = null;
      _searchMessage = null;
    });
  }

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Search'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(
                  'Select a field and enter your search term.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),

                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _query,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _search(),
                          decoration: const InputDecoration(
                            labelText: 'Search term',
                            hintText: 'Enter your search...',
                            prefixIcon: Icon(Icons.search),
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 150,
                        child: DropdownButtonFormField<String>(
                          initialValue: _selectedField,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Field',
                            border: OutlineInputBorder(),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 13,
                            ),
                          ),
                          items: _fields.entries.map((entry) {
                            return DropdownMenuItem<String>(
                              value: entry.key,
                              child: Text(
                                entry.value,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12),
                              ),
                            );
                          }).toList(),
                          onChanged: (value) {
                            if (value == null) return;

                            setState(() {
                              _selectedField = value;
                              _results = null;
                              _searchMessage = null;
                            });
                          },
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        value: _hasText,
                        onChanged: (value) {
                          setState(() {
                            _hasText = value ?? false;
                          });
                        },
                        title: Text(
                          'TEXT',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        secondary: Icon(
                          Icons.description_outlined,
                          color: Theme.of(context).colorScheme.secondary,
                          size: 20,
                        ),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: CheckboxListTile(
                        value: _hasAudio,
                        onChanged: (value) {
                          setState(() {
                            _hasAudio = value ?? false;
                          });
                        },
                        title: Text(
                          'AUDIO',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        secondary: Icon(
                          Icons.headphones_outlined,
                          color: Theme.of(context).colorScheme.secondary,
                          size: 20,
                        ),
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _search,
                        icon: const Icon(Icons.search),
                        label: const Text('Search'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: _clear,
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear'),
                    ),
                  ],
                ),

                if (_searchMessage != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _searchMessage!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],

                if (_results != null) ...[
                  const SizedBox(height: 14),
                  FutureBuilder<List<Book>>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState ==
                          ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }

                      if (snapshot.hasError) {
                        return Text(
                          snapshot.error.toString(),
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                        );
                      }

                      final count = snapshot.data?.length ?? 0;

                      return Text(
                        '$count ${count == 1 ? 'result' : 'results'} found',
                        style: Theme.of(context).textTheme.titleSmall,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),

          if (_results != null)
            SizedBox(
              height: MediaQuery.sizeOf(context).height * .48,
              child: FutureBuilder<List<Book>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(),
                    );
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          snapshot.error.toString(),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  final books = snapshot.data ?? const <Book>[];

                  if (books.isEmpty) {
                    return const Center(
                      child: Text('No matching records found.'),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                    itemCount: books.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: 5),
                    itemBuilder: (context, index) {
                      final book = books[index];

                      return Card(
                        child: ListTile(
                          dense: true,
                          leading: const Icon(
                            Icons.menu_book_outlined,
                          ),
                          title: Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            '${book.language ?? 'Unknown language'} · '
                            '${book.translator ?? 'No translator listed'}',
                          ),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    BookDetailScreen(book: book),
                              ),
                            );
                          },
                        ),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
