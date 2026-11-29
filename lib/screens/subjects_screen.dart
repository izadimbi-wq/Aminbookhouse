
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import '../services/subject_index.dart';
import '../l10n/bibliographic_labels.dart';
import 'book_detail_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  late final Future<List<Book>> _booksFuture =
      CatalogDatabase.instance.getBooks();

  final TextEditingController _searchController =
      TextEditingController();

  SubjectDefinition? _selected;
  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Book> _filteredBooks(
    Map<SubjectDefinition, List<Book>> classified,
  ) {
    if (_selected == null) return const [];

    Iterable<Book> result =
        classified[_selected] ?? const <Book>[];

    final query = _search.trim().toLowerCase();

    if (query.isNotEmpty) {
      result = result.where((book) {
        final searchable = [
          book.title,
          book.persianTitle ?? '',
          book.author ?? '',
          book.translator ?? '',
          book.subjects ?? '',
        ].join(' ').toLowerCase();

        return searchable.contains(query);
      });
    }

    return result.toList(growable: false);
  }

  void _clearSelection() {
    setState(() {
      _selected = null;
      _search = '';
      _searchController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Subjects & Hashtags'),
        actions: [
          if (_selected != null)
            IconButton(
              tooltip: 'Show all subjects',
              onPressed: _clearSelection,
              icon: const Icon(Icons.grid_view_rounded),
            ),
        ],
      ),
      body: FutureBuilder<List<Book>>(
        future: _booksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load the subject index.'),
            );
          }

          final books = snapshot.data ?? const <Book>[];
          final classified = classifyBooks(books);

          if (_selected == null) {
            final entries = classified.entries.toList();

            if (entries.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'No bibliographic subjects are available yet. '
                    'Add subjects to the books data to display them here.',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Browse bibliographic subjects by language. '
                  'Subjects and hashtags are displayed in the original '
                  'language recorded for each book.',
                ),
                const SizedBox(height: 12),
                ...entries.map((entry) {
                  final languageCode =
                      entry.key.languageCode;

                  final direction =
                      bookTextDirection(languageCode);

                  final languageBooks = entry.value;

                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.tag),
                      ),
                      title: Directionality(
                        textDirection: direction,
                        child: Text(
                          entry.key.title,
                          textAlign:
                              direction == TextDirection.rtl
                                  ? TextAlign.right
                                  : TextAlign.left,
                        ),
                      ),
                      subtitle: Text(
                        '${languageBooks.length} books · '
                        '${entry.key.tags.join('  ')}',
                        textDirection: direction,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        setState(() {
                          _selected = entry.key;
                          _search = '';
                          _searchController.clear();
                        });
                      },
                    ),
                  );
                }),
              ],
            );
          }

          final selectedBooks = _filteredBooks(classified);
          final direction =
              bookTextDirection(_selected!.languageCode);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Directionality(
                textDirection: direction,
                child: Text(
                  _selected!.title,
                  textAlign: direction == TextDirection.rtl
                      ? TextAlign.right
                      : TextAlign.left,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selected!.tags.map((tag) {
                  return ActionChip(
                    avatar: const Icon(Icons.tag, size: 16),
                    label: Directionality(
                      textDirection: direction,
                      child: Text(tag),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _search = value);
                },
                decoration: InputDecoration(
                  hintText: 'Search books in this subject',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            setState(() {
                              _searchController.clear();
                              _search = '';
                            });
                          },
                          icon: const Icon(Icons.clear),
                        ),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text('${selectedBooks.length} related books'),
              const SizedBox(height: 8),
              if (selectedBooks.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text(
                    'No books were found for this subject or search term.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ...selectedBooks.map((book) {
                final bookDirection =
                    bookTextDirection(book.languageCode);

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),
                    title: Directionality(
                      textDirection: bookDirection,
                      child: Text(
                        book.title,
                        textAlign:
                            bookDirection == TextDirection.rtl
                                ? TextAlign.right
                                : TextAlign.left,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    subtitle: Directionality(
                      textDirection: bookDirection,
                      child: Text(
                        book.language ?? 'Unknown language',
                        textAlign:
                            bookDirection == TextDirection.rtl
                                ? TextAlign.right
                                : TextAlign.left,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right),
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
              }),
            ],
          );
        },
      ),
    );
  }
}
