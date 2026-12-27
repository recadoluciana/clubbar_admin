import 'package:flutter/material.dart';

import '../../../core/theme/clubbar_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/clubbar_app_bar.dart';
import '../../../core/widgets/clubbar_page_header.dart';
import '../models/leadparceiro.dart';
import '../repositories/leadparceiro_repository.dart';

class LeadParceiroConverterPage extends StatefulWidget {
  final LeadParceiro lead;
  final LeadEstabelecimento estabelecimento;
  const LeadParceiroConverterPage({
    super.key,
    required this.lead,
    required this.estabelecimento,
  });

  @override
  State<LeadParceiroConverterPage> createState() =>
      _LeadParceiroConverterPageState();
}

class _LeadParceiroConverterPageState extends State<LeadParceiroConverterPage> {
  final _formKey = GlobalKey<FormState>();
  final _repository = LeadParceiroRepository();
  late final TextEditingController _organizacao;
  late final TextEditingController _loja;
  late final TextEditingController _email;
  final _taxaProdutos = TextEditingController();
  final _taxaIngressos = TextEditingController();
  late String _tipoLoja;
  bool _convertendo = false;
  bool _carregandoContrato = true;
  Map<String, dynamic>? _contrato;
  String? _erroContrato;

  @override
  void initState() {
    super.initState();
    _organizacao = TextEditingController(
      text: widget.lead.nmorganizacao?.trim() ?? '',
    );
    _loja = TextEditingController(text: widget.estabelecimento.nome);
    _email = TextEditingController(text: widget.lead.email);
    _tipoLoja = widget.estabelecimento.tipo;
    _carregarContrato();
  }

