import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/utils/cover_asset_path.dart';

void main() {
  test('maps attachment covers to collision-safe transparent PNG paths', () {
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/ur0067.jpeg'),
      'assets/Attachments/COVER/processed/UR0067__jpeg.png',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/cover_763.png'),
      'assets/Attachments/COVER/processed/COVER_763__png.png',
    );
  });

  test('normalizes legacy and lowercase BookID paths', () {
    expect(normalizedCoverSourcePath('assets/Attachments/COVER/AR0001..jpeg'), 'assets/Attachments/COVER/AR0001.jpeg');
    expect(normalizedCoverSourcePath('assets/Attachments/COVER/ar0043..jpeg'), 'assets/Attachments/COVER/AR0043.jpeg');
    expect(normalizedCoverSourcePath('assets/Attachments/COVER/cover_591.png'), 'assets/Attachments/COVER/AR0047.png');
    expect(processedCoverAssetPath('assets/Attachments/COVER/cover_591.png'), 'assets/Attachments/COVER/processed/AR0047__png.png');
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
