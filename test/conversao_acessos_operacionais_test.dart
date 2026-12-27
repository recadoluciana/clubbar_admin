import 'dart:convert';

import 'package:clubbar_gestao/modules/leads/models/leadparceiro.dart';
import 'package:clubbar_gestao/modules/leads/pages/leadparceiro_converter_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'conversão mostra a identificação e a senha inicial do Clubbar X',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      await initializeDateFormatting('pt_BR');
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(800, 1000);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final lead = LeadParceiro.fromJson({
        'leadparceiro_id': 7,
        'nmorganizacao': 'Empresa de teste',
        'email': 'gestora@example.com',
        'estabelecimentos': [
          {
            'leadestabelecimento_id': 3,
            'nmestabelecimento': 'Oh! Madalena',
            'tipo': 'BAR',
          },
        ],
      });

      final cliente = MockClient((request) async {
        final Object dados = switch ((request.method, request.url.path)) {
          ('GET', '/lead-estabelecimento-contratos/estabelecimento/3') => [
            {'status': 'ACEITO', 'vrtaxaprod': 2, 'vrtaxaing': 5},
          ],
          ('POST', '/parceiros/7/converter-em-parceiro') => {
            'superadmin': {
              'convite_enviado': true,
              'senha_inicial': 'teste-gestora',
            },
            'usuarios_operacionais': [
              {
                'nome': 'Cashier - Oh! Madalena',
                'identificacao': 'cashier-om-123',
                'senha_inicial': 'teste-caixa',
              },
            ],
          },
          _ => fail('Rota não simulada: ${request.url.path}'),
        };
        return http.Response(
          jsonEncode(dados),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      await http.runWithClient(() async {
        await tester.pumpWidget(
          MaterialApp(
            home: LeadParceiroConverterPage(
              lead: lead,
              estabelecimento: lead.estabelecimentos.single,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final converter = find.widgetWithText(
          ElevatedButton,
          'Converter estabelecimento em parceiro',
        );
        await tester.ensureVisible(converter);
        await tester.tap(converter);
        await tester.pumpAndSettle();

        expect(find.text('Acessos do Clubbar X'), findsOneWidget);
        final acesso = tester.widget<SelectableText>(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(SelectableText),
          ),
        );
        expect(acesso.data, contains('Identificação: cashier-om-123'));
        expect(acesso.data, contains('Senha inicial: teste-caixa'));
        await tester.tap(find.text('Concluído'));
        await tester.pumpAndSettle();
        expect(find.text('Acessos do Clubbar X'), findsNothing);
        await tester.pumpWidget(const SizedBox.shrink());
      }, () => cliente);
    },
  );
}
