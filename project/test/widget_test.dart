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
    expect(AppColors.emerald, const Color(0xFF0D4A3E));
    expect(AppColors.gold, const Color(0xFFD4AF37));
    expect(AppColors.cream, const Color(0xFFFAF7F0));
  });
}
