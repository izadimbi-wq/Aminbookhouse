import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/utils/cover_asset_path.dart';

void main() {
  test('maps attachment covers to collision-safe transparent WebP paths', () {
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/ur0067.jpeg'),
      'assets/Attachments/COVER/processed/ur0067__jpeg.webp',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/cover_763.png'),
      'assets/Attachments/COVER/processed/cover_763__png.webp',
    );
  });

  test('leaves non-attachment and nested cover paths unchanged', () {
    expect(
      processedCoverAssetPath('assets/legacy/cover.png'),
      'assets/legacy/cover.png',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/archive/cover.png'),
      'assets/Attachments/COVER/archive/cover.png',
    );
  });
}
