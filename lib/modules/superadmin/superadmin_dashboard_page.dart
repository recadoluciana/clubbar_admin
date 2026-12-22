import 'package:flutter/material.dart';

import '../../core/repositories/superadmin_repository.dart';
import '../../core/services/storage_service.dart';
import '../../core/widgets/clubbar_app_bar.dart';
import '../../core/widgets/api_status_indicator.dart';
import '../../core/widgets/clubbar_page_header.dart';

import '../auth/login_page.dart';
import '../leads/pages/leadparceiro_list_page.dart';
import '../financeiro/financeiro_admin_page.dart';
import '../financeiro/taxa_padrao_admin_page.dart';
import 'admin_modules_pages.dart';
import '../estilos_musicais/estilo_musical_admin_page.dart';
import '../contratos/contrato_padrao_page.dart';
import '../manuais/manuais_page.dart';
import '../manuais/manual_backup_actions.dart';
import '../categorias/categoria_padrao_admin_page.dart';
import '../cora/cora_atendimentos_admin_page.dart';
import '../cora/cora_duvidas_admin_page.dart';
import '../politicas/politica_compra_admin_page.dart';
import '../ingressos/catalogo_ingressos_admin_page.dart';
import 'controle_usuarios_admin_page.dart';

class SuperAdminDashboardPage extends StatefulWidget {
  const SuperAdminDashboardPage({super.key});

  @override
  State<SuperAdminDashboardPage> createState() =>
      _SuperAdminDashboardPageState();
}

class _SuperAdminDashboardPageState extends State<SuperAdminDashboardPage> {
  final SuperAdminRepository _repo = SuperAdminRepository();

  bool _carregando = true;

