import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/utils/cover_asset_path.dart';

void main() {
  test('preserves Excel cover paths inside language folders', () {
    const path = 'assets/Attachments/COVER/UR/UR0067.png';
    expect(normalizedCoverSourcePath(path), path);
    expect(processedCoverAssetPath(path), path);
  });

  test('maps confirmed legacy root-level cover filenames to language folders', () {
    expect(
      normalizedCoverSourcePath('assets/Attachments/COVER/cover_763.png'),
      'assets/Attachments/COVER/AR/AR0001.png',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/cover_591.png'),
      'assets/Attachments/COVER/AR/AR0047.png',
    );
  });

  test('does not invent derivatives or rewrite unrecognized Excel paths', () {
    const legacyJpeg = 'assets/Attachments/COVER/ur0067.jpeg';
    expect(normalizedCoverSourcePath(legacyJpeg), legacyJpeg);
    expect(processedCoverAssetPath(legacyJpeg), legacyJpeg);
  });

  test('leaves non-attachment and nested paths unchanged', () {
    expect(
      processedCoverAssetPath('assets/legacy/cover.png'),
      'assets/legacy/cover.png',
    );
    const nested = 'assets/Attachments/COVER/archive/cover.png';
    expect(processedCoverAssetPath(nested), nested);
  });
}
