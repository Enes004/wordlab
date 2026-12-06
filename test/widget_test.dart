import 'package:flutter_test/flutter_test.dart';
import 'package:lexistep/main.dart';

void main() {
  testWidgets('LexiStep opens on the welcome screen', (tester) async {
    await tester.pumpWidget(const LexiStepApp());

    expect(find.text('LexiStep'), findsOneWidget);
    expect(
      find.text('Learn English vocabulary with Turkish translations.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
