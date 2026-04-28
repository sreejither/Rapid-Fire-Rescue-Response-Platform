import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vehicle_app/main.dart';

void main() {
  testWidgets('Vehicle App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const VehicleApp());

    // Verify that login screen or mission screen is shown (not loading)
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
