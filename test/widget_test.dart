import 'package:flutter_test/flutter_test.dart';
import 'package:nepalichristiansongs/main.dart';

void main() {
  testWidgets('welcome screen shows the app name', (tester) async {
    await tester.pumpWidget(const NcsApp());
    expect(find.text('Nepali Christian Songs'), findsOneWidget);
    expect(find.text('The app pipeline works'), findsOneWidget);
  });
}
