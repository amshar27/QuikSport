import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:quiksport/theme/app_theme.dart';

void main() {
  testWidgets('App theme builds without crashing', (WidgetTester tester) async {
    // We can't run the real QuikSportApp here because main() loads .env
    // and initialises Supabase — both require runtime configuration that
    // is not present in a unit test environment. This smoke test simply
    // verifies that the Court Side theme assembles cleanly into a MaterialApp.
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        home: const Scaffold(body: Center(child: Text('QuikSport'))),
      ),
    );
    expect(find.text('QuikSport'), findsOneWidget);
  });
}
