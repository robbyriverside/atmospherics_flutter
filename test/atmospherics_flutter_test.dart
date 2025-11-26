import 'package:flutter_test/flutter_test.dart';
import 'package:atmospherics_flutter/atmospherics_flutter.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('RainPane constructs correctly', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RainPane(child: SizedBox())),
    );

    expect(find.byType(RainPane), findsOneWidget);
  });

  testWidgets('SmokeWidget constructs correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SmokeWidget()));

    expect(find.byType(SmokeWidget), findsOneWidget);
  });
}
