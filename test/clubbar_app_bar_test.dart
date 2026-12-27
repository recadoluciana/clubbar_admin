import 'package:clubbar_gestao/core/theme/app_theme.dart';
import 'package:clubbar_gestao/modules/auth/login_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('o login usa a logo Clubbar na barra superior amarela', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const LoginPage()),
    );

    final barra = find.byType(AppBar);
    final materialDaBarra = find
        .descendant(of: barra, matching: find.byType(Material))
        .first;
    expect(
      tester.widget<Material>(materialDaBarra).color,
      const Color(0xFFFFC107),
    );
    const imagem = AssetImage('assets/images/clubbar_admin_topbar.png');
    final logo = find.descendant(of: barra, matching: find.image(imagem));
    expect(logo, findsOneWidget);
    await tester.runAsync(() => precacheImage(imagem, tester.element(logo)));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: barra, matching: find.text('CLUBBAR')),
      findsNothing,
    );
    final fechar = find.byTooltip('Fechar aplicativo');
    expect(fechar.hitTestable(), findsOneWidget);
    expect(tester.getRect(logo).right, lessThan(tester.getRect(fechar).left));
  });
}
