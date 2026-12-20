
import '../services/pdf_source.dart';

/// One translated edition. Several editions can point to the same original work.
class Book {
  const Book({
    required this.id,
    required this.title,
    this.catalogId,
    this.originalTitle,
    this.persianTitle,
    this.language,
    this.languageCode,
    this.translator,
    this.author,
    this.editor,
    this.edition,
    this.printingNumber,
    this.series,
    this.volumeNumber,
    this.publisher,
    this.isbn,
    this.publicationPlace,
    this.publicationYear,
    this.pageCount,
    this.sourcePage,
    this.pdfSource,
    this.audiobookAssetPath,
    this.coverImagePath,
    this.summaryText,
    this.subjects,
    this.hashtags,
    this.subjectCategories,
    this.status,
  });

  /// Internal database identifier.
  final String id;

  /// Public catalog identifier, such as AR0001.
  final String? catalogId;

  final String title;
  final String? originalTitle;
  final String? persianTitle;
  final String? language;
  final String? languageCode;
  final String? translator;
  final String? author;
  final String? editor;
  final String? edition;
  final String? printingNumber;
  final String? series;
  final String? volumeNumber;
  final String? publisher;
  final String? isbn;
  final String? publicationPlace;
  final int? publicationYear;
  final int? pageCount;
  final int? sourcePage;
  final PdfSource? pdfSource;

  /// Local audiobook asset path.
  final String? audiobookAssetPath;

  /// Local cover asset path.
  final String? coverImagePath;

  /// User-editable summary.
  final String? summaryText;

  /// Bibliographic subjects.
  final String? subjects;

  /// Hashtags assigned to this edition.
  final String? hashtags;

  /// Dynamic subject categories separated by slash.
  final String? subjectCategories;

  /// Administrative record status synchronized from Windows.
  final String? status;
}
