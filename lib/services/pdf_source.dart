
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:pdfx/pdfx.dart';

/// Abstraction for where a book's PDF is stored.
abstract class PdfSource {
  const PdfSource();

  Future<PdfDocument> open();
}

/// Opens a PDF bundled inside the application package.
/// Resolves filename case differences without changing stored paths.
class AssetPdfSource extends PdfSource {
  const AssetPdfSource(this.assetPath);

  final String assetPath;

  String _normalize(String value) {
    return value
        .replaceAll('\\', '/')
        .replaceFirst(RegExp(r'^\./'), '')
        .toLowerCase();
  }

  Future<ByteData> _loadAssetData() async {
    final requestedPath = assetPath.trim();

    if (requestedPath.isEmpty) {
      throw const FormatException('The PDF asset path is empty.');
    }

    try {
      return await rootBundle.load(requestedPath);
    } on FlutterError {
      final manifest =
          await AssetManifest.loadFromAssetBundle(rootBundle);

      final normalized = _normalize(requestedPath);

      String? actualPath;

      for (final candidate in manifest.listAssets()) {
        if (_normalize(candidate) == normalized) {
          actualPath = candidate;
          break;
        }
      }

      if (actualPath == null) {
        throw FlutterError(
          'PDF asset not found: $requestedPath. '
          'Check flutter.assets configuration.',
        );
      }

      return rootBundle.load(actualPath);
    }
  }

  @override
  Future<PdfDocument> open() async {
    final data = await _loadAssetData();

    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );

    if (bytes.length < 5 ||
        bytes[0] != 0x25 ||
        bytes[1] != 0x50 ||
        bytes[2] != 0x44 ||
        bytes[3] != 0x46 ||
        bytes[4] != 0x2D) {
      throw const FormatException(
        'The selected attachment is not a valid PDF file.',
      );
    }

    return PdfDocument.openData(bytes);
  }
}

/// Reserved for future server-backed delivery.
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
