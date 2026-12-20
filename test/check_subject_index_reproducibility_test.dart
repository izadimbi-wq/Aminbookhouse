import 'package:flutter_test/flutter_test.dart';
import '../scripts/generate_subject_index.dart' as generator;

void main() {
  test('the checked-in subject index matches a fresh generation', () async {
    await generator.main(const ['--check']);
  });
}
