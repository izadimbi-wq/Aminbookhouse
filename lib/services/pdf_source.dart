import 'package:pdfx/pdfx.dart';

/// Abstraction for where a book's PDF is stored.
/// The current release uses bundled assets; a remote implementation can be
/// added later without changing BookDetailScreen or PdfReaderScreen.
abstract class PdfSource {
  const PdfSource();

  Future<PdfDocument> open();
}

/// Opens a PDF bundled inside the application package.
class AssetPdfSource extends PdfSource {
  const AssetPdfSource(this.assetPath);

  final String assetPath;

  @override
  Future<PdfDocument> open() => PdfDocument.openAsset(assetPath);
}

/// Reserved for the future server-backed delivery implementation.
/// Network access is intentionally not enabled in the current release.
class RemotePdfSource extends PdfSource {
  const RemotePdfSource(this.resourceId);

  final String resourceId;

  @override
  Future<PdfDocument> open() => Future<PdfDocument>.error(
        UnsupportedError(
          'Remote PDF access is not enabled in this application version.',
        ),
      );
}
