import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fitora/main.dart';

void main() {
  testWidgets('Unconfigured app explains setup and preserves navigation', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: FitoraApp()));
    expect(find.textContaining('Configure API_URL'), findsOneWidget);
    for (final label in ['Today', 'Wardrobe', 'Create', 'Discover', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
