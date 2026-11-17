import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/features/tasbih/presentation/tasbih_screen.dart';

void main() {
  testWidgets('tap on the misbaha increments the counter', (tester) async {
    var count = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InteractiveTasbihBeads(
          count: 0,
          target: 33,
          countLabel: '٠',
          onCount: () => count++,
        ),
      ),
    ));

    await tester.tap(find.byType(InteractiveTasbihBeads));
    await tester.pump();

    expect(count, 1);
  });

  testWidgets('dragging across the next bead increments the counter', (tester) async {
    var count = 0;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: InteractiveTasbihBeads(
          count: 0,
          target: 33,
          countLabel: '٠',
          onCount: () => count++,
        ),
      ),
    ));

    final topLeft = tester.getTopLeft(find.byType(InteractiveTasbihBeads));
    await tester.dragFrom(topLeft + const Offset(160, 41), topLeft + const Offset(185, 43));
    await tester.pump();

    expect(count, greaterThan(0));
  });
}
