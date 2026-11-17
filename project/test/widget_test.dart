import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thakkirni/core/theme/thakkirni_theme.dart';

void main() {
  testWidgets('Arabic Thakkirni identity renders with the approved theme', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThakkirniTheme.light,
        home: const Scaffold(body: Text('ذَكِّرْنِي')),
      ),
    );
    expect(find.text('ذَكِّرْنِي'), findsOneWidget);
    expect(ThakkirniTheme.light.useMaterial3, isTrue);
    expect(AppColors.navy, const Color(0xFF0B1F3B));
    expect(AppColors.gold, const Color(0xFFD4AF37));
    expect(AppColors.ivory, const Color(0xFFF8F4E8));
  });
}
