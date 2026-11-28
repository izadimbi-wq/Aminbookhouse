
import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../l10n/bibliographic_labels.dart';
import '../models/book.dart';
import '../services/subject_index.dart';
import 'book_detail_screen.dart';

class SubjectsScreen extends StatefulWidget {
  const SubjectsScreen({super.key});

  @override
  State<SubjectsScreen> createState() => _SubjectsScreenState();
}

class _SubjectsScreenState extends State<SubjectsScreen> {
  late final Future<List<Book>> _booksFuture =
      CatalogDatabase.instance.getBooks();

  final _searchController = TextEditingController();

  SubjectDefinition? _selected;
  String? _selectedTag;
  String _search = '';

  // Hashtags are bibliographic subject values and remain in their original language.
  static const Map<String, List<String>> _tagTerms = {
    '#قرآن': ['قرآن', 'quran', 'qur’an', 'qur an'],
    '#توحید': ['توحید', 'monotheism'],
    '#اسلام': ['اسلام', 'islam'],
    '#معارف_اسلامی': ['معارف اسلامی', 'islamic knowledge'],
    '#اهل_بیت': ['اهل بیت', 'ahl al-bayt', 'ahlul bayt'],
    '#پیامبر': ['پیامبر', 'prophet', 'muhammad'],
    '#امام_علی': ['امام علی', 'imam ali'],
    '#تاریخ_اسلام': ['تاریخ اسلام', 'history of islam', 'islamic history'],
    '#رهبری': ['رهبری', 'leadership'],
    '#ولایت': ['ولایت', 'velayat', 'guardianship'],
    '#اندیشه_سیاسی': ['اندیشه سیاسی', 'political thought'],
    '#حکومت': ['حکومت', 'government', 'state'],
    '#انقلاب_اسلامی': ['انقلاب اسلامی', 'islamic revolution'],
    '#امام_خمینی': ['امام خمینی', 'خمینی', 'khomeini'],
    '#بیداری_اسلامی': ['بیداری اسلامی', 'islamic awakening'],
    '#فلسطین': ['فلسطین', 'palestine'],
    '#قدس': ['قدس', 'jerusalem', 'al quds'],
    '#مقاومت': ['مقاومت', 'resistance'],
    '#غزه': ['غزه', 'gaza'],
    '#زن': ['زن', 'women', 'woman', 'femme'],
    '#خانواده': ['خانواده', 'family'],
    '#حقوق_زن': ['حقوق زن', 'women rights'],
    '#جامعه': ['جامعه', 'society'],
    '#جوانان': ['جوان', 'جوانان', 'youth'],
    '#تربیت': ['تربیت', 'upbringing'],
    '#آموزش': ['آموزش', 'education', 'teaching'],
    '#دانشجو': ['دانشجو', 'student', 'students'],
    '#اخلاق': ['اخلاق', 'ethics', 'morality'],
    '#معنویت': ['معنویت', 'spirituality', 'spiritual'],
    '#عرفان': ['عرفان', 'mysticism', 'irfan'],
    '#عبادت': ['عبادت', 'worship', 'prayer'],
    '#اقتصاد': ['اقتصاد', 'economy', 'economics'],
    '#عدالت': ['عدالت', 'justice'],
    '#کار': ['کار', 'work', 'labor'],
    '#پیشرفت': ['پیشرفت', 'development', 'progress'],
    '#روابط_بین_الملل': ['بین الملل', 'international', 'foreign policy'],
    '#جهان_اسلام': ['جهان اسلام', 'muslim world', 'islamic world'],
    '#وحدت': ['وحدت', 'unity', 'solidarity'],
  };

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Book> _filteredBooks(
    Map<SubjectDefinition, List<Book>> classified,
  ) {
    Iterable<Book> result =
        classified[_selected] ?? const <Book>[];

    if (_selectedTag != null) {
      final terms = _tagTerms[_selectedTag!] ?? const <String>[];

      result = result.where((book) {
        final title =
            '${book.title} ${book.persianTitle ?? ''}'.toLowerCase();

        return terms.any(
          (term) => title.contains(term.toLowerCase()),
        );
      });
    }

    final query = _search.trim().toLowerCase();

    if (query.isNotEmpty) {
      result = result.where((book) =>
          '${book.title} ${book.persianTitle ?? ''}'
              .toLowerCase()
              .contains(query));
    }

    return result.toList(growable: false);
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
              onPressed: () => setState(() {
                _selected = null;
                _selectedTag = null;
                _search = '';
                _searchController.clear();
              }),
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

          final classified =
              classifyBooks(snapshot.data ?? const <Book>[]);

          if (_selected == null) {
            final entries = classified.entries.toList();

            if (entries.isEmpty) {
              return const Center(
                child: Text(
                  'No recognizable subjects were found in the current catalog.',
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Subjects are inferred from words in book titles. '
                  'Select a subject to browse related books and hashtags.',
                ),
                const SizedBox(height: 12),

                ...entries.map(
                  (entry) => Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        child: Icon(Icons.tag),
                      ),
                      title: Text(entry.key.title),
                      subtitle: Text(
                        '${entry.value.length} books · '
                        '${entry.key.tags.join('  ')}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => setState(() {
                        _selected = entry.key;
                        _selectedTag = null;
                        _search = '';
                        _searchController.clear();
                      }),
                    ),
                  ),
                ),
              ],
            );
          }

          final selectedBooks = _filteredBooks(classified);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                _selectedTag ?? _selected!.title,
                style: Theme.of(context).textTheme.titleLarge,
              ),

              const SizedBox(height: 10),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selected!.tags.map(
                  (tag) => ActionChip(
                    avatar: const Icon(Icons.tag, size: 16),
                    label: Text(tag),
                    onPressed: () => setState(() {
                      _selectedTag =
                          _selectedTag == tag ? null : tag;
                    }),
                    backgroundColor: _selectedTag == tag
                        ? Theme.of(context)
                            .colorScheme
                            .secondaryContainer
                        : null,
                  ),
                ).toList(),
              ),

              const SizedBox(height: 12),

              TextField(
                controller: _searchController,
                onChanged: (value) =>
                    setState(() => _search = value),
                decoration: InputDecoration(
                  hintText: 'Search books in this subject or hashtag',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () => setState(() {
                            _searchController.clear();
                            _search = '';
                          }),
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
                    'No books with a matching title were found '
                    'for this hashtag or search term.',
                  ),
                ),

              ...selectedBooks.map((book) {
                final direction =
                    bookTextDirection(book.languageCode);

                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_outlined),

                    title: Directionality(
                      textDirection: direction,
                      child: Text(
                        book.title,
                        textAlign:
                            direction == TextDirection.rtl
                                ? TextAlign.right
                                : TextAlign.left,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                    subtitle: Directionality(
                      textDirection: direction,
                      child: Text(
                        book.language ?? 'Unknown language',
                        textAlign:
                            direction == TextDirection.rtl
                                ? TextAlign.right
                                : TextAlign.left,
                      ),
                    ),

                    trailing: const Icon(Icons.chevron_right),

                    onTap: () =>
                        Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            BookDetailScreen(book: book),
                      ),
                    ),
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
