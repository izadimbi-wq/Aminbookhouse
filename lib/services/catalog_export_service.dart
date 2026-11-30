import 'package:excel_community/excel_community.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/book.dart';

/// Creates consistent, print-ready reports from the exact filtered result set.
/// Empty bibliographic values are omitted rather than replaced with invented data.
class CatalogExportService {
  static const _navy = '#17324D';

  static String? _clean(String? value) {
    final cleaned = value?.trim();
    return cleaned == null || cleaned.isEmpty ? null : cleaned;
  }

  static List<String> _headers() => const [
        'Book ID',
        'Title',
        'Original Title',
        'Persian Title',
        'Language',
        'Author',
        'Translator',
        'Editor',
        'Publisher',
        'Publication Place',
        'Publication Year',
        'Page Count',
        'Source Page',
        'Summary',
      ];

  static List<CellValue> _excelRow(Book b) => [
        TextCellValue(_clean(b.catalogId) ?? ''),
        TextCellValue(b.title),
        TextCellValue(_clean(b.originalTitle) ?? ''),
        TextCellValue(_clean(b.persianTitle) ?? ''),
        TextCellValue(_clean(b.language) ?? ''),
        TextCellValue(_clean(b.author) ?? ''),
        TextCellValue(_clean(b.translator) ?? ''),
        TextCellValue(_clean(b.editor) ?? ''),
        TextCellValue(_clean(b.publisher) ?? ''),
        TextCellValue(_clean(b.publicationPlace) ?? ''),
        b.publicationYear == null
            ? TextCellValue('')
            : IntCellValue(b.publicationYear!),
        b.pageCount == null ? TextCellValue('') : IntCellValue(b.pageCount!),
        b.sourcePage == null ? TextCellValue('') : IntCellValue(b.sourcePage!),
        TextCellValue(_clean(b.summaryText) ?? ''),
      ];

