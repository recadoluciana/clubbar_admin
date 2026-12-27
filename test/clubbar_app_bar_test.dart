import 'package:clubbar_gestao/core/theme/app_theme.dart';
import 'package:clubbar_gestao/modules/auth/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a barra superior do login usa o amarelo de ponta a ponta', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const LoginPage()),
    );

    final materialDaBarra = find
        .descendant(of: find.byType(AppBar), matching: find.byType(Material))
        .first;
    expect(tester.widget<Material>(materialDaBarra).color, const Color(0xFFFFC107));
    expect(find.byTooltip('Fechar aplicativo'), findsOneWidget);
  });
}
