import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jifunzebiblia/screens/tenzi_screen.dart';

void main() {
  testWidgets('Tenzi za Rohoni screen displays its search interface', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: TenziScreen()));

    expect(find.text('Tenzi za Rohoni'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byIcon(Icons.search_rounded), findsOneWidget);
  });
}
