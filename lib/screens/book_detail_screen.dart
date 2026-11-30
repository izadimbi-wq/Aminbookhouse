
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';

import '../models/book.dart';
import '../l10n/bibliographic_labels.dart';
import 'catalog_screen.dart';
import 'pdf_reader_screen.dart';

class BookDetailScreen extends StatefulWidget {
  const BookDetailScreen({
    required this.book,
    super.key,
  });

  final Book book;

  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends State<BookDetailScreen> {
  Book get book => widget.book;

  late final AudioPlayer _audioPlayer;
  StreamSubscription<PlayerState>? _playerStateSubscription;

  PlayerState _playerState = PlayerState.stopped;
  bool _isAudioLoading = false;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();

    _playerStateSubscription =
        _audioPlayer.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _playerState = state;
      });
    });
  }

  @override
  void dispose() {
    _playerStateSubscription?.cancel();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _toggleAudiobook() async {
    final assetPath = book.audiobookAssetPath;

    if (assetPath == null ||
        assetPath.isEmpty ||
        _isAudioLoading) {
      return;
    }

    if (_playerState == PlayerState.playing) {
      await _audioPlayer.pause();
      return;
    }

    if (_playerState == PlayerState.paused) {
      await _audioPlayer.resume();
      return;
    }

    setState(() {
      _isAudioLoading = true;
    });

    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      await _audioPlayer.play(BytesSource(bytes));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to play this audiobook.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAudioLoading = false;
        });
      }
    }
  }

  void _openSearch(
    BuildContext context,
    String value, {
    String? languageCode,
    String? publicationPlace,
  }) {
    if (value.trim().isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CatalogScreen(
          initialQuery:
              languageCode != null || publicationPlace != null
                  ? ''
                  : value.trim(),
          initialLanguageCode: languageCode,
          initialPublicationPlace: publicationPlace,
        ),
      ),
    );
  }

  Widget _linkedRow(
    BuildContext context, {
    required String label,
    required String value,
    String? languageCode,
    String? publicationPlace,
    bool rtl = false,
    String? fontFamily,
  }) {
    final family =
        fontFamily ?? bookFontFamily(book.languageCode);

    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: TextStyle(
                color:
                    Theme.of(context).colorScheme.secondary,
              ),
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: () => _openSearch(
                context,
                value,
                languageCode: languageCode,
                publicationPlace: publicationPlace,
              ),
              child: Text(
                value,
                textDirection:
                    rtl ? TextDirection.rtl : null,
                textAlign:
                    rtl ? TextAlign.right : TextAlign.start,
                style: TextStyle(
                  fontFamily: family,
                  height: book.languageCode == 'ur'
                      ? 2.0
                      : book.languageCode == 'ps'
                          ? 1.75
                          : 1.5,
                  color:
                      Theme.of(context).colorScheme.primary,
                  decoration: TextDecoration.underline,
                  decorationColor:
                      Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ),
          Icon(
            Icons.open_in_new,
            size: 15,
            color:
                Theme.of(context).colorScheme.secondary,
          ),
        ],
      ),
    );
  }

  Widget _plainRow(
    BuildContext context, {
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 132,
            child: Text(
              label,
              style: TextStyle(
                color:
                    Theme.of(context).colorScheme.secondary,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(value),
          ),
        ],
      ),
    );
  }

  List<String> _subjectList() {
    final raw = book.subjects?.trim() ?? '';

    if (raw.isEmpty) return const [];

    return raw
        .split(RegExp(r'[,;|\n\r]+'))
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty)
        .toList();
  }

  void _openPdf(BuildContext context) {
    final source = book.pdfSource;

    if (source == null) return;

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PdfReaderScreen(
          title: book.title,
          source: source,
        ),
      ),
    );
  }

  Widget _readingOptions(BuildContext context) {
    final hasPdf = book.pdfSource != null;
    final hasAudiobook =
        book.audiobookAssetPath?.isNotEmpty == true;

    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    hasPdf ? () => _openPdf(context) : null,
                icon: Icon(
                  hasPdf
                      ? Icons.picture_as_pdf
                      : Icons.picture_as_pdf_outlined,
                  size: 25,
                ),
                label: const Text('PDF'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(vertical: 15),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    hasAudiobook ? _toggleAudiobook : null,
                icon: _isAudioLoading
                    ? const SizedBox(
                        width: 25,
                        height: 25,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        _playerState == PlayerState.playing
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        size: 25,
                      ),
                label: const Text('Audiobook'),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(vertical: 15),
                  disabledForegroundColor:
                      colorScheme.onSurface.withValues(
                    alpha: 0.45,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final direction =
        bookTextDirection(book.languageCode);

    final rtl = direction == TextDirection.rtl;
    final subjects = _subjectList();
    final summary = book.summaryText?.trim();

    final displayedBookId =
        book.catalogId?.trim().isNotEmpty == true
            ? book.catalogId!.trim()
            : 'Not assigned';

    final baseTheme = Theme.of(context);
    final family = bookFontFamily(book.languageCode);

    final detailTheme = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(
        fontFamily: family,
      ),
    );

    final lineHeight =
        book.languageCode == 'ur'
            ? 2.0
            : book.languageCode == 'ps'
                ? 1.75
                : 1.5;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book details'),
      ),
      body: Theme(
        data: detailTheme,
        child: Directionality(
          textDirection: direction,
          child: DefaultTextStyle.merge(
            style: TextStyle(
              fontFamily: family,
              height: lineHeight,
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Cover aligned to the reading direction.
                Align(
                  alignment:
                      AlignmentDirectional.centerStart,
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(10),
                    child: SizedBox(
                      width: 150,
                      height: 218,
                      child:
                          book.coverImagePath != null &&
                                  book.coverImagePath!.isNotEmpty
                              ? Image.asset(
                                  book.coverImagePath!,
                                  fit: BoxFit.contain,
                                  alignment: Alignment.center,
                                  errorBuilder:
                                      (_, __, ___) =>
                                          _coverPlaceholder(),
                                )
                              : _coverPlaceholder(),
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  'Book ID',
                  style: detailTheme.textTheme.labelLarge,
                ),

                const SizedBox(height: 4),

                SelectableText(
                  displayedBookId,
                  style: detailTheme.textTheme.titleMedium
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Text(
                  'Title',
                  style: detailTheme.textTheme.labelLarge,
                ),

                const SizedBox(height: 5),

                Text(
                  book.title,
                  textAlign:
                      rtl ? TextAlign.right : TextAlign.left,
                  style: detailTheme.textTheme.headlineSmall
                      ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (book.persianTitle != null &&
                    book.persianTitle!.trim().isNotEmpty)
                  _linkedRow(
                    context,
                    label: 'Persian title',
                    value: book.persianTitle!,
                    rtl: true,
                    fontFamily:
                        persianFieldFontFamily(),
                  ),

                const SizedBox(height: 22),

                Text(
                  'Bibliographic Information',
                  style: detailTheme.textTheme.titleLarge,
                ),

                if (book.language != null &&
                    book.language!.trim().isNotEmpty)
                  _linkedRow(
                    context,
                    label: 'Language',
                    value: book.language!,
                    languageCode: book.languageCode,
                    rtl: rtl,
                  ),

                if (book.author?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'Author',
                    value: book.author!,
                    rtl: rtl,
                  ),

                if (book.translator?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'Translator',
                    value: book.translator!,
                    rtl: rtl,
                  ),

                if (book.editor?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'Editor',
                    value: book.editor!,
                    rtl: rtl,
                  ),

                if (book.publisher?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'Publisher',
                    value: book.publisher!,
                    rtl: rtl,
                  ),

                if (book.publicationPlace?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'Publication place',
                    value: book.publicationPlace!,
                    publicationPlace:
                        book.publicationPlace,
                    rtl: rtl,
                  ),

                if (book.publicationYear != null)
                  _linkedRow(
                    context,
                    label: 'Publication year',
                    value: '${book.publicationYear}',
                  ),

                if (book.pageCount != null)
                  _plainRow(
                    context,
                    label: 'Pages',
                    value: '${book.pageCount}',
                  ),

                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 24),

                  Text(
                    'Subjects & Hashtags',
                    style: detailTheme.textTheme.titleLarge,
                  ),

                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    runSpacing: 9,
                    children: subjects.map((subject) {
                      final tag = subject.startsWith('#')
                          ? subject
                          : '#$subject';

                      return ActionChip(
                        avatar: const Icon(
                          Icons.tag,
                          size: 16,
                        ),
                        label: Text(
                          tag,
                          textDirection: direction,
                        ),
                        onPressed: () => _openSearch(
                          context,
                          subject,
                        ),
                      );
                    }).toList(),
                  ),
                ],

                if (summary != null &&
                    summary.isNotEmpty) ...[
                  const SizedBox(height: 26),

                  Text(
                    'Summary & Description',
                    style: detailTheme.textTheme.titleLarge,
                  ),

                  const SizedBox(height: 12),

                  SelectableText(
                    summary,
                    textAlign: rtl
                        ? TextAlign.right
                        : TextAlign.left,
                    style: detailTheme.textTheme.bodyLarge
                        ?.copyWith(
                      height: lineHeight,
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                Text(
                  'Read the book',
                  style: detailTheme.textTheme.titleLarge,
                ),

                const SizedBox(height: 10),

                _readingOptions(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _coverPlaceholder() {
  return Container(
    color: const Color(0xFFE9E4D8),
    alignment: Alignment.center,
    child: const Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.menu_book_rounded,
          size: 54,
          color: Color(0xFF17324D),
        ),
        SizedBox(height: 8),
        Text(
          'Cover unavailable',
          style: TextStyle(
            color: Color(0xFF17324D),
          ),
        ),
      ],
    ),
  );
}
