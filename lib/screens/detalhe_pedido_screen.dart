import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/excecoes.dart';
import '../core/tema.dart';
import '../models/instituicao.dart';
import '../models/item_pedido.dart';
import '../models/pedido.dart';
import '../services/doacao_service.dart';
import '../services/instituicao_service.dart';
import '../services/pedido_service.dart';
import '../widgets/aviso_erro.dart';
import '../widgets/selo_status.dart';
import 'confirmacao_doacao_screen.dart';

/// Tela 2 – Detalhes do pedido e registro da doação (RF04).
class DetalhePedidoScreen extends StatefulWidget {
  const DetalhePedidoScreen({super.key, required this.pedido});

  final Pedido pedido;

  @override
  State<DetalhePedidoScreen> createState() => _DetalhePedidoScreenState();
}

class _DetalhePedidoScreenState extends State<DetalhePedidoScreen> {
  final _quantidade = TextEditingController();
  final _nome = TextEditingController();
  final _telefone = TextEditingController();
  DateTime? _validade;

  late final Future<Instituicao?> _instituicao;
  late final Stream<List<ItemPedido>> _itens;

  String? _idItemSelecionado;
  bool _enviando = false;
  RegraNegocioException? _erroCampo;
  String? _erroGeral;

  @override
  void initState() {
    super.initState();
    _instituicao =
        context.read<InstituicaoService>().buscar(widget.pedido.idInstituicao);
    _itens = context.read<PedidoService>().itensDoPedido(widget.pedido.id);
  }

  @override
  void dispose() {
    _quantidade.dispose();
    _nome.dispose();
    _telefone.dispose();
    super.dispose();
  }

  String? _erroDe(CampoFormulario campo) =>
      _erroCampo?.campo == campo ? _erroCampo!.mensagem : null;

  Future<void> _escolherValidade() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: hoje.add(const Duration(days: 30)),
      firstDate: hoje.add(const Duration(days: 1)),
      lastDate: DateTime(hoje.year + 5),
      helpText: 'Data de validade',
    );
    if (data != null) setState(() => _validade = data);
  }

  Future<void> _confirmar(ItemPedido item, Instituicao? instituicao) async {
    setState(() {
      _enviando = true;
      _erroCampo = null;
      _erroGeral = null;
    });
    try {
      final quantidade = int.tryParse(_quantidade.text.trim()) ?? 0;
      final doacao = await context.read<DoacaoService>().registrar(
            idPedido: widget.pedido.id,
            idItem: item.id,
            quantidade: quantidade,
            nomeDoador: _nome.text,
            telefoneDoador: _telefone.text,
            dataValidade: _validade,
          );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ConfirmacaoDoacaoScreen(
          doacao: doacao,
          item: item,
          novoSaldo: item.quantidadeRestante - doacao.quantidade,
          instituicao: instituicao,
        ),
      ));
    } on RegraNegocioException catch (e) {
      setState(() {
        if (e.campo == CampoFormulario.geral) {
          _erroGeral = e.mensagem;
        } else {
          _erroCampo = e;
        }
      });
    } catch (_) {
      // Sem detalhes técnicos para o usuário (RNF02). Os dados digitados são mantidos.
      setState(() => _erroGeral =
          'Não foi possível registrar a doação. Verifique sua internet e tente novamente.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detalhes do pedido')),
      body: FutureBuilder<Instituicao?>(
        future: _instituicao,
        builder: (context, instSnap) {
          final instituicao = instSnap.data;
          return StreamBuilder<List<ItemPedido>>(
            stream: _itens,
            builder: (context, itensSnap) {
              final itens = itensSnap.data ?? const <ItemPedido>[];
              final selecionado =
                  itens.where((i) => i.id == _idItemSelecionado).firstOrNull;

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(widget.pedido.titulo,
                      style: Theme.of(context).textTheme.headlineSmall),
                  if (instituicao != null) ...[
                    Text(instituicao.nome,
                        style: const TextStyle(color: Cores.textoSecundario)),
                    const SizedBox(height: 12),
                    _BlocoEntrega(instituicao: instituicao),
                  ],
                  const SizedBox(height: 16),
                  if (!itensSnap.hasData)
                    const Center(child: CircularProgressIndicator()),
                  for (final item in itens) _linhaItem(item),
                  if (selecionado != null) ...[
                    const SizedBox(height: 16),
                    _formulario(selecionado, instituicao),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _linhaItem(ItemPedido item) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFDDDDDD))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nomeItem,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                SeloStatus(
                    faltam: item.quantidadeRestante, sufixo: item.unidade),
              ],
            ),
          ),
          if (!item.completo)
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Cores.laranja),
              onPressed: () => setState(() {
                _idItemSelecionado = item.id;
                _erroCampo = null;
                _erroGeral = null;
              }),
              child: const Text('Quero doar'),
            ),
        ],
      ),
    );
  }

  Widget _formulario(ItemPedido item, Instituicao? instituicao) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Cores.verde, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Doar: ${item.nomeItem}',
              style:
                  const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: _quantidade,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Quantidade',
              helperText: 'Máximo: ${item.quantidadeRestante} ${item.unidade}',
              errorText: _erroDe(CampoFormulario.quantidade),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nome,
            textCapitalization: TextCapitalization.words,
            maxLength: 80,
            decoration: InputDecoration(
              labelText: 'Seu nome',
              errorText: _erroDe(CampoFormulario.nome),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _telefone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Telefone para contato',
              hintText: '(11) 90000-0000',
              errorText: _erroDe(CampoFormulario.telefone),
            ),
          ),
          if (item.exigeValidade) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _escolherValidade,
              icon: const Icon(Icons.calendar_today),
              label: Text(_validade == null
                  ? 'Escolher data de validade'
                  : 'Validade: ${_validade!.day.toString().padLeft(2, '0')}/'
                      '${_validade!.month.toString().padLeft(2, '0')}/${_validade!.year}'),
            ),
            if (_erroDe(CampoFormulario.validade) != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_erroDe(CampoFormulario.validade)!,
                    style: const TextStyle(color: Cores.vermelho)),
              ),
          ],
          if (_erroGeral != null) ...[
            const SizedBox(height: 16),
            AvisoErro(mensagem: _erroGeral!),
          ],
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Cores.laranja),
            onPressed: _enviando ? null : () => _confirmar(item, instituicao),
            child: Text(_enviando ? 'Registrando...' : 'Confirmar doação'),
          ),
        ],
      ),
    );
  }
}

class _BlocoEntrega extends StatelessWidget {
  const _BlocoEntrega({required this.instituicao});

  final Instituicao instituicao;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Cores.verdeClaro,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.place, size: 20, semanticLabel: 'Endereço'),
            const SizedBox(width: 6),
            Expanded(child: Text(instituicao.enderecoEntrega)),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.schedule, size: 20, semanticLabel: 'Horário'),
            const SizedBox(width: 6),
            Expanded(child: Text(instituicao.horarioEntrega)),
          ]),
        ],
      ),
    );
  }
}
