import 'package:flutter/material.dart';

import '../data/catalog_database.dart';
import '../l10n/bibliographic_labels.dart';
import '../models/book.dart';
import 'pdf_reader_screen.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({required this.book, super.key});
  final Book book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  late String? _summary;
  bool _savingSummary = false;

  @override
  void initState() {
    super.initState();
    _summary = widget.book.summaryText;
  }

  String _label(String key) => bibliographicLabel(key, widget.book.languageCode);

  Future<void> _editSummary() async {
    final controller = TextEditingController(text: _summary ?? '');
    final direction = bookTextDirection(widget.book.languageCode);
    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(_label('summary')),
        content: SizedBox(
          width: 520,
          child: TextField(
            controller: controller,
            autofocus: true,
            minLines: 8,
            maxLines: 14,
            maxLength: 5000,
            textDirection: direction,
            textAlign: direction == TextDirection.rtl ? TextAlign.right : TextAlign.left,
            style: const TextStyle(fontFamily: 'NotoSansArabic'),
            decoration: const InputDecoration(
              hintText: 'Enter a summary or introduction (about one A4 page).',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (result == null || !mounted) return;
    setState(() => _savingSummary = true);
    try {
      await CatalogDatabase.instance.updateBookSummary(widget.book.id, result);
      if (!mounted) return;
      setState(() {
        _summary = result.trim().isEmpty ? null : result.trim();
        _savingSummary = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Book summary saved.')));
    } catch (_) {
      if (!mounted) return;
      setState(() => _savingSummary = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Unable to save the summary.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final direction = bookTextDirection(widget.book.languageCode);
    final rtl = direction == TextDirection.rtl;
    return Scaffold(
      appBar: AppBar(title: const Text('Book details')),
      body: Directionality(
        textDirection: direction,
        child: DefaultTextStyle.merge(
          style: TextStyle(fontFamily: rtl ? 'NotoSansArabic' : null),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox(
                    width: 150, height: 218,
                    child: widget.book.coverImagePath != null && widget.book.coverImagePath!.isNotEmpty
                        ? Image.asset(widget.book.coverImagePath!, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => _coverPlaceholder())
                        : _coverPlaceholder(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(_label('title'), style: Theme.of(context).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.secondary)),
              const SizedBox(height: 4),
              Text(widget.book.title, textAlign: rtl ? TextAlign.right : TextAlign.left,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
              if (widget.book.persianTitle != null)
                _DetailRow(label: _label('persianTitle'), value: widget.book.persianTitle!),
              if (widget.book.language != null)
                _DetailRow(label: _label('language'), value: widget.book.language!),
              if (widget.book.author != null)
                _DetailRow(label: 'Author', value: widget.book.author!),
              if (widget.book.translator != null)
                _DetailRow(label: _label('translator'), value: widget.book.translator!),
              if (widget.book.editor != null)
                _DetailRow(label: 'Editor', value: widget.book.editor!),
              if (widget.book.publicationPlace != null)
                _DetailRow(label: _label('place'), value: widget.book.publicationPlace!),
              if (widget.book.publisher != null)
                _DetailRow(label: _label('publisher'), value: widget.book.publisher!),
              if (widget.book.publicationYear != null)
                _DetailRow(label: _label('year'), value: '${widget.book.publicationYear}'),
              if (widget.book.pageCount != null)
                _DetailRow(label: _label('pages'), value: '${widget.book.pageCount}'),
              if (widget.book.sourcePage != null)
                _DetailRow(label: _label('sourcePage'), value: '${widget.book.sourcePage}'),
              const SizedBox(height: 22),
              Row(children: [
                Expanded(child: Text(_label('summary'), style: Theme.of(context).textTheme.titleLarge)),
                IconButton(
                  tooltip: 'Add or edit summary',
                  onPressed: _savingSummary ? null : _editSummary,
                  icon: _savingSummary ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.edit_outlined),
                ),
              ]),
              if (_summary == null || _summary!.isEmpty)
                Text('No summary has been added yet.', style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))
              else
                SelectableText(_summary!, textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.65)),
              const SizedBox(height: 26),
              Text('Read the book', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: widget.book.pdfSource == null
                      ? const Row(children: [Icon(Icons.picture_as_pdf_outlined, size: 30), SizedBox(width: 12), Expanded(child: Text('PDF file is not available yet.'))])
                      : ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.picture_as_pdf, size: 30),
                          title: const Text('Read PDF'),
                          subtitle: const Text('Read-only · Opens inside the app'),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => PdfReaderScreen(title: widget.book.title, source: widget.book.pdfSource!),
                          )),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 132, child: Text(label, style: TextStyle(color: Theme.of(context).colorScheme.secondary))),
      Expanded(child: Text(value)),
    ]),
  );
}

Widget _coverPlaceholder() => Container(
  color: const Color(0xFFE9E4D8), alignment: Alignment.center,
  child: const Column(mainAxisSize: MainAxisSize.min, children: [
    Icon(Icons.menu_book_rounded, size: 54, color: Color(0xFF17324D)),
    SizedBox(height: 8), Text('Cover unavailable', style: TextStyle(color: Color(0xFF17324D))),
  ]),
);