  Map<String, dynamic> _dados = {};

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  void _abrirLeads() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LeadParceiroListPage()));
  }

  void _abrirFinanceiro() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const FinanceiroAdminPage()));

  void _abrirTaxasPadrao() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const TaxaPadraoAdminPage()));

  void _abrirParceiros() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ParceirosAdminPage()));

  void _abrirControleUsuarios() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ControleUsuariosAdminPage()));

  void _abrirVendasHoje() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const VendasHojeAdminPage()));

  void _abrirEstilosMusicais() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const EstiloMusicalAdminPage()));

  void _abrirCategoriasPadrao() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const CategoriaPadraoAdminPage()));

  void _abrirCatalogoIngressos() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const CatalogoIngressosAdminPage()));

  void _abrirDuvidasCora() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const CoraDuvidasAdminPage()));

  void _abrirAtendimentosCora() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const CoraAtendimentosAdminPage()));

  void _abrirPoliticaCompra() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const PoliticaCompraAdminPage()));

  void _abrirContratoPadrao() => Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => const ContratoPadraoPage()));

  Future<void> _inicializar() async {
    await _carregarDashboard();
  }

  Future<void> _carregarDashboard() async {
    if (mounted) {
      setState(() {
        _carregando = true;
      });
    }

    try {
      final result = await _repo.dashboard();

      if (!mounted) return;

      setState(() {
        _dados = result;
      });
    } catch (e) {
      if (!mounted) return;

      _mostrarMensagem(
        'Não foi possível carregar o painel administrativo.',
        erro: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _carregando = false;
        });
      }
    }
  }

  void _mostrarMensagem(String mensagem, {bool erro = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            mensagem,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          backgroundColor: erro ? Colors.red.shade700 : Colors.green.shade700,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
  }

  Future<void> _atualizar() async {
    await _carregarDashboard();

    if (!mounted) return;

    _mostrarMensagem('Painel atualizado com sucesso.');
  }

  Future<void> _sair() async {
    final sair = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text(
            'Encerrar sessão',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
          content: const Text('Deseja realmente sair do Clubbar Admin?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context, true);
              },
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Sair'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ],
        );
      },
    );

    if (sair != true) return;

    await StorageService.clearToken();

    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (_) => false,
    );
  }

  int _valorInteiro(String chave) {
    final valor = _dados[chave];

    if (valor is num) return valor.toInt();

    return int.tryParse(valor?.toString() ?? '') ?? 0;
  }

  int _totalParceiros() {
    final cadastrados = _valorInteiro('parceiros_cadastrados');
    return cadastrados > 0 ? cadastrados : _valorInteiro('organizacoes');
  }

  double _valorFaturamentoHoje() {
    final valor = _dados['faturamento_total'];

    if (valor == null) return 0;

    if (valor is num) {
      return valor.toDouble();
    }

    return double.tryParse(valor.toString().replaceAll(',', '.')) ?? 0;
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Widget _cardIndicador({
    required String titulo,
    required String valor,
    required IconData icone,
    VoidCallback? onTap,
  }) {
    final corIcone = switch (icone) {
      Icons.handshake_rounded => Colors.blue,
      Icons.business_rounded => Colors.deepPurple,
      Icons.storefront_rounded => Colors.deepOrange,
      Icons.manage_accounts_rounded => Colors.teal,
      Icons.point_of_sale_rounded => Colors.green,
      Icons.account_balance_wallet_rounded => Colors.blue.shade700,
      Icons.percent_rounded => Colors.orange.shade800,
      Icons.forum_rounded => Colors.lightBlue.shade700,
      Icons.music_note_rounded => Colors.purple.shade600,
      Icons.category_rounded => Colors.amber.shade800,
      Icons.quiz_outlined => Colors.pink.shade600,
      Icons.description_rounded => Colors.brown.shade600,
      _ => Colors.indigo.shade600,
    };
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 82,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: corIcone.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icone, size: 25, color: corIcone),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      valor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade700,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: Colors.black45,
              ),
            ],
          ),
        ),
      ),
    );
  }

  int _totalStatusEstabelecimento(String status) {
    final valores = _dados['lead_estabelecimentos_por_status'];
    if (valores is! Map) return 0;
    final valor = valores[status];
    return valor is num ? valor.toInt() : int.tryParse('$valor') ?? 0;
  }

  Widget _badgeStatusEstabelecimento(String status, String nome, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cor.withValues(alpha: 0.3)),
      ),
      child: Text(
        '${_totalStatusEstabelecimento(status)} $nome',
        style: TextStyle(
          color: cor,
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _cardLeads() {
    Widget linha({
      required String titulo,
      required int total,
      IconData? icone,
      VoidCallback? onTap,
    }) {
      final conteudo = Row(
        children: [
          if (icone != null) ...[
            Icon(icone, color: Colors.blue.shade700, size: 22),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Text(
              '$titulo  $total',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: Colors.black87,
              ),
            ),
          ),
          if (onTap != null)
            Icon(Icons.chevron_right_rounded, color: Colors.grey.shade600),
        ],
      );

      return onTap == null
          ? conteudo
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: conteudo,
              ),
            );
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: Colors.black12,
      child: InkWell(
        onTap: _abrirLeads,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    linha(
                      titulo: 'Lead',
                      total: _valorInteiro('total_leads'),
                      icone: Icons.handshake_rounded,
                      onTap: _abrirLeads,
                    ),
                    const Divider(height: 18),
                    linha(
                      titulo: 'Estabelecimentos',
                      total: _valorInteiro('total_lead_estabelecimentos'),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _badgeStatusEstabelecimento(
                          'NOVO',
                          'interessado',
                          Colors.red.shade700,
                        ),
                        _badgeStatusEstabelecimento(
                          'ACEITOU_PARCERIA',
                          'assinaram pré-contrato',
                          Colors.teal.shade700,
                        ),
                        _badgeStatusEstabelecimento(
                          'CONVERTIDO',
                          'aceitos como parceiro',
                          Colors.green.shade700,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dashboard() {
    return LayoutBuilder(
      builder: (context, constraints) {
        Widget grade(List<Widget> itens) => Column(
          children: [
            for (int indice = 0; indice < itens.length; indice++) ...[
              itens[indice],
              if (indice < itens.length - 1) const SizedBox(height: 10),
            ],
          ],
        );
        Widget titulo(String texto) => Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 4),
          child: Text(
            texto,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
          ),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            titulo('Interessados na plataforma'),
            grade([_cardLeads()]),
            const SizedBox(height: 18),
            titulo('Cadastrados na plataforma'),
            grade([
              _cardIndicador(
                titulo: 'Empresas Parceiras',
                valor: '${_totalParceiros()}',
                icone: Icons.business_rounded,
                onTap: _abrirParceiros,
              ),
              _cardIndicador(
                titulo: 'Controle de usuários',
                valor: '${_valorInteiro('usuarios')} acessos cadastrados',
                icone: Icons.manage_accounts_rounded,
                onTap: _abrirControleUsuarios,
              ),
            ]),
            const SizedBox(height: 18),
            titulo('Vendas Clubbar'),
            grade([
              _cardIndicador(
                titulo: 'Vendas e faturamento',
                valor:
                    '${_dados['vendas_hoje'] ?? 0} vendas  •  '
                    '${_formatarMoeda(_valorFaturamentoHoje())}',
                icone: Icons.point_of_sale_rounded,
                onTap: _abrirVendasHoje,
              ),
            ]),
            const SizedBox(height: 18),
            titulo('Gestão financeira'),
            grade([
              _cardIndicador(
                titulo: 'Extrato de transações Asaas',
                valor: 'Conta Clubbar',
                icone: Icons.account_balance_wallet_rounded,
                onTap: _abrirFinanceiro,
              ),
              _cardIndicador(
                titulo: 'Taxas padrão',
                valor: 'Versões e regras de cobrança',
                icone: Icons.percent_rounded,
                onTap: _abrirTaxasPadrao,
              ),
            ]),
            const SizedBox(height: 18),
            titulo('Atendimento aos clientes'),
            grade([
              _cardIndicador(
                titulo: 'Cora responde',
                valor: 'Mensagens dos clientes',
                icone: Icons.forum_rounded,
                onTap: _abrirAtendimentosCora,
              ),
            ]),
            const SizedBox(height: 18),
            titulo('Cadastros gerais'),
            grade([
              _cardIndicador(
                titulo: 'Estilos musicais',
                valor: 'Catálogo geral do Clubbar',
                icone: Icons.music_note_rounded,
                onTap: _abrirEstilosMusicais,
              ),
              _cardIndicador(
                titulo: 'Categorias de produtos',
                valor: 'Catálogo geral do Clubbar',
                icone: Icons.category_rounded,
                onTap: _abrirCategoriasPadrao,
              ),
              _cardIndicador(
                titulo: 'Modalidades e benefícios',
                valor: 'Catálogo geral de ingressos',
                icone: Icons.confirmation_number_outlined,
                onTap: _abrirCatalogoIngressos,
              ),
              _cardIndicador(
                titulo: 'Dúvidas frequentes da Cora',
                valor: 'Perguntas e respostas',
                icone: Icons.quiz_outlined,
                onTap: _abrirDuvidasCora,
              ),
              _cardIndicador(
                titulo: 'Pré-contrato padrão',
                valor: 'Versões e condições comerciais',
                icone: Icons.description_rounded,
                onTap: _abrirContratoPadrao,
              ),
              _cardIndicador(
                titulo: 'Políticas de compra e privacidade',
                valor: 'Versões gerais para clientes',
                icone: Icons.policy_rounded,
                onTap: _abrirPoliticaCompra,
              ),
            ]),
            const SizedBox(height: 18),
            titulo('Guias do ecossistema'),
            grade([
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
                      leading: const Icon(
                        Icons.menu_book_rounded,
                        color: Color(0xFF162D46),
                        size: 32,
                      ),
                      title: const Text(
                        'Roteiro de Implantação e Manual do Parceiro',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                      subtitle: const Text('Negociação e Venda • Guias e PDFs'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ManuaisPage()),
                      ),
                    ),
                    const ManualBackupActions(),
                  ],
                ),
              ),
            ]),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),

      appBar: ClubbarAppBar(
        mostrarSair: true,
        onSair: _sair,
        actions: [const ApiStatusIndicator(versao: '1.0.1')],
      ),

      body: SafeArea(
        child: Column(
          children: [
            ClubbarPageHeader(
              titulo: 'Painel administrativo',
              subtitulo: '',
              icone: Icons.dashboard_rounded,
              mostrarDataHora: true,
              compactarDadosSessao: true,
              trailing: IconButton(
                tooltip: 'Atualizar painel',
                onPressed: _carregando ? null : _atualizar,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),

            Expanded(
              child: _carregando
                  ? const Center(child: CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _atualizar,
                      child: SingleChildScrollView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1100),
                            child: _dashboard(),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
