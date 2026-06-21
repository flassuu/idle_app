import 'package:flutter_test/flutter_test.dart';

import 'package:idle_app/main.dart';

void main() {
  testWidgets('App launches smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const IDLEApp());
    expect(find.text('IDLE'), findsOneWidget);
  });
}
