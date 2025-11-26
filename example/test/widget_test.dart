import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:example/main.dart';

void main() {
  testWidgets('Demo app smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Verify that the tabs are present
    expect(find.text('Combined'), findsOneWidget);
    expect(find.text('Rain'), findsOneWidget);
    expect(find.text('Smoke'), findsOneWidget);

    // Verify initial state (Combined tab)
    expect(find.text('Atmospherics'), findsOneWidget);
  });
}
