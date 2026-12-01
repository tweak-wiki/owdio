import 'package:flutter_test/flutter_test.dart';

import 'package:owdio/main.dart' as app;

void main() {
  testWidgets('main launches the meter screen', (tester) async {
    app.main();
    await tester.pump();

    expect(find.text('owdio'), findsOneWidget);
    expect(find.text('UNCALIBRATED'), findsOneWidget);
    expect(
      find.text('Indicative sound levels. Not IEC 61672 compliant.'),
      findsOneWidget,
    );
    // Fresh pipeline: silence renders as em dashes until frames arrive.
    expect(find.text('—'), findsNWidgets(4));
  });
}
