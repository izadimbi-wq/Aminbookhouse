import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../models/book.dart';
import 'book_detail_screen.dart';
import '../widgets/catalog_export_actions.dart';

class AdvancedSearchScreen extends StatefulWidget {
  const AdvancedSearchScreen({super.key});

  @override
  State<AdvancedSearchScreen> createState() => _AdvancedSearchScreenState();
}

class _AdvancedSearchScreenState extends State<AdvancedSearchScreen> {
  final _title = TextEditingController();
  final _author = TextEditingController();
  final _translator = TextEditingController();
  final _editor = TextEditingController();
  Future<List<Book>>? _results;

  void _search() {
    setState(() {
      _results = CatalogDatabase.instance.advancedSearch(
        title: _title.text,
        author: _author.text,
        translator: _translator.text,
        editor: _editor.text,
      );
    });
  }

  void _clear() {
    _title.clear();
    _author.clear();
    _translator.clear();
    _editor.clear();
    setState(() => _results = null);
  }

  @override
  void dispose() {
    _title.dispose();
    _author.dispose();
    _translator.dispose();
    _editor.dispose();
    super.dispose();
  }

  Widget _field(String label, TextEditingController controller) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextField(
          controller: controller,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            isDense: true,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Advanced Search'),
        actions: _results == null ? const [] : [CatalogExportActions(results: _results!)],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('Search bibliographic records by title and creator.',
                    style: Theme.of(context).textTheme.bodyMedium),
                const SizedBox(height: 16),
                _field('Title', _title),
                _field('Author', _author),
                _field('Translator', _translator),
                _field('Editor', _editor),
                Text(
                  'Author and editor details are not present in the supplied bibliography yet. These fields will return matches when verified metadata is added.',
                  style: Theme.of(context).textTheme.bodySmall,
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
                if (_results != null) ...[
                  const SizedBox(height: 16),
                  FutureBuilder<List<Book>>(
                    future: _results,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const LinearProgressIndicator();
                      }
                      if (snapshot.hasError) {
                        return const Text('Search could not be completed. Please try again.');
                      }
                      final count = snapshot.data?.length ?? 0;
                      return Text('$count ${count == 1 ? 'result' : 'results'} found',
                          style: Theme.of(context).textTheme.titleSmall);
                    },
                  ),
                ],
              ],
            ),
          ),
          if (_results != null)
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.42,
              child: FutureBuilder<List<Book>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Unable to load search results.'));
                  }
                  final books = snapshot.data ?? const <Book>[];
                  if (books.isEmpty) {
                    return const Center(child: Text('No matching records found.'));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: books.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final book = books[index];
                      return Card(
                        child: ListTile(
                          leading: const Icon(Icons.menu_book_outlined),
                          title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${book.language ?? 'Unknown language'} · ${book.translator ?? 'No translator listed'}'),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => BookDetailScreen(book: book),
                          )),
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
