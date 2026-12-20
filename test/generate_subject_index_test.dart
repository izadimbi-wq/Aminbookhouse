import 'package:flutter_test/flutter_test.dart';
import '../scripts/generate_subject_index.dart' as generator;

void main() {
  test('generate the prebuilt subject index from the Windows snapshot', () async {
    await generator.main(const []);
  });
}
