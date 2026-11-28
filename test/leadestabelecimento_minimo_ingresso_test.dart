import 'dart:convert';

import 'package:clubbar_gestao/modules/leads/models/leadparceiro.dart';
import 'package:clubbar_gestao/modules/leads/pages/leadestabelecimento_form_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('carrega e salva o mínimo por ingresso em reais', (tester) async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 2600);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final lead = LeadParceiro.fromJson({
      'leadparceiro_id': 7,
      'email': 'teste@example.com',
      'telefone': '11999999999',
      'estabelecimentos': [
        {
          'leadestabelecimento_id': 3,
          'nmestabelecimento': 'Loja de teste',
          'tipo': 'BAR',
          'cpfcnpj': '00000000000',
          'estado_id': 1,
          'cidade_id': 1,
          'cep': '01001000',
          'endereco': 'Rua do teste',
          'numero': '1',
          'bairro': 'Centro',
          'vrtaxaminimaingresso': 2.99,
        },
      ],
    });
    Map<String, dynamic>? dadosSalvos;
    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          MaterialApp(
            home: LeadEstabelecimentoFormPage(
              lead: lead,
              estabelecimento: lead.estabelecimentos.single,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final campo = find.widgetWithText(
          TextFormField,
          'Valor mínimo por ingresso (R\$)',
        );
        expect(tester.widget<TextFormField>(campo).controller!.text, '2,99');
        await tester.enterText(campo, '125,49');
        await tester.tap(find.text('Salvar dados contratuais'));
        await tester.pumpAndSettle();
        expect(dadosSalvos?['vrtaxaminimaingresso'], '125.49');
      },
      () => MockClient((request) async {
        if (request.url.path == '/localidades/estados') {
          return http.Response('[{"estado_id":1,"sgestado":"SP"}]', 200);
        }
        if (request.url.path == '/localidades/estados/1/cidades') {
          return http.Response('[{"cidade_id":1,"nmcidade":"Teste"}]', 200);
        }
        if (request.method == 'PUT' &&
            request.url.path == '/parceiros/7/estabelecimentos/3') {
          dadosSalvos = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response('{}', 200);
        }
        return http.Response('', 404);
      }),
    );
  });
}
