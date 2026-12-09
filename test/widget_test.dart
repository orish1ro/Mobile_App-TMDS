import 'package:flutter_test/flutter_test.dart';

import 'package:tmds_app/app.dart';

void main() {
  testWidgets('Login screen renders welcome hero and Sign In button', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TmdsApp());

    expect(find.text('Detail\nthe day.'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
