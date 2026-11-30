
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

  static const Map<String, Map<String, String>> _localLabels = {
    'fa': {
      'author': 'نویسنده',
      'editor': 'ویراستار',
      'bibliography': 'اطلاعات کتاب‌شناختی',
      'subjects': 'موضوعات و برچسب‌ها',
      'readBook': 'مطالعه کتاب',
    },
    'ar': {
      'author': 'المؤلف',
      'editor': 'المحرر',
      'bibliography': 'المعلومات الببليوغرافية',
      'subjects': 'الموضوعات والوسوم',
      'readBook': 'اقرأ الكتاب',
    },
    'ur': {
      'author': 'مصنف',
      'editor': 'مدیر',
      'bibliography': 'کتابی معلومات',
      'subjects': 'موضوعات اور ہیش ٹیگز',
      'readBook': 'کتاب پڑھیں',
    },
    'ps': {
      'author': 'لیکوال',
      'editor': 'سمونګر',
      'bibliography': 'کتابتوني معلومات',
      'subjects': 'موضوعات او نښانونه',
      'readBook': 'کتاب ولولئ',
    },
    'ku': {
      'author': 'Nivîskar',
      'editor': 'Edîtor',
      'bibliography': 'Agahiyên pirtûkê',
      'subjects': 'Mijar û hashtag',
      'readBook': 'Pirtûkê bixwîne',
    },
    'ku-sor': {
      'author': 'نووسەر',
      'editor': 'دەستکار',
      'bibliography': 'زانیاری کتێب',
      'subjects': 'بابەتەکان و هاشتاک',
      'readBook': 'خوێندنەوەی کتێب',
    },
  };

  String _label(String key) {
    final code = book.languageCode?.toLowerCase();

    return _localLabels[code]?[key] ??
        bibliographicLabel(key, book.languageCode);
  }

  String _displayLanguage() {
    switch (book.languageCode?.toLowerCase()) {
      case 'ar':
        return 'العربية';
      case 'ur':
        return 'اردو';
      case 'ps':
        return 'پښتو';
      case 'fa':
        return 'فارسی';
      case 'ku':
        return 'Kurdî';
      case 'ku-sor':
      case 'ckb':
        return 'کوردی';
      case 'en':
        return 'English';
      default:
        return book.language?.trim() ?? '';
    }
  }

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

    setState(() => _isAudioLoading = true);

    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );

      await _audioPlayer.play(BytesSource(bytes));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to play this audiobook.'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isAudioLoading = false);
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
    bool rtl = false,
    bool persian = false,
    String? languageCode,
    String? publicationPlace,
  }) {
    final family = persian
        ? persianFieldFontFamily()
        : bookFontFamily(book.languageCode);

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 116,
            child: Text(
              label,
              textAlign: rtl ? TextAlign.right : TextAlign.start,
              style: TextStyle(
                fontFamily: family,
                color: Theme.of(context).colorScheme.secondary,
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
                textDirection: persian || rtl
                    ? TextDirection.rtl
                    : TextDirection.ltr,
                textAlign: persian || rtl
                    ? TextAlign.right
                    : TextAlign.left,
                style: TextStyle(
                  fontFamily: family,
                  height: book.languageCode == 'ur'
                      ? 2.0
                      : book.languageCode == 'ps'
                          ? 1.8
                          : 1.5,
                  color: Theme.of(context).colorScheme.primary,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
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

  Widget _sectionTitle(
    BuildContext context,
    String value,
    String? family,
  ) {
    return Text(
      value,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontFamily: family,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _readingOptions(BuildContext context) {
    final hasPdf = book.pdfSource != null;
    final hasAudio =
        book.audiobookAssetPath?.isNotEmpty == true;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed:
                    hasPdf ? () => _openPdf(context) : null,
                icon: const Icon(Icons.picture_as_pdf),
                label: const Text('PDF'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: hasAudio ? _toggleAudiobook : null,
                icon: _isAudioLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : Icon(
                        _playerState == PlayerState.playing
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                      ),
                label: const Text('Audiobook'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final code = book.languageCode?.toLowerCase();
    final direction = bookTextDirection(code);
    final rtl = direction == TextDirection.rtl;

    final family = bookFontFamily(code);
    final subjects = _subjectList();
    final summary = book.summaryText?.trim();

    final bookId = book.catalogId?.trim().isNotEmpty == true
        ? book.catalogId!.trim()
        : 'Not assigned';

    final lineHeight = code == 'ur'
        ? 2.0
        : code == 'ps'
            ? 1.8
            : 1.5;

    final baseTheme = Theme.of(context);
    final detailTheme = baseTheme.copyWith(
      textTheme: baseTheme.textTheme.apply(
        fontFamily: family,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Book details'),
      ),
      body: Theme(
        data: detailTheme,
        child: Directionality(
          textDirection: direction,
          child: DefaultTextStyle(
            style: TextStyle(
              fontFamily: family,
              height: lineHeight,
            ),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: SizedBox(
                      width: 140,
                      height: 188,
                      child: book.coverImagePath != null &&
                              book.coverImagePath!.isNotEmpty
                          ? Image.asset(
                              book.coverImagePath!,
                              fit: BoxFit.contain,
                              errorBuilder: (_, __, ___) =>
                                  _coverPlaceholder(),
                            )
                          : _coverPlaceholder(),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                
                // Compact administrative identifier.
                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    textDirection: TextDirection.ltr,
                    children: [
                      const Text(
                        'Book ID:',
                        textDirection: TextDirection.ltr,
                        style: TextStyle(
                          fontFamily: 'NotoSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF82796D),
                        ),
                      ),
                      const SizedBox(width: 5),
                      SelectableText(
                        bookId,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          fontFamily: 'NotoSans',
                          fontSize: 11,
                          fontWeight: FontWeight.w400,
                          color: Color(0xFF82796D),
                        ),
                      ),
                    ],
                  ),
                ),

                  ),
                ),

                const SizedBox(height: 14),

                Text(
                  bibliographicLabel('title', code),
                  style: detailTheme.textTheme.labelLarge,
                ),
                const SizedBox(height: 5),

                Text(
                  book.title,
                  textDirection: direction,
                  textAlign: rtl ? TextAlign.right : TextAlign.left,
                  style: detailTheme.textTheme.headlineSmall?.copyWith(
                    fontFamily: family,
                    height: lineHeight,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                if (book.persianTitle?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: 'عنوان فارسی',
                    value: book.persianTitle!,
                    rtl: true,
                    persian: true,
                  ),

                const SizedBox(height: 16),

                _sectionTitle(
                  context,
                  _label('bibliography'),
                  family,
                ),

                if (book.language?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('language', code),
                    value: _displayLanguage(),
                    languageCode: code,
                    rtl: rtl,
                  ),

                if (book.author?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: _label('author'),
                    value: book.author!,
                    rtl: rtl,
                  ),

                if (book.translator?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('translator', code),
                    value: book.translator!,
                    rtl: rtl,
                  ),

                if (book.editor?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: _label('editor'),
                    value: book.editor!,
                    rtl: rtl,
                  ),

                if (book.publicationPlace?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('place', code),
                    value: book.publicationPlace!,
                    publicationPlace: book.publicationPlace,
                    rtl: rtl,
                  ),

                if (book.publisher?.trim().isNotEmpty == true)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('publisher', code),
                    value: book.publisher!,
                    rtl: rtl,
                  ),

                if (book.publicationYear != null)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('year', code),
                    value: '${book.publicationYear}',
                  ),

                if (book.pageCount != null)
                  _linkedRow(
                    context,
                    label: bibliographicLabel('pages', code),
                    value: '${book.pageCount}',
                  ),

                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _sectionTitle(
                    context,
                    _label('subjects'),
                    family,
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
                        label: Text(
                          tag,
                          textDirection: direction,
                          style: TextStyle(
                            fontFamily: family,
                          ),
                        ),
                        onPressed: () =>
                            _openSearch(context, subject),
                      );
                    }).toList(),
                  ),
                ],

                if (summary != null && summary.isNotEmpty) ...[
                  const SizedBox(height: 22),
                  _sectionTitle(
                    context,
                    bibliographicLabel('summary', code),
                    family,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    summary,
                    textDirection: direction,
                    textAlign: rtl
                        ? TextAlign.right
                        : TextAlign.left,
                    style: detailTheme.textTheme.bodyLarge?.copyWith(
                      fontFamily: family,
                      height: lineHeight,
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                _sectionTitle(
                  context,
                  _label('readBook'),
                  family,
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
    child: const Icon(
      Icons.menu_book_rounded,
      size: 54,
      color: Color(0xFF17324D),
    ),
  );
}
