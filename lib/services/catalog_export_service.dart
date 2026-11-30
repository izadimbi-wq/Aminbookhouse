import 'dart:typed_data';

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

    sheet.appendRow([
      TextCellValue('AMINBOOKHOUSE | BIBLIOGRAPHY SEARCH RESULTS')
    ]);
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
      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 0))
          .cellStyle = titleStyle;
      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 1))
          .cellStyle = metaStyle;
      sheet
          .cell(CellIndex.indexByColumnRow(
              columnIndex: column, rowIndex: 2))
          .cellStyle = headerStyle;
    }

    sheet.setRowHeight(0, 28);
    sheet.setRowHeight(1, 22);
    sheet.setRowHeight(2, 34);

    for (final book in books) {
      sheet.appendRow(_excelRow(book));
    }

    const widths = <double>[
      19, 38, 32, 32, 18, 25, 25, 22, 26, 22, 16, 13, 13, 48
    ];
    for (var column = 0; column < widths.length; column++) {
      sheet.setColumnWidth(column, widths[column]);
    }

    for (var row = 3; row < books.length + 3; row++) {
      sheet.setRowHeight(row, 34);
      for (var column = 0; column < widths.length; column++) {
        sheet
            .cell(CellIndex.indexByColumnRow(
                columnIndex: column, rowIndex: row))
            .cellStyle = bodyStyle;
      }
    }

    sheet.frozenRows = 3;
    if (books.isNotEmpty) {
      sheet.setAutoFilter(
        CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: 2),
        CellIndex.indexByColumnRow(
            columnIndex: widths.length - 1, rowIndex: books.length + 2),
      );
    }

    final bytes = excel.encode();
    if (bytes == null) {
      throw StateError('Could not create Excel workbook.');
    }

    await FileSaver.instance.saveAs(
      name: 'Aminbookhouse_Bibliography_Search_Results',
      bytes: Uint8List.fromList(bytes),
      fileExtension: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );
  }

  static Future<pw.Font> _loadFont(String fileName) async {
    final data = await rootBundle.load('assets/fonts/$fileName');
    return pw.Font.ttf(data);
  }

  static Future<Map<String, pw.Font>> _loadFonts() async {
    // These are the font files already declared in the app's assets/fonts folder.
    // Keep font loading explicit so a missing font reports a useful asset error.
    final base = await _loadFont('NotoSans-Regular.ttf');
    final bold = await _loadFont('NotoSans-Bold.ttf');

    final optionalFonts = <String, String>{
      'arabic': 'NotoSansArabic-Regular.ttf',
      'bengali': 'NotoSansBengali-Regular.ttf',
      'devanagari': 'NotoSansDevanagari-Regular.ttf',
      'gujarati': 'NotoSansGujarati-Regular.ttf',
      'gurmukhi': 'NotoSansGurmukhi-Regular.ttf',
      'hebrew': 'NotoSansHebrew-Regular.ttf',
      'thai': 'NotoSansThai-Regular.ttf',
    };

    final result = <String, pw.Font>{
      'base': base,
      'bold': bold,
    };

    for (final entry in optionalFonts.entries) {
      try {
        result[entry.key] = await _loadFont(entry.value);
      } catch (_) {
        // A missing optional script font must not prevent PDF export.
      }
    }
    return result;
  }

  static bool _isRtl(Book book) => const {
        'ar',
        'fa',
        'ur',
        'ps',
        'sd',
        'ug',
      }.contains((book.languageCode ?? '').toLowerCase());

  static List<MapEntry<String, String>> _metadata(Book book) {
    final fields = <MapEntry<String, String?>>[
      MapEntry('Language', _clean(book.language)),
      MapEntry('Author', _clean(book.author)),
      MapEntry('Translator', _clean(book.translator)),
      MapEntry('Editor', _clean(book.editor)),
      MapEntry('Publisher', _clean(book.publisher)),
      MapEntry('Publication place', _clean(book.publicationPlace)),
      MapEntry('Publication year', book.publicationYear?.toString()),
      MapEntry('Pages', book.pageCount?.toString()),
      MapEntry('Source page', book.sourcePage?.toString()),
      MapEntry('Book ID', _clean(book.catalogId)),
    ];

    return fields
        .where((entry) => entry.value != null && entry.value!.isNotEmpty)
        .map((entry) => MapEntry(entry.key, entry.value!))
        .toList();
  }

  static pw.TextStyle _textStyle({
    required pw.Font font,
    double size = 9,
    PdfColor? color,
  }) {
    return pw.TextStyle(
      font: font,
      fontSize: size,
      color: color,
    );
  }

  static pw.Widget _text(
    String value, {
    required pw.Font font,
    double size = 9,
    bool rtl = false,
    PdfColor? color,
  }) {
    return pw.Directionality(
      textDirection: rtl ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      child: pw.Text(
        value,
        textAlign: rtl ? pw.TextAlign.right : pw.TextAlign.left,
        style: _textStyle(font: font, size: size, color: color),
      ),
    );
  }

  static List<pw.Widget> _bookWidgets({
    required Book book,
    required int index,
    required Map<String, pw.Font> fonts,
  }) {
    final base = fonts['base']!;
    final bold = fonts['bold']!;
    final rtl = _isRtl(book);
    final widgets = <pw.Widget>[
      pw.SizedBox(height: 8),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Container(
            width: 23,
            height: 23,
            alignment: pw.Alignment.center,
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFF17324D),
              shape: pw.BoxShape.circle,
            ),
            child: pw.Text(
              '$index',
              style: pw.TextStyle(
                font: bold,
                fontSize: 9,
                color: PdfColors.white,
              ),
            ),
          ),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: _text(
              book.title,
              font: bold,
              size: 12,
              rtl: rtl,
              color: const PdfColor.fromInt(0xFF17324D),
            ),
          ),
        ],
      ),
      pw.SizedBox(height: 5),
    ];

    final originalTitle = _clean(book.originalTitle);
    if (originalTitle != null) {
      widgets.add(_text(
        'Original title: $originalTitle',
        font: base,
        size: 9,
      ));
      widgets.add(pw.SizedBox(height: 3));
    }

    final persianTitle = _clean(book.persianTitle);
    if (persianTitle != null) {
      widgets.add(_text(
        persianTitle,
        font: fonts['arabic'] ?? base,
        size: 9,
        rtl: true,
      ));
      widgets.add(pw.SizedBox(height: 4));
    }

    for (final field in _metadata(book)) {
      widgets.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(bottom: 3),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                field.key,
                style: _textStyle(
                  font: bold,
                  size: 8,
                  color: PdfColors.grey700,
                ),
              ),
              _text(
                field.value,
                font: rtl ? (fonts['arabic'] ?? base) : base,
                size: 8.5,
                rtl: rtl,
              ),
            ],
          ),
        ),
      );
    }

    final summary = _clean(book.summaryText);
    if (summary != null) {
      widgets.add(pw.SizedBox(height: 4));
      widgets.add(
        pw.Text(
          'Summary',
          style: _textStyle(
            font: bold,
            size: 8.5,
            color: PdfColors.grey700,
          ),
        ),
      );
      widgets.add(pw.SizedBox(height: 2));
      widgets.add(_text(
        summary,
        font: rtl ? (fonts['arabic'] ?? base) : base,
        size: 8.5,
        rtl: rtl,
      ));
    }

    widgets.add(pw.SizedBox(height: 8));
    widgets.add(
      pw.Divider(
        color: const PdfColor.fromInt(0xFFD9E0E7),
        thickness: 0.6,
      ),
    );
    return widgets;
  }

  static Future<Uint8List> _pdfBytes(List<Book> books) async {
    if (books.isEmpty) {
      throw StateError('There are no records to export.');
    }

    final fonts = await _loadFonts();
    final document = pw.Document();
    final fallbackFonts = fonts.entries
        .where((entry) => entry.key != 'base' && entry.key != 'bold')
        .map((entry) => entry.value)
        .toList();

    final theme = pw.ThemeData.withFont(
      base: fonts['base']!,
      bold: fonts['bold']!,
      fontFallback: fallbackFonts,
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(34, 38, 34, 38),
        theme: theme,
        // A larger safety limit avoids the package's small default page cap.
        maxPages: books.length * 20 + 100,
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 9),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(
                color: PdfColor.fromInt(0xFFC6A45A),
                width: 1.2,
              ),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'AMINBOOKHOUSE',
                style: pw.TextStyle(
                  font: fonts['bold'],
                  fontSize: 10,
                  color: const PdfColor.fromInt(0xFF17324D),
                ),
              ),
              pw.Text(
                'BIBLIOGRAPHY SEARCH RESULTS',
                style: _textStyle(
                  font: fonts['base']!,
                  size: 8,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.center,
          padding: const pw.EdgeInsets.only(top: 8),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(
              fontSize: 8,
              color: PdfColors.grey700,
            ),
          ),
        ),
        build: (context) {
          final content = <pw.Widget>[
            pw.SizedBox(height: 12),
            pw.Text(
              'Search report',
              style: pw.TextStyle(
                font: fonts['bold'],
                fontSize: 18,
                color: const PdfColor.fromInt(0xFF17324D),
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              'Total records: ${books.length}',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey700,
              ),
            ),
            pw.SizedBox(height: 10),
          ];

          for (var i = 0; i < books.length; i++) {
            content.addAll(_bookWidgets(
              book: books[i],
              index: i + 1,
              fonts: fonts,
            ));
          }
          return content;
        },
      ),
    );

    final bytes = await document.save();
    return Uint8List.fromList(bytes);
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
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
    );
  }
}
