import 'package:flutter/material.dart';

import '../models/book.dart';
import 'pdf_reader_screen.dart';

/// Displays bibliographic details and the optional in-app PDF reader entry.
class BookDetailScreen extends StatelessWidget {
  const BookDetailScreen({required this.book, super.key});

  final Book book;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Book details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 150, height: 218,
                child: book.coverImagePath != null && book.coverImagePath!.isNotEmpty
                    ? Image.asset(book.coverImagePath!, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _coverPlaceholder())
                    : _coverPlaceholder(),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            book.title,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (book.persianTitle != null)
            _DetailRow(label: 'Persian title', value: book.persianTitle!),
          if (book.language != null)
            _DetailRow(label: 'Language', value: book.language!),
          if (book.translator != null)
            _DetailRow(label: 'Translator', value: book.translator!),
          if (book.publicationPlace != null)
            _DetailRow(label: 'Publication place', value: book.publicationPlace!),
          if (book.publisher != null)
            _DetailRow(label: 'Publisher', value: book.publisher!),
          if (book.publicationYear != null)
            _DetailRow(label: 'Publication year', value: '${book.publicationYear}'),
          if (book.pageCount != null)
            _DetailRow(label: 'Pages', value: '${book.pageCount}'),
          if (book.sourcePage != null)
            _DetailRow(label: 'Source page', value: '${book.sourcePage}'),
          const SizedBox(height: 24),
          Text(
            'Read the book',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: book.pdfSource == null
                  ? const Row(
                      children: [
                        Icon(Icons.picture_as_pdf_outlined, size: 30),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text('PDF file is not available yet.'),
                        ),
                      ],
                    )
                  : ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.picture_as_pdf, size: 30),
                      title: const Text('Read PDF'),
                      subtitle: const Text('Read-only · Opens inside the app'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PdfReaderScreen(
                            title: book.title,
                            source: book.pdfSource!,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: TextStyle(color: Theme.of(context).colorScheme.secondary),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}


Widget _coverPlaceholder() => Container(
  color: const Color(0xFFE9E4D8),
  alignment: Alignment.center,
  child: const Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.menu_book_rounded, size: 54, color: Color(0xFF17324D)),
    SizedBox(height: 8),
    Text('Cover unavailable', style: TextStyle(color: Color(0xFF17324D))),
  ]),
);