  static Future<void> saveExcel(List<Book> books) async {
    final excel = Excel.createExcel();
    excel.rename('Sheet1', 'Bibliography');
    final sheet = excel['Bibliography'];
    sheet.appendRow([TextCellValue('AMINBOOKHOUSE | BIBLIOGRAPHY SEARCH RESULTS')]);
    sheet.appendRow([TextCellValue('Records: ${books.length}')]);
    sheet.appendRow(_headers().map(TextCellValue.new).toList());

    final titleStyle = CellStyle(
      bold: true,
      fontSize: 15,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString(_navy),
      verticalAlign: VerticalAlign.Center,
    );
    final metaStyle = CellStyle(
      italic: true,
      fontColorHex: ExcelColor.fromHexString(_navy),
      backgroundColorHex: ExcelColor.fromHexString('#F2F5F8'),
      verticalAlign: VerticalAlign.Center,
    );
    final headerStyle = CellStyle(
      bold: true,
      fontColorHex: ExcelColor.fromHexString('#FFFFFF'),
      backgroundColorHex: ExcelColor.fromHexString(_navy),
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
      horizontalAlign: HorizontalAlign.Center,
    );
    final bodyStyle = CellStyle(
      textWrapping: TextWrapping.WrapText,
      verticalAlign: VerticalAlign.Center,
    );

    for (var column = 0; column < _headers().length; column++) {
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 0)).cellStyle = titleStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 1)).cellStyle = metaStyle;
      sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: 2)).cellStyle = headerStyle;
    }
    sheet.setRowHeight(0, 28);
    sheet.setRowHeight(1, 22);
    sheet.setRowHeight(2, 34);

    for (final book in books) {
      sheet.appendRow(_excelRow(book));
    }

    // Readable, purpose-sized columns instead of uniform narrow columns.
    const widths = <double>[19, 38, 32, 32, 18, 25, 25, 22, 26, 22, 16, 13, 13, 48];
    for (var column = 0; column < widths.length; column++) {
      sheet.setColumnWidth(column, widths[column]);
    }
    for (var row = 3; row < books.length + 3; row++) {
      sheet.setRowHeight(row, 34);
      for (var column = 0; column < widths.length; column++) {
        sheet.cell(CellIndex.indexByColumnRow(columnIndex: column, rowIndex: row)).cellStyle = bodyStyle;
      }
    }
    // Keep report metadata and column labels visible while scrolling.
    sheet.frozenRows = 3;
    sheet.setAutoFilter(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2),
      CellIndex.indexByColumnRow(columnIndex: widths.length - 1, rowIndex: books.length + 2),
    );

    final bytes = excel.encode();
    if (bytes == null) throw StateError('Could not create Excel workbook.');
    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Search_Results',
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  static Future<Map<String, pw.Font>> _loadFonts() async {
    Future<pw.Font> load(String name) async =>
        pw.Font.ttf(await rootBundle.load('assets/fonts/$name'));
    return {
      'base': await load('NotoSans-Regular.ttf'),
      'bold': await load('NotoSans-Bold.ttf'),
      'arabic': await load('NotoSansArabic-Regular.ttf'),
      'bengali': await load('NotoSansBengali-Regular.ttf'),
      'devanagari': await load('NotoSansDevanagari-Regular.ttf'),
      'gujarati': await load('NotoSansGujarati-Regular.ttf'),
      'gurmukhi': await load('NotoSansGurmukhi-Regular.ttf'),
      'hebrew': await load('NotoSansHebrew-Regular.ttf'),
      'thai': await load('NotoSansThai-Regular.ttf'),
    };
  }

  static bool _isRtl(Book b) =>
      const {'ar', 'fa', 'ur', 'ps', 'sd', 'ug'}.contains((b.languageCode ?? '').toLowerCase());

  static List<MapEntry<String, String>> _metadata(Book b) {
    final fields = <MapEntry<String, String?>>[
      MapEntry('Language', _clean(b.language)),
      MapEntry('Author', _clean(b.author)),
      MapEntry('Translator', _clean(b.translator)),
      MapEntry('Editor', _clean(b.editor)),
      MapEntry('Publisher', _clean(b.publisher)),
      MapEntry('Publication place', _clean(b.publicationPlace)),
      MapEntry('Publication year', b.publicationYear?.toString()),
      MapEntry('Pages', b.pageCount?.toString()),
      MapEntry('Source page', b.sourcePage?.toString()),
      MapEntry('Book ID', _clean(b.catalogId)),
    ];
    return fields
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .map((entry) => MapEntry(entry.key, entry.value!))
        .toList();
  }

  static Future<Uint8List> _pdfBytes(List<Book> books) async {
    final fonts = await _loadFonts();
    final doc = pw.Document();
    final fallback = fonts.entries
        .where((entry) => !{'base', 'bold'}.contains(entry.key))
        .map((entry) => entry.value)
        .toList();
    final theme = pw.ThemeData.withFont(
      base: fonts['base']!,
      bold: fonts['bold']!,
      fontFallback: fallback,
    );

    pw.Widget textBlock(
      String text, {
      double size = 9,
      bool bold = false,
      bool rtl = false,
      PdfColor? color,
    }) => pw.Directionality(
          textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Text(
            text,
            textAlign: rtl ? pw.TextAlign.right : pw.TextAlign.left,
            style: pw.TextStyle(
              font: bold ? fonts['bold'] : fonts['base'],
              fontSize: size,
              color: color,
            ),
          ),
        );

    doc.addPage(pw.MultiPage(
      // The catalog contains hundreds of records; the package default is 20 pages.
      // The same generated PDF bytes are used by both Save PDF and Print.
      maxPages: books.length * 5 + 100,
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(34, 38, 34, 38),
      theme: theme,
      header: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 9),
        decoration: const pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: PdfColor.fromInt(0xFFC6A45A), width: 1.2)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('AMINBOOKHOUSE', style: pw.TextStyle(font: fonts['bold'], fontSize: 10, color: PdfColor.fromInt(0xFF17324D))),
            pw.Text('BIBLIOGRAPHY SEARCH RESULTS', style: pw.TextStyle(font: fonts['base'], fontSize: 8, color: PdfColors.grey700)),
          ],
        ),
      ),
      footer: (context) => pw.Container(
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.only(top: 8),
        child: pw.Text(
          'Page ${context.pageNumber} of ${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
        ),
      ),
      build: (context) => [
        pw.SizedBox(height: 12),
        pw.Text('Search report', style: pw.TextStyle(font: fonts['bold'], fontSize: 18, color: PdfColor.fromInt(0xFF17324D))),
        pw.SizedBox(height: 3),
        pw.Text('Total records: ${books.length}', style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700)),
        pw.SizedBox(height: 14),
        ...books.asMap().entries.map((entry) {
          final index = entry.key + 1;
          final book = entry.value;
          final rtl = _isRtl(book);
          final children = <pw.Widget>[
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Container(
                  width: 24,
                  height: 24,
                  alignment: pw.Alignment.center,
                  decoration: const pw.BoxDecoration(color: PdfColor.fromInt(0xFF17324D), shape: pw.BoxShape.circle),
                  child: pw.Text('$index', style: pw.TextStyle(font: fonts['bold'], fontSize: 9, color: PdfColors.white)),
                ),
                pw.SizedBox(width: 9),
                pw.Expanded(child: textBlock(book.title, size: 12, bold: true, rtl: rtl, color: PdfColor.fromInt(0xFF17324D))),
              ],
            ),
            if (_clean(book.originalTitle) != null) ...[
              pw.SizedBox(height: 5),
              textBlock('Original title: ${_clean(book.originalTitle)!}', size: 9),
            ],
            if (_clean(book.persianTitle) != null) ...[
              pw.SizedBox(height: 4),
              textBlock(book.persianTitle!, size: 10, rtl: true),
            ],
            pw.SizedBox(height: 9),
            ..._metadata(book).map((field) => pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3),
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.SizedBox(width: 105, child: pw.Text(field.key, style: pw.TextStyle(font: fonts['bold'], fontSize: 8, color: PdfColors.grey700))),
                      pw.Expanded(child: textBlock(field.value, size: 8.5, rtl: rtl)),
                    ],
                  ),
                )),
            if (_clean(book.summaryText) != null) ...[
              pw.SizedBox(height: 5),
              pw.Text('Summary', style: pw.TextStyle(font: fonts['bold'], fontSize: 8.5, color: PdfColors.grey700)),
              pw.SizedBox(height: 2),
              textBlock(book.summaryText!, size: 8.5, rtl: rtl),
            ],
          ];
          return pw.Container(
            width: double.infinity,
            margin: const pw.EdgeInsets.only(bottom: 11),
            padding: const pw.EdgeInsets.all(11),
            decoration: pw.BoxDecoration(
              color: index.isEven ? const PdfColor.fromInt(0xFFF6F8FA) : PdfColors.white,
              border: pw.Border.all(color: const PdfColor.fromInt(0xFFD9E0E7), width: .6),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
            ),
            child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: children),
          );
        }),
      ],
    ));
    return doc.save();
  }

  static Future<void> savePdf(List<Book> books) async {
    final bytes = await _pdfBytes(books);
    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Search_Results',
      bytes: bytes,
      fileExtension: 'pdf',
      mimeType: MimeType.pdf,
    );
  }

  static Future<void> printResults(List<Book> books) async {
    final bytes = await _pdfBytes(books);
    await Printing.layoutPdf(onLayout: (_) async => bytes);
  }
}
