
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import '../widgets/catalog_export_actions.dart';
import 'advanced_search_screen.dart';
import 'book_detail_screen.dart';

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({
    this.initialQuery = '',
    this.initialLanguageCode,
    this.initialPublicationPlace,
    super.key,
  });

  final String initialQuery;
  final String? initialLanguageCode;
  final String? initialPublicationPlace;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String? _languageCode;
  late Future<List<Book>> _booksFuture;
  late Future<List<Map<String, String>>> _languagesFuture;

  @override
  void initState() {
    super.initState();

    _searchController.text = widget.initialQuery;
    _languageCode = widget.initialLanguageCode;

    _booksFuture = _loadBooks();
    _languagesFuture = CatalogDatabase.instance.getLanguages();
  }

  Future<List<Book>> _loadBooks() {
    return CatalogDatabase.instance.getBooks(
      query: _searchController.text,
      languageCode: _languageCode,
      publicationPlace: widget.initialPublicationPlace,
    );
  }

  void _refresh() {
    setState(() {
      _booksFuture = _loadBooks();
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _refresh();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Book catalog'),
        actions: [
          CatalogExportActions(results: _booksFuture),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => _refresh(),
              decoration: InputDecoration(
                hintText:
                    'Search titles, Book ID, subjects, people, publishers...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.clear),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
            child: FutureBuilder<List<Book>>(
              future: _booksFuture,
              builder: (context, snapshot) {
                final count = snapshot.data?.length;

                final label =
                    snapshot.connectionState == ConnectionState.waiting
                        ? 'Counting results…'
                        : count == null
                            ? 'Results unavailable'
                            : '$count ${count == 1 ? 'result' : 'results'} found';

                return Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: FutureBuilder<List<Map<String, String>>>(
              future: _languagesFuture,
              builder: (context, snapshot) {
                final languages = snapshot.data ?? const [];

                return DropdownButtonFormField<String?>(
                  value: _languageCode,
                  decoration: const InputDecoration(
                    labelText: 'Filter by language',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('All languages'),
                    ),
                    ...languages.map(
                      (language) => DropdownMenuItem<String?>(
                        value: language['code'],
                        child: Text(
                          '${language['name']} (${language['count']})',
                        ),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _languageCode = value;
                      _booksFuture = _loadBooks();
                    });
                  },
                );
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedSearchScreen(),
                    ),
                  );
                },
                icon: const Icon(Icons.manage_search),
                label: const Text('Advanced Search'),
              ),
            ),
          ),

          Expanded(
            child: FutureBuilder<List<Book>>(
              future: _booksFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                if (snapshot.hasError) {
                  return const Center(
                    child: Text(
                      'The catalog could not be loaded. Please try again.',
                    ),
                  );
                }

                final books = snapshot.data ?? const <Book>[];

                if (books.isEmpty) {
                  return const Center(
                    child: Text('No matching books found.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                  itemCount: books.length,
                  separatorBuilder: (_, __) =>
                      const SizedBox(height: 6),
                  itemBuilder: (context, index) {
                    final book = books[index];

                    final catalogId =
                        book.catalogId?.trim().isNotEmpty == true
                            ? book.catalogId!.trim()
                            : 'Not assigned';

                    return Card(
                      child: ListTile(
                        leading: _BookCover(
                          path: book.coverImagePath,
                          size: 58,
                        ),
                        title: Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          'Book ID: $catalogId\n'
                          '${book.language ?? 'Unknown language'}\n'
                          '${book.persianTitle ?? ''}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => BookDetailScreen(
                                book: book,
                              ),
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

class _BookCover extends StatelessWidget {
  const _BookCover({
    required this.path,
    this.size = 72,
  });

  final String? path;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        width: size * 0.70,
        height: size,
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
        size: 27,
      ),
    );
  }
}
