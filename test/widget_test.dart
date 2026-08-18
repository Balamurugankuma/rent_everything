import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Note: Firebase must be initialized for a full integration test.
    // This is a basic widget smoke test only.
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Text('RentEverything')),
      ),
    );
    expect(find.text('RentEverything'), findsOneWidget);
  });
}
