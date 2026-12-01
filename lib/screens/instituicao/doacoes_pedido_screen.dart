import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/excecoes.dart';
import '../../core/tema.dart';
import '../../models/doacao.dart';
import '../../models/enums.dart';
import '../../models/item_pedido.dart';
import '../../models/pedido.dart';
import '../../services/doacao_service.dart';
import '../../services/pedido_service.dart';
import '../../widgets/selo_status.dart';
import 'painel_instituicao_screen.dart';

/// Acompanhamento de um pedido pela instituição: saldo dos itens e doações
/// recebidas, com confirmação ou cancelamento de cada uma (RF05).
class DoacoesPedidoScreen extends StatefulWidget {
  const DoacoesPedidoScreen({super.key, required this.pedido});

  final Pedido pedido;

  @override
  State<DoacoesPedidoScreen> createState() => _DoacoesPedidoScreenState();
}

class _DoacoesPedidoScreenState extends State<DoacoesPedidoScreen> {
  late final Stream<List<ItemPedido>> _itens;
  late final Stream<List<Doacao>> _doacoes;

  /// Evita toques duplos enquanto uma doação está sendo atualizada.
  final Set<String> _processando = {};

  @override
  void initState() {
    super.initState();
    _itens = context.read<PedidoService>().itensDoPedido(widget.pedido.id);
    _doacoes = context.read<DoacaoService>().doacoesDoPedido(widget.pedido.id);
  }

  void _mostrar(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<bool> _confirmar(String titulo, String texto, String acao) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Voltar')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: Text(acao)),
        ],
      ),
    );
    return ok ?? false;
  }

  Future<void> _alterar(Doacao doacao, {required bool receber}) async {
    if (!receber) {
      final ok = await _confirmar(
        'Cancelar doação?',
        'A quantidade de ${doacao.quantidade} voltará para o saldo do item e '
            'outros doadores poderão doar no lugar.',
        'Cancelar doação',
      );
      if (!ok || !mounted) return;
    }
    setState(() => _processando.add(doacao.id));
    final service = context.read<DoacaoService>();
    try {
      if (receber) {
        await service.marcarRecebida(doacao);
        _mostrar('Doação marcada como recebida.');
      } else {
        await service.cancelar(doacao);
        _mostrar('Doação cancelada. O saldo do item foi atualizado.');
      }
    } on RegraNegocioException catch (e) {
      _mostrar(e.mensagem);
    } catch (_) {
      _mostrar(
          'Não foi possível atualizar a doação. Verifique sua internet e tente novamente.');
    } finally {
      if (mounted) setState(() => _processando.remove(doacao.id));
    }
  }

  Future<void> _encerrarPedido() async {
    final ok = await _confirmar(
      'Encerrar pedido?',
      'O pedido deixará de aparecer para os doadores. As doações já registradas '
          'continuam disponíveis aqui.',
      'Encerrar',
    );
    if (!ok || !mounted) return;
    try {
      await context.read<PedidoService>().encerrar(widget.pedido);
      if (!mounted) return;
      _mostrar('Pedido encerrado.');
      Navigator.of(context).pop();
    } on RegraNegocioException catch (e) {
      _mostrar(e.mensagem);
    } catch (_) {
      _mostrar(
          'Não foi possível encerrar o pedido. Verifique sua internet e tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pedido = widget.pedido;
    return Scaffold(
      appBar: AppBar(title: const Text('Doações do pedido')),
      body: StreamBuilder<List<ItemPedido>>(
        stream: _itens,
        builder: (context, itensSnap) {
          final itens = itensSnap.data ?? const <ItemPedido>[];
          final itensPorId = {for (final i in itens) i.id: i};
          return StreamBuilder<List<Doacao>>(
            stream: _doacoes,
            builder: (context, doacoesSnap) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(pedido.titulo,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SeloStatusPedido(status: pedido.status),
                  ),
                  if (pedido.descricao != null &&
                      pedido.descricao!.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(pedido.descricao!),
                  ],
                  const SizedBox(height: 20),
                  Text('Saldo dos itens',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  if (itensSnap.hasError)
                    const Text('Não foi possível carregar os itens.')
                  else if (!itensSnap.hasData)
                    const LinearProgressIndicator()
                  else
                    for (final item in itens) _LinhaItem(item: item),
                  const SizedBox(height: 24),
                  Text('Doações',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 8),
                  if (doacoesSnap.hasError)
                    const Text('Não foi possível carregar as doações. '
                        'Verifique sua internet e tente novamente.')
                  else if (!doacoesSnap.hasData)
                    const LinearProgressIndicator()
                  else if (doacoesSnap.data!.isEmpty)
                    const Text('Nenhuma doação registrada ainda.')
                  else
                    for (final d in doacoesSnap.data!)
                      _CartaoDoacao(
                        doacao: d,
                        item: itensPorId[d.idItem],
                        processando: _processando.contains(d.id),
                        aoReceber: () => _alterar(d, receber: true),
                        aoCancelar: () => _alterar(d, receber: false),
                      ),
                  if (pedido.status != StatusPedido.encerrado) ...[
                    const SizedBox(height: 32),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Cores.vermelho),
                      onPressed: _encerrarPedido,
                      icon: const Icon(Icons.lock_outline),
                      label: const Text('Encerrar pedido'),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _LinhaItem extends StatelessWidget {
  const _LinhaItem({required this.item});

  final ItemPedido item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.nomeItem,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  'Necessário: ${item.quantidadeNecessaria} ${item.unidade}',
                  style: const TextStyle(color: Cores.textoSecundario),
                ),
              ],
            ),
          ),
          SeloStatus(faltam: item.quantidadeRestante, sufixo: item.unidade),
        ],
      ),
    );
  }
}

