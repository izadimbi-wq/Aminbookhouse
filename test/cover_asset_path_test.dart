import 'package:flutter_test/flutter_test.dart';
import 'package:aminbookhouse/utils/cover_asset_path.dart';

void main() {
  test('uses the language-specific Excel path without guessing', () {
    expect(
      normalizedCoverSourcePath('assets/Attachments/COVER/SQ/SQ0001.png'),
      'assets/Attachments/COVER/SQ/SQ0001.png',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/SQ/SQ0001.png'),
      'assets/Attachments/COVER/SQ/SQ0001.png',
    );
  });

  test('keeps old root-level cover paths working', () {
    expect(
      normalizedCoverSourcePath('assets/Attachments/COVER/UR0001.png'),
      'assets/Attachments/COVER/UR0001.png',
    );
    expect(
      processedCoverAssetPath('assets/Attachments/COVER/UR0001.jpeg'),
      'assets/Attachments/COVER/processed/UR0001__jpeg.png',
    );
  });

  test('normalizes lowercase language folder and BookID', () {
    expect(
      normalizedCoverSourcePath('assets/Attachments/COVER/sq/sq0001.png'),
      'assets/Attachments/COVER/SQ/SQ0001.png',
    );
  });

  test('retains the old legacy filename map in root folder', () {
    expect(
      normalizedCoverSourcePath('assets/Attachments/COVER/cover_591.png'),
      'assets/Attachments/COVER/AR0047.png',
    );
  });
}
