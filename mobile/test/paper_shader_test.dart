import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fitora/design/paper_shader.dart';

void main() {
  testWidgets('unsupported shader preserves interactive canvas fallback', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: PaperShader(
          color: Colors.black,
          loader: () async => throw UnsupportedError('renderer'),
          fallback: TextButton(
            onPressed: () => taps++,
            child: const Text('Fallback'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Fallback'));
    expect(taps, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shader completion after disposal does not mutate widget state', (
    tester,
  ) async {
    final pending = Completer<ui.FragmentProgram?>();
    await tester.pumpWidget(
      MaterialApp(
        home: PaperShader(
          color: Colors.black,
          loader: () => pending.future,
          fallback: const SizedBox(),
        ),
      ),
    );
    await tester.pumpWidget(const SizedBox());
    pending.complete(null);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