class _CartaoDoacao extends StatelessWidget {
  const _CartaoDoacao({
    required this.doacao,
    required this.item,
    required this.processando,
    required this.aoReceber,
    required this.aoCancelar,
  });

  final Doacao doacao;
  final ItemPedido? item;
  final bool processando;
  final VoidCallback aoReceber;
  final VoidCallback aoCancelar;

  static String _data(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  static String _telefone(String t) {
    if (t.length == 11)
      return '(${t.substring(0, 2)}) ${t.substring(2, 7)}-${t.substring(7)}';
    if (t.length == 10)
      return '(${t.substring(0, 2)}) ${t.substring(2, 6)}-${t.substring(6)}';
    return t;
  }

  @override
  Widget build(BuildContext context) {
    final nomeItem = item?.nomeItem ?? 'Item';
    final unidade = item?.unidade ?? 'unidades';
    final validade = doacao.dataValidade;
    final registro = doacao.dataRegistro;
    final prometida = doacao.status == StatusDoacao.prometida;

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${doacao.quantidade} $unidade de $nomeItem',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('Doador: ${doacao.nomeDoador}'),
            Text('Telefone: ${_telefone(doacao.telefoneDoador)}'),
            if (validade != null) Text('Validade: ${_data(validade)}'),
            if (registro != null)
              Text('Registrada em ${_data(registro)}',
                  style: const TextStyle(color: Cores.textoSecundario)),
            const SizedBox(height: 10),
            _SeloStatusDoacao(status: doacao.status),
            if (prometida) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: processando ? null : aoReceber,
                      icon: const Icon(Icons.inventory_2_outlined),
                      label: const Text('Recebida'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Cores.vermelho),
                      onPressed: processando ? null : aoCancelar,
                      icon: const Icon(Icons.close),
                      label: const Text('Cancelar'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Status da doação por texto, ícone e cor (RNF04).
class _SeloStatusDoacao extends StatelessWidget {
  const _SeloStatusDoacao({required this.status});

  final StatusDoacao status;

  @override
  Widget build(BuildContext context) {
    final (texto, icone, cor, fundo) = switch (status) {
      StatusDoacao.prometida => (
          'Prometida – aguardando entrega',
          Icons.schedule,
          Cores.laranjaTexto,
          Cores.laranjaClaro
        ),
      StatusDoacao.recebida => (
          'Recebida',
          Icons.check_circle,
          Cores.verde,
          Cores.verdeClaro
        ),
      StatusDoacao.cancelada => (
          'Cancelada',
          Icons.cancel,
          Cores.vermelho,
          Cores.vermelhoClaro
        ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration:
          BoxDecoration(color: fundo, borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 18, color: cor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(texto,
                style: TextStyle(fontWeight: FontWeight.bold, color: cor)),
          ),
        ],
      ),
    );
  }
}
