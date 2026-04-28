import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:station_dashboard_app/main.dart';

void main() {
  testWidgets('Station Dashboard App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const StationDashboardApp());

    // Verify that login screen or dashboard is shown (not loading)
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
