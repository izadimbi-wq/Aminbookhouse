import 'package:aminbookhouse/app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('home screen displays the application title and sections',
      (WidgetTester tester) async {
    await tester.pumpWidget(const AminbookhouseApp());

    expect(find.text('Aminbookhouse'), findsOneWidget);
    expect(find.text('Digital Bibliography Library'), findsOneWidget);
    expect(find.text('Browse the catalog'), findsOneWidget);
    expect(find.text('Books'), findsOneWidget);
    expect(find.text('Articles'), findsOneWidget);
    expect(find.text('Languages'), findsOneWidget);
    expect(find.text('Countries'), findsOneWidget);
  });
}
