import '../services/pdf_source.dart';

/// One translated edition. Several editions can point to the same original work.
class Book {
  const Book({
    required this.id,
    required this.title,
    this.originalTitle,
    this.persianTitle,
    this.language,
    this.languageCode,
    this.translator,
    this.publisher,
    this.publicationPlace,
    this.publicationYear,
    this.pageCount,
    this.sourcePage,
    this.pdfSource,
  });

  final String id;
  final String title;
  final String? originalTitle;
  final String? persianTitle;
  final String? language;
  final String? languageCode;
  final String? translator;
  final String? publisher;
  final String? publicationPlace;
  final int? publicationYear;
  final int? pageCount;
  final int? sourcePage;
  final PdfSource? pdfSource;
}
