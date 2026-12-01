import 'package:flutter_test/flutter_test.dart';

import 'package:owdio/main.dart' as app;

void main() {
  testWidgets('main launches the app', (tester) async {
    app.main();
    expect(find.text('Flutter Demo Home Page'), findsOneWidget);
  });
}
