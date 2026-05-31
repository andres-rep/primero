// Basic smoke test for the App Polla root widget.
//
// This test verifies that the splash screen renders correctly
// during app initialization.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app_polla/main.dart';

void main() {
  testWidgets('AppPollaRoot shows splash screen on startup',
      (WidgetTester tester) async {
    // Build the root widget — it should show the splash screen
    // while initialization is in progress.
    await tester.pumpWidget(const AppPollaRoot());

    // Verify the splash screen is displayed with app name and loading indicator.
    expect(find.text('App Polla'), findsOneWidget);
    expect(find.text('Inicializando...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byIcon(Icons.sports_soccer), findsOneWidget);
  });
}
