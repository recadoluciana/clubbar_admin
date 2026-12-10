import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:clubbar_gestao/modules/leads/models/leadparceiro.dart';
import 'package:clubbar_gestao/modules/leads/pages/leadcontrato_retificacao_page.dart';
import 'package:clubbar_gestao/modules/leads/repositories/leadparceiro_repository.dart';

class RepositorioTeste extends LeadParceiroRepository {
  @override
  Future<List<Map<String, dynamic>>> listarContratos(int id) async => [
    {'status': 'ACEITO', 'tipoinstrumento': 'ORIGINAL', 'leadestabelecimentocontrato_id': 1,
      'nmrazaosocial': 'Exemplo', 'vrtaxaprod': 2, 'vrtaxaing': 10,
      'vranuidade': 690, 'vrmensalidade': 0, 'prazo_mensalidade_meses': 1,
      'prazo_taxa_produtos_meses': 1},
  ];
  @override
  Future<List<Map<String, dynamic>>> listarEstados() async => [];
}

void main() {
  testWidgets('retificação apresenta valores e prazos comerciais', (tester) async {
    final estabelecimento = LeadEstabelecimento.fromJson({
      'leadestabelecimento_id': 1, 'nmestabelecimento': 'Exemplo',
    });
    final lead = LeadParceiro.fromJson({'leadparceiro_id': 1});
    await tester.pumpWidget(MaterialApp(home: LeadContratoRetificacaoPage(
      lead: lead, estabelecimento: estabelecimento, repository: RepositorioTeste(),
    )));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    for (final texto in ['Anuidade (R\$)', 'Mensalidade (R\$)',
      'Prazo da anuidade (meses)', 'Prazo da mensalidade (meses)',
      'Prazo da taxa de produtos (meses)']) {
      await tester.ensureVisible(find.text(texto));
      await tester.pump();
      expect(find.text(texto), findsOneWidget);
    }
  });
}
