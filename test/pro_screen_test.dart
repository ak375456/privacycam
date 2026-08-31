import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacycam/presentation/screens/pro_screen.dart';

void main() {
  testWidgets('paywall explains emoji access and open-source support', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ProScreen())),
    );
    await tester.pump();

    expect(find.text('Heart & flower emoji masks'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Support independent, open-source development'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Support independent, open-source development'),
      findsOneWidget,
    );
    expect(
      find.textContaining('helps keep PrivacyCam open source'),
      findsOneWidget,
    );
  });
}
