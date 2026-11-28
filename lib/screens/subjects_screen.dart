import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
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

  SubjectDefinition? _selected;
  String? _selectedTag;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('موضوعات و هشتگ‌ها'),
        actions: [
          if (_selected != null)
            IconButton(
              tooltip: 'نمایش همه موضوعات',
              onPressed: () => setState(() { _selected = null; _selectedTag = null; }),
              icon: const Icon(Icons.grid_view_rounded),
            ),
        ],
      ),
      body: FutureBuilder<List<Book>>(
        future: _booksFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return const Center(child: Text('بارگذاری نمایه موضوعی انجام نشد.'));
          }
          final books = snapshot.data ?? const <Book>[];
          final classified = classifyBooks(books);
          if (_selected == null) {
            final entries = classified.entries.toList();
            if (entries.isEmpty) {
              return const Center(child: Text('برای کتاب‌های فعلی موضوع قابل تشخیصی پیدا نشد.'));
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'موضوعات بر اساس واژه‌های موجود در عنوان کتاب‌ها استخراج شده‌اند. با انتخاب هر موضوع، کتاب‌های مرتبط و هشتگ‌های آن را ببینید.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                ...entries.map((entry) => Card(
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.tag)),
                    title: Text(entry.key.title),
                    subtitle: Text('${entry.value.length} کتاب · ${entry.key.tags.join('  ')}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => setState(() => _selected = entry.key),
                  ),
                )),
              ],
            );
          }

          final selectedBooks = classified[_selected] ?? const <Book>[];
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(_selectedTag ?? _selected!.title,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selected!.tags.map((tag) => ActionChip(
                  avatar: const Icon(Icons.tag, size: 16),
                  label: Text(tag),
                  onPressed: () => setState(() => _selectedTag = tag),
                  backgroundColor: _selectedTag == tag
                      ? Theme.of(context).colorScheme.secondaryContainer
                      : null,
                )).toList(), 
              ),
              const SizedBox(height: 12),
              Text('${selectedBooks.length} کتاب مرتبط'),
              const SizedBox(height: 8),
              ...selectedBooks.map((book) => Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book_outlined),
                  title: Text(book.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  subtitle: Text(book.language ?? 'زبان نامشخص'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => BookDetailScreen(book: book),
                  )),
                ),
              )),
            ],
          );
        },
      ),
    );
  }
}