  Future<void> _carregarContrato() async {
    try {
      final contratos = await _repository.listarContratos(
        widget.estabelecimento.id,
      );
      final aceitos = contratos.where((item) => item['status'] == 'ACEITO');
      final contrato = aceitos.isEmpty ? null : aceitos.first;
      if (!mounted) return;
      setState(() {
        _contrato = contrato;
        _carregandoContrato = false;
        if (contrato == null) _erroContrato = 'Pré-contrato aceito não encontrado.';
        if (contrato != null) {
          _taxaProdutos.text = _formatarTaxaContrato(contrato['vrtaxaprod']);
          _taxaIngressos.text = _formatarTaxaContrato(contrato['vrtaxaing']);
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _carregandoContrato = false;
        _erroContrato = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  String _formatarTaxaContrato(dynamic valor) =>
      (double.tryParse('$valor') ?? 0).toStringAsFixed(2).replaceAll('.', ',');

  String get _enderecoContrato {
    final c = _contrato ?? const <String, dynamic>{};
    final partes = <String>[
      [
        c['enderecocontratante'],
        c['numerocontratante'],
      ].where((item) => item?.toString().trim().isNotEmpty == true).join(', '),
      c['complementocontratante']?.toString() ?? '',
      c['bairrocontratante']?.toString() ?? '',
      ClubbarFormatters.cep(c['cepcontratante']?.toString()),
    ].where((item) => item.trim().isNotEmpty).toList();
    return partes.isEmpty ? 'Não informado' : partes.join(' • ');
  }

  @override
  void dispose() {
    _organizacao.dispose();
    _loja.dispose();
    _email.dispose();
    _taxaProdutos.dispose();
    _taxaIngressos.dispose();
    super.dispose();
  }

  double? _percentual(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  String? _obrigatorio(String? valor) =>
      valor == null || valor.trim().isEmpty ? 'Campo obrigatório' : null;

  Future<void> _converter() async {
    if (_contrato == null) {
      AppSnackBar.aviso(
        context,
        'Carregue um pré-contrato aceito antes de converter.',
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    final produtos = _percentual(_taxaProdutos);
    final ingressos = _percentual(_taxaIngressos);
    if (produtos == null ||
        produtos < 0 ||
        produtos > 100 ||
        ingressos == null ||
        ingressos < 0 ||
        ingressos > 100) {
      AppSnackBar.aviso(context, 'Informe taxas entre 0% e 100%.');
      return;
    }
    setState(() => _convertendo = true);
    try {
      final resultado = await _repository.converterEmParceiro(
        leadparceiroId: widget.lead.leadparceiroId,
        leadestabelecimentoId: widget.estabelecimento.id,
        tipoLoja: _tipoLoja,
        emailResponsavel: _email.text,
        taxaProdutos: produtos,
        taxaIngressos: ingressos,
      );
      if (!mounted) return;
      setState(() => _convertendo = false);
      final convite = resultado['superadmin']?['convite_enviado'] == true;
      final criouUsuario = resultado['superadmin']?['senha_inicial'] != null;
      AppSnackBar.sucesso(
        context,
        !criouUsuario
            ? 'Estabelecimento convertido e novo estabelecimento criado.'
            : convite
            ? 'Parceiro criado e convite enviado por e-mail.'
            : 'Parceiro criado. O convite não pôde ser enviado; informe a senha inicial ao responsável.',
      );
      final acessos = (resultado['usuarios_operacionais'] as List? ?? const [])
          .whereType<Map>()
          .where((usuario) => usuario['identificacao'] != null)
          .toList();
      if (acessos.isNotEmpty) {
        await _mostrarAcessosOperacionais(acessos);
      }
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        final mensagem = e
            .toString()
            .replaceFirst(RegExp(r'^Exception:\s*'), '')
            .trim();
        AppSnackBar.erro(context, mensagem);
      }
    } finally {
      if (mounted && _convertendo) setState(() => _convertendo = false);
    }
  }

  Future<void> _mostrarAcessosOperacionais(List<Map> acessos) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Acessos do Clubbar X'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Copie as senhas iniciais antes de fechar.'),
              for (final usuario in acessos)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: SelectableText(
                    '${usuario['nome']}\n'
                    'Identificação: ${usuario['identificacao']}\n'
                    'Senha inicial: ${usuario['senha_inicial']}',
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Concluído'),
          ),
        ],
      ),
    );
  }

  InputDecoration _decoracao(String label, IconData icon, {String? suffix}) =>
      InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixText: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClubbarColors.fundo,
      appBar: const ClubbarAppBar(mostrarVoltar: true),
      body: Column(
        children: [
          const ClubbarPageHeader(
            titulo: 'Converter estabelecimento em parceiro',
            subtitulo:
                'Criação do estabelecimento com documentação financeira pendente',
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _organizacao,
                            readOnly: true,
                            validator: _obrigatorio,
                            decoration: _decoracao(
                              'Nome da empresa',
                              Icons.business_rounded,
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _loja,
                            readOnly: true,
                            validator: _obrigatorio,
                            decoration: _decoracao(
                              'Nome do estabelecimento',
                              Icons.storefront_rounded,
                            ),
                          ),
                          const SizedBox(height: 14),
                          DropdownButtonFormField<String>(
                            initialValue: _tipoLoja,
                            decoration: _decoracao(
                              'Tipo do estabelecimento',
                              Icons.category_outlined,
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'BAR',
                                child: Text('Bar'),
                              ),
                              DropdownMenuItem(
                                value: 'CASA_NOTURNA',
                                child: Text('Casa noturna'),
                              ),
                              DropdownMenuItem(
                                value: 'PRODUTOR_EVENTOS',
                                child: Text('Produtor de eventos'),
                              ),
                              DropdownMenuItem(
                                value: 'CASA_EVENTOS',
                                child: Text('Casa de eventos'),
                              ),
                              DropdownMenuItem(
                                value: 'RESTAURANTE',
                                child: Text('Restaurante'),
                              ),
                              DropdownMenuItem(
                                value: 'CONVENIENCIA',
                                child: Text('Conveniência'),
                              ),
                              DropdownMenuItem(value: 'HAMBURGUERIA', child: Text('Hamburgueria')),
                              DropdownMenuItem(value: 'PIZZARIA', child: Text('Pizzaria')),
                              DropdownMenuItem(value: 'LANCHONETE', child: Text('Lanchonete')),
                            ],
                            onChanged: (v) => setState(() => _tipoLoja = v!),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _email,
                            validator: (v) =>
                                _obrigatorio(v) ??
                                (v!.contains('@') ? null : 'E-mail inválido'),
                            keyboardType: TextInputType.emailAddress,
                            decoration: _decoracao(
                              'E-mail do responsável',
                              Icons.alternate_email_rounded,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _taxaProdutos,
                                  readOnly: true,
                                  decoration: _decoracao(
                                    'Taxa de produtos',
                                    Icons.percent,
                                    suffix: '%',
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _taxaIngressos,
                                  readOnly: true,
                                  decoration: _decoracao(
                                    'Taxa de ingressos',
                                    Icons.percent,
                                    suffix: '%',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    color: ClubbarColors.infoClaro,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: _carregandoContrato
                          ? const Center(child: CircularProgressIndicator())
                          : _erroContrato != null
                          ? Text(_erroContrato!)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Dados cadastrais do pré-contrato',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'CPF/CNPJ: ${ClubbarFormatters.cpfCnpj(_contrato?['cpfcnpjcontratante']?.toString())}',
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${_contrato?['tipopessoa'] == 'PJ' ? 'Razão social' : 'Nome completo'}: ${_contrato?['nmrazaosocial'] ?? 'Não informado'}',
                                ),
                                const SizedBox(height: 6),
                                Text('Endereço cadastral: $_enderecoContrato'),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed:
                        _convertendo || _carregandoContrato || _contrato == null
                        ? null
                        : _converter,
                    icon: _convertendo
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.handshake_rounded),
                    label: Text(
                      _convertendo
                          ? 'Convertendo...'
                          : 'Converter estabelecimento em parceiro',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
