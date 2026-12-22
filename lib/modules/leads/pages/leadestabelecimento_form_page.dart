import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../core/theme/clubbar_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../../core/widgets/clubbar_app_bar.dart';
import '../../../core/widgets/clubbar_page_header.dart';
import '../models/leadparceiro.dart';
import '../repositories/leadparceiro_repository.dart';

class LeadEstabelecimentoFormPage extends StatefulWidget {
  final LeadParceiro lead;
  final LeadEstabelecimento estabelecimento;

  const LeadEstabelecimentoFormPage({
    super.key,
    required this.lead,
    required this.estabelecimento,
  });

  @override
  State<LeadEstabelecimentoFormPage> createState() =>
      _LeadEstabelecimentoFormPageState();
}

class _LeadEstabelecimentoFormPageState
    extends State<LeadEstabelecimentoFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _repo = LeadParceiroRepository();
  final _nome = TextEditingController();
  final _responsavel = TextEditingController();
  final _telefoneResponsavel = TextEditingController();
  final _emailResponsavel = TextEditingController();
  final _documento = TextEditingController();
  final _telefone = TextEditingController();
  final _email = TextEditingController();
  final _cep = TextEditingController();
  final _endereco = TextEditingController();
  final _numero = TextEditingController();
  final _complemento = TextEditingController();
  final _bairro = TextEditingController();
  final _mensagem = TextEditingController();
  final _taxaProdutos = TextEditingController();
  final _taxaIngressos = TextEditingController();
  final _minimoIngresso = TextEditingController();
  final _anuidade = TextEditingController();
  final _mensalidade = TextEditingController();
  final _prazoAnuidade = TextEditingController();
  final _prazoMensalidade = TextEditingController();
  final _prazoProdutos = TextEditingController();

  List<Map<String, dynamic>> _estados = [];
  List<Map<String, dynamic>> _cidades = [];
  int? _estadoId;
  int? _cidadeId;
  String _tipo = 'BAR';
  String _tipoVenda = 'AMBOS';
  bool _carregando = true;
  bool _salvando = false;
  bool _buscandoCep = false;
  bool _usarResponsavelPrincipal = true;
  Timer? _cepDebounce;

  @override
  void initState() {
    super.initState();
    final estabelecimento = widget.estabelecimento;
    _usarResponsavelPrincipal =
        (estabelecimento.nomeResponsavel ?? '').trim().isEmpty &&
        (estabelecimento.telefoneResponsavel ?? '').trim().isEmpty &&
        (estabelecimento.emailResponsavel ?? '').trim().isEmpty;
    _nome.text = estabelecimento.nome;
    _responsavel.text =
        estabelecimento.nomeResponsavel ?? widget.lead.nmresponsavel;
    _telefoneResponsavel.text =
        estabelecimento.telefoneResponsavel ?? widget.lead.telefone;
    _emailResponsavel.text =
        estabelecimento.emailResponsavel ?? widget.lead.email;
    _documento.text = ClubbarFormatters.cpfCnpj(estabelecimento.cpfCnpj);
    _telefone.text = estabelecimento.telefone ?? widget.lead.telefone;
    _email.text = estabelecimento.email ?? widget.lead.email;
    _cep.text = ClubbarFormatters.cep(estabelecimento.cep);
    _endereco.text = estabelecimento.endereco ?? '';
    _numero.text = estabelecimento.numero ?? '';
    _complemento.text = estabelecimento.complemento ?? '';
    _bairro.text = estabelecimento.bairro ?? '';
    _mensagem.text = estabelecimento.mensagem ?? '';
    _taxaProdutos.text = estabelecimento.taxaProdutos.toStringAsFixed(2);
    _taxaIngressos.text = estabelecimento.taxaIngressos.toStringAsFixed(2);
    _minimoIngresso.text =
        estabelecimento.taxaMinimaIngresso
            ?.toStringAsFixed(2)
            .replaceAll('.', ',') ??
        '';
    _anuidade.text = estabelecimento.anuidade?.toStringAsFixed(2).replaceAll('.', ',') ?? '';
    _mensalidade.text = estabelecimento.mensalidade?.toStringAsFixed(2).replaceAll('.', ',') ?? '';
    _prazoAnuidade.text = estabelecimento.prazoAnuidadeMeses?.toString() ?? '';
    _prazoMensalidade.text = estabelecimento.prazoMensalidadeMeses?.toString() ?? '';
    _prazoProdutos.text = estabelecimento.prazoTaxaProdutosMeses?.toString() ?? '';
    _tipo = estabelecimento.tipo;
    _tipoVenda = estabelecimento.tipoVenda;
    _cep.addListener(_aoAlterarCep);
    _carregarLocalidades();
  }

  @override
  void dispose() {
    _cepDebounce?.cancel();
    for (final controller in [
      _nome,
      _responsavel,
      _telefoneResponsavel,
      _emailResponsavel,
      _documento,
      _telefone,
      _email,
      _cep,
      _endereco,
      _numero,
      _complemento,
      _bairro,
      _mensagem,
      _taxaProdutos,
      _taxaIngressos,
      _minimoIngresso,
      _anuidade,
      _mensalidade,
      _prazoAnuidade,
      _prazoMensalidade,
      _prazoProdutos,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _aoAlterarCep() {
    _cepDebounce?.cancel();
    final cep = _cep.text.replaceAll(RegExp(r'\D'), '');
    if (cep.length != 8) return;
    _cepDebounce = Timer(const Duration(milliseconds: 450), () {
      _buscarCep(cep);
    });
  }

  Future<void> _buscarCep(String cep) async {
    if (_buscandoCep) return;
    setState(() => _buscandoCep = true);
    try {
      final resposta = await http.get(
        Uri.parse('https://viacep.com.br/ws/$cep/json/'),
      );
      final dados = jsonDecode(resposta.body) as Map<String, dynamic>;
      if (resposta.statusCode != 200 || dados['erro'] == true) {
        throw Exception('CEP não encontrado.');
      }
      final uf = dados['uf']?.toString().toUpperCase();
      final nomeCidade = dados['localidade']?.toString().toLowerCase();
      final estado = _estados.cast<Map<String, dynamic>?>().firstWhere(
        (item) => item?['sgestado']?.toString().toUpperCase() == uf,
        orElse: () => null,
      );
      if (estado != null) {
        final estadoId = _id(estado, 'estado_id');
        await _alterarEstado(estadoId);
        final cidade = _cidades.cast<Map<String, dynamic>?>().firstWhere(
          (item) => item?['nmcidade']?.toString().toLowerCase() == nomeCidade,
          orElse: () => null,
        );
        _cidadeId = cidade == null ? null : _id(cidade, 'cidade_id');
      }
      if (!mounted) return;
      setState(() {
        _endereco.text = dados['logradouro']?.toString() ?? '';
        _bairro.text = dados['bairro']?.toString() ?? '';
        _complemento.text = dados['complemento']?.toString() ?? '';
      });
    } catch (e) {
      if (mounted) {
        AppSnackBar.erro(context, e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => _buscandoCep = false);
    }
  }

  int _id(Map<String, dynamic> item, String chave) =>
      int.tryParse(item[chave]?.toString() ?? '') ?? 0;

  Future<void> _carregarLocalidades() async {
    try {
      final estados = await _repo.listarEstados();
      final estadoId = widget.estabelecimento.estadoId > 0
          ? widget.estabelecimento.estadoId
          : null;
      final cidades = estadoId == null
          ? <Map<String, dynamic>>[]
          : await _repo.listarCidades(estadoId);
      if (!mounted) return;
      setState(() {
        _estados = estados;
        _estadoId = estadoId;
        _cidades = cidades;
        _cidadeId =
            cidades.any(
              (item) =>
                  _id(item, 'cidade_id') == widget.estabelecimento.cidadeId,
            )
            ? widget.estabelecimento.cidadeId
            : null;
        _carregando = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _carregando = false);
      AppSnackBar.erro(context, e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _alterarEstado(int estadoId) async {
    setState(() {
      _estadoId = estadoId;
      _cidadeId = null;
      _cidades = [];
    });
    try {
      final cidades = await _repo.listarCidades(estadoId);
      if (mounted) setState(() => _cidades = cidades);
    } catch (e) {
      if (mounted) {
        AppSnackBar.erro(context, e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  String? _opcional(TextEditingController controller) {
    final valor = controller.text.trim();
    return valor.isEmpty ? null : valor;
  }

  double? _percentual(TextEditingController controller) {
    final texto = controller.text.trim().replaceAll(',', '.');
    return double.tryParse(texto);
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);
    try {
      await _repo.atualizarEstabelecimento(
        widget.lead.leadparceiroId,
        widget.estabelecimento.id,
        {
          'nmestabelecimento': _nome.text.trim(),
          'nmresponsavel': _usarResponsavelPrincipal
              ? null
              : _opcional(_responsavel),
          'telefone_responsavel': _usarResponsavelPrincipal
              ? null
              : _opcional(_telefoneResponsavel),
          'email_responsavel': _usarResponsavelPrincipal
              ? null
              : _opcional(_emailResponsavel),
          'tipo': _tipo,
          'tipovenda': _tipoVenda,
          'cpfcnpj': ClubbarFormatters.somenteNumeros(_documento.text),
          'telefone': _opcional(_telefone),
          'email': _opcional(_email),
          'estado_id': _estadoId,
          'cidade_id': _cidadeId,
          'cep': ClubbarFormatters.somenteNumeros(_cep.text),
          'endereco': _opcional(_endereco),
          'numero': _opcional(_numero),
          'complemento': _opcional(_complemento),
          'bairro': _opcional(_bairro),
          'mensagem': _opcional(_mensagem),
          'vrtaxaprod': _percentual(_taxaProdutos),
          'vrtaxaing': _percentual(_taxaIngressos),
          if (_minimoIngresso.text.trim().isNotEmpty)
            'vrtaxaminimaingresso':
                _minimoIngresso.text.trim().replaceAll(',', '.'),
          if (_anuidade.text.trim().isNotEmpty)
            'vranuidade': _anuidade.text.trim().replaceAll(',', '.'),
          if (_mensalidade.text.trim().isNotEmpty)
            'vrmensalidade': _mensalidade.text.trim().replaceAll(',', '.'),
          'prazo_anuidade_meses': int.tryParse(_prazoAnuidade.text.trim()),
          'prazo_mensalidade_meses': int.tryParse(_prazoMensalidade.text.trim()),
          'prazo_taxa_produtos_meses': int.tryParse(_prazoProdutos.text.trim()),
        },
      );
      if (!mounted) return;
      AppSnackBar.sucesso(context, 'Dados contratuais atualizados.');
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.erro(context, e.toString().replaceFirst('Exception: ', ''));
      setState(() => _salvando = false);
    }
  }

  InputDecoration _decoracao(String label, IconData icone) => InputDecoration(
    labelText: label,
    prefixIcon: Icon(icone),
    border: const OutlineInputBorder(),
  );

  Widget _cardSecao({
    required String titulo,
    required IconData icone,
    required List<Widget> children,
  }) => Card(
    margin: EdgeInsets.zero,
    elevation: 1,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: ClubbarColors.borda),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icone, color: ClubbarColors.info),
              const SizedBox(width: 9),
              Text(
                titulo,
                style: const TextStyle(
                  color: ClubbarColors.info,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClubbarColors.fundo,
      appBar: const ClubbarAppBar(mostrarVoltar: true),
      body: Column(
        children: [
          ClubbarPageHeader(
            titulo: 'Lead: ${widget.lead.nmresponsavel}',
            subtitulo:
                'Estabelecimento: ${widget.estabelecimento.nome}\nDados para o pré-contrato',
            mostrarIcone: false,
            estiloTitulo: const TextStyle(color: ClubbarColors.info),
            mostrarDadosSessao: false,
          ),
          Expanded(
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : Form(
                    key: _formKey,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _cardSecao(
                          titulo: 'Dados do estabelecimento',
                          icone: Icons.storefront_rounded,
                          children: [
                            TextFormField(
                              controller: _nome,
                              decoration: _decoracao(
                                'Nome do estabelecimento',
                                Icons.storefront_rounded,
                              ),
                              validator: (v) => (v?.trim().length ?? 0) < 2
                                  ? 'Informe o nome do estabelecimento.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _tipo,
                              decoration: _decoracao(
                                'Tipo',
                                Icons.category_rounded,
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
                                  value: 'CASA_EVENTOS',
                                  child: Text('Casa de eventos'),
                                ),
                                DropdownMenuItem(
                                  value: 'PRODUTOR_EVENTOS',
                                  child: Text('Produtor de eventos'),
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
                              onChanged: (v) => setState(() => _tipo = v!),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _tipoVenda,
                              decoration: _decoracao(
                                'O que pretende vender',
                                Icons.sell_rounded,
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 'AMBOS',
                                  child: Text('Produtos e ingressos'),
                                ),
                                DropdownMenuItem(
                                  value: 'PRODUTOS',
                                  child: Text('Produtos'),
                                ),
                                DropdownMenuItem(
                                  value: 'INGRESSOS',
                                  child: Text('Ingressos'),
                                ),
                              ],
                              onChanged: (v) => setState(() => _tipoVenda = v!),
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _documento,
                              keyboardType: TextInputType.number,
                              inputFormatters: const [CpfCnpjInputFormatter()],
                              decoration: _decoracao(
                                'CPF/CNPJ',
                                Icons.badge_rounded,
                              ),
                              validator: (v) {
                                final tamanho =
                                    ClubbarFormatters.somenteNumeros(v).length;
                                return tamanho == 11 || tamanho == 14
                                    ? null
                                    : 'Informe um CPF ou CNPJ completo.';
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _telefone,
                              keyboardType: TextInputType.phone,
                              decoration: _decoracao(
                                'Telefone do estabelecimento',
                                Icons.phone_rounded,
                              ),
                              validator: (v) => (v?.trim().isEmpty ?? true)
                                  ? 'Informe o telefone.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: _decoracao(
                                'E-mail do estabelecimento',
                                Icons.email_rounded,
                              ),
                              validator: (v) {
                                final email = v?.trim() ?? '';
                                if (email.isEmpty) return 'Informe o e-mail.';
                                return email.contains('@')
                                    ? null
                                    : 'E-mail inválido.';
                              },
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _mensagem,
                              maxLines: 3,
                              decoration: _decoracao(
                                'Observações',
                                Icons.notes_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _cardSecao(
                          titulo: 'Condições comerciais',
                          icone: Icons.percent_rounded,
                          children: [
                            const Text(
                              'Estas taxas serão usadas no pré-contrato enquanto ele ainda não tiver sido assinado.',
                              style: TextStyle(
                                color: ClubbarColors.textoSecundario,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _taxaProdutos,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _decoracao(
                                      'Taxa de produtos (%)',
                                      Icons.shopping_bag_rounded,
                                    ),
                                    validator: (_) {
                                      final valor = _percentual(_taxaProdutos);
                                      if (valor == null ||
                                          valor < 0 ||
                                          valor > 100) {
                                        return 'Informe de 0 a 100.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _taxaIngressos,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    decoration: _decoracao(
                                      'Taxa de ingressos (%)',
                                      Icons.confirmation_number_rounded,
                                    ),
                                    validator: (_) {
                                      final valor = _percentual(_taxaIngressos);
                                      if (valor == null ||
                                          valor < 0 ||
                                          valor > 100) {
                                        return 'Informe de 0 a 100.';
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _minimoIngresso,
                              keyboardType: const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              decoration: _decoracao(
                                'Valor mínimo por ingresso (R\$)',
                                Icons.payments_outlined,
                              ),
                              validator: (texto) {
                                final valor = texto?.trim() ?? '';
                                if (valor.isEmpty &&
                                    widget.estabelecimento.taxaMinimaIngresso == null) {
                                  return null;
                                }
                                return RegExp(r'^[0-9]{1,8}([.,][0-9]{1,2})?$').hasMatch(valor)
                                    ? null
                                    : 'Informe um valor em reais com até duas casas decimais.';
                              },
                            ),
                            const SizedBox(height: 12),
                            for (final campo in [(_anuidade, 'Anuidade (R\$)'), (_mensalidade, 'Mensalidade (R\$)')]) ...[
                              TextFormField(
                                controller: campo.$1,
                                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                decoration: _decoracao(campo.$2, Icons.payments_outlined),
                                validator: (texto) {
                                  final valor = texto?.trim() ?? '';
                                  if (valor.isEmpty) return null;
                                  return RegExp(r'^[0-9]{1,8}([.,][0-9]{1,2})?$').hasMatch(valor)
                                      ? null : 'Informe um valor em reais com até duas casas decimais.';
                                },
                              ),
                              const SizedBox(height: 12),
                            ],
                            const Text('Zero indica isenção para o valor informado.'),
                            const SizedBox(height: 12),
                            const Text('Prazo em meses a partir da contratação ou do início da operação, o que ocorrer antes. Deixe em branco para uma condição sem prazo determinado.'),
                            for (final campo in [(_prazoAnuidade, 'Prazo da anuidade (meses)'), (_prazoMensalidade, 'Prazo da mensalidade (meses)'), (_prazoProdutos, 'Prazo da taxa de produtos (meses)')]) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: campo.$1,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                decoration: _decoracao(campo.$2, Icons.schedule_outlined),
                                validator: (texto) {
                                  final valor = texto?.trim() ?? '';
                                  if (valor.isEmpty) return null;
                                  final meses = int.tryParse(valor);
                                  return meses != null && meses >= 1 && meses <= 1200 ? null : 'Informe de 1 a 1200 meses.';
                                },
                              ),
                            ],
                            const SizedBox(height: 8),
                            const Text('Após o prazo, o valor será negociado entre as partes.'),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _cardSecao(
                          titulo: 'Endereço do estabelecimento',
                          icone: Icons.location_on_rounded,
                          children: [
                            TextFormField(
                              controller: _cep,
                              keyboardType: TextInputType.number,
                              inputFormatters: const [CepInputFormatter()],
                              decoration:
                                  _decoracao(
                                    'CEP',
                                    Icons.pin_drop_rounded,
                                  ).copyWith(
                                    suffixIcon: _buscandoCep
                                        ? const Padding(
                                            padding: EdgeInsets.all(14),
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(Icons.search_rounded),
                                  ),
                              validator: (v) =>
                                  ClubbarFormatters.somenteNumeros(v).length ==
                                      8
                                  ? null
                                  : 'Informe um CEP completo.',
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _endereco,
                              decoration: _decoracao(
                                'Endereço',
                                Icons.route_rounded,
                              ),
                              validator: (v) => (v?.trim().isEmpty ?? true)
                                  ? 'Informe o endereço.'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _numero,
                                    decoration: _decoracao(
                                      'Número',
                                      Icons.numbers,
                                    ),
                                    validator: (v) =>
                                        (v?.trim().isEmpty ?? true)
                                        ? 'Informe o número.'
                                        : null,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    controller: _bairro,
                                    decoration: _decoracao(
                                      'Bairro',
                                      Icons.location_on_rounded,
                                    ),
                                    validator: (v) =>
                                        (v?.trim().isEmpty ?? true)
                                        ? 'Informe o bairro.'
                                        : null,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            TextFormField(
                              controller: _complemento,
                              decoration: _decoracao(
                                'Complemento',
                                Icons.apartment_rounded,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    initialValue: _estadoId,
                                    isExpanded: true,
                                    decoration: _decoracao(
                                      'Estado',
                                      Icons.map_rounded,
                                    ),
                                    items: _estados
                                        .map(
                                          (item) => DropdownMenuItem(
                                            value: _id(item, 'estado_id'),
                                            child: Text(
                                              item['sgestado']?.toString() ??
                                                  item['nmestado']
                                                      ?.toString() ??
                                                  '',
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    validator: (v) => v == null
                                        ? 'Selecione o estado.'
                                        : null,
                                    onChanged: (v) {
                                      if (v != null) _alterarEstado(v);
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: DropdownButtonFormField<int>(
                                    initialValue: _cidadeId,
                                    isExpanded: true,
                                    decoration: _decoracao(
                                      'Cidade',
                                      Icons.location_city_rounded,
                                    ),
                                    items: _cidades
                                        .map(
                                          (item) => DropdownMenuItem(
                                            value: _id(item, 'cidade_id'),
                                            child: Text(
                                              item['nmcidade']?.toString() ??
                                                  '',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    validator: (v) => v == null
                                        ? 'Selecione a cidade.'
                                        : null,
                                    onChanged: (v) =>
                                        setState(() => _cidadeId = v),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _cardSecao(
                          titulo: 'Dados do responsável',
                          icone: Icons.person_rounded,
                          children: [
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: _usarResponsavelPrincipal,
                              title: const Text(
                                'Usar o responsável principal da empresa',
                              ),
                              subtitle: Text(
                                '${widget.lead.nmresponsavel}\n${widget.lead.telefone} • ${widget.lead.email}',
                              ),
                              onChanged: (valor) => setState(() {
                                _usarResponsavelPrincipal = valor;
                                if (!valor) {
                                  _responsavel.text = widget.lead.nmresponsavel;
                                  _telefoneResponsavel.text =
                                      widget.lead.telefone;
                                  _emailResponsavel.text = widget.lead.email;
                                }
                              }),
                            ),
                            if (!_usarResponsavelPrincipal) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _responsavel,
                                decoration: _decoracao(
                                  'Nome do responsável',
                                  Icons.person_rounded,
                                ),
                                validator: (v) => (v?.trim().length ?? 0) < 2
                                    ? 'Informe o responsável.'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _telefoneResponsavel,
                                keyboardType: TextInputType.phone,
                                decoration: _decoracao(
                                  'Telefone do responsável',
                                  Icons.phone_rounded,
                                ),
                                validator: (v) => (v?.trim().isEmpty ?? true)
                                    ? 'Informe o telefone do responsável.'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _emailResponsavel,
                                keyboardType: TextInputType.emailAddress,
                                decoration: _decoracao(
                                  'E-mail do responsável',
                                  Icons.email_rounded,
                                ),
                                validator: (v) {
                                  final email = v?.trim() ?? '';
                                  if (email.isEmpty) {
                                    return 'Informe o e-mail do responsável.';
                                  }
                                  return email.contains('@')
                                      ? null
                                      : 'E-mail inválido.';
                                },
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          onPressed: _salvando ? null : _salvar,
                          icon: _salvando
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _salvando
                                ? 'Salvando...'
                                : 'Salvar dados contratuais',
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
