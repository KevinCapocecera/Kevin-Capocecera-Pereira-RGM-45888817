import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/tema.dart';
import '../../models/enums.dart';
import '../../models/instituicao.dart';
import '../../models/item_pedido.dart';
import '../../models/pedido.dart';
import '../../services/instituicao_service.dart';
import '../../services/pedido_service.dart';
import '../../widgets/selo_status.dart';
import 'doacoes_pedido_screen.dart';
import 'publicar_pedido_screen.dart';

/// Painel da instituição: seus pedidos, em qualquer status (RF01, RF02, RF05).
class PainelInstituicaoScreen extends StatefulWidget {
  const PainelInstituicaoScreen({super.key});

  @override
  State<PainelInstituicaoScreen> createState() =>
      _PainelInstituicaoScreenState();
}

class _PainelInstituicaoScreenState extends State<PainelInstituicaoScreen> {
  late final Future<Instituicao?> _instituicao;
  late final Stream<List<Pedido>> _pedidos;

  @override
  void initState() {
    super.initState();
    final instituicoes = context.read<InstituicaoService>();
    final uid = instituicoes.uidLogado;
    _instituicao = uid == null ? Future.value(null) : instituicoes.buscar(uid);
    _pedidos = context.read<PedidoService>().meusPedidos();
  }

  Future<void> _sair() async {
    await context.read<InstituicaoService>().sair();
    if (!mounted) return;
    Navigator.of(context).popUntil((rota) => rota.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Painel da instituição'),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: _sair,
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => const PublicarPedidoScreen(),
        )),
        icon: const Icon(Icons.add),
        label: const Text('Novo pedido'),
      ),
      body: FutureBuilder<Instituicao?>(
        future: _instituicao,
        builder: (context, instSnap) {
          if (instSnap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final instituicao = instSnap.data;
          if (instSnap.hasError || instituicao == null) {
            return const _Mensagem(
                'Não encontramos os dados da sua instituição. '
                'Saia e entre novamente ou refaça o cadastro.');
          }
          return StreamBuilder<List<Pedido>>(
            stream: _pedidos,
            builder: (context, snap) {
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                children: [
                  Text(instituicao.nome,
                      style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                      '${instituicao.enderecoEntrega} · ${instituicao.horarioEntrega}',
                      style: const TextStyle(color: Cores.textoSecundario)),
                  if (!instituicao.ativa) ...[
                    const SizedBox(height: 12),
                    const Text(
                        'Sua instituição está inativa e não pode publicar pedidos.',
                        style: TextStyle(
                            color: Cores.vermelho,
                            fontWeight: FontWeight.bold)),
                  ],
                  const SizedBox(height: 20),
                  Text('Meus pedidos',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 12),
                  if (snap.hasError)
                    const Text('Não foi possível carregar seus pedidos. '
                        'Verifique sua internet e tente novamente.')
                  else if (!snap.hasData)
                    const Center(child: CircularProgressIndicator())
                  else if (snap.data!.isEmpty)
                    const Text('Você ainda não publicou pedidos. '
                        'Toque em "Novo pedido" para começar.')
                  else
                    for (final p in snap.data!) _CartaoMeuPedido(pedido: p),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _CartaoMeuPedido extends StatelessWidget {
  const _CartaoMeuPedido({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ItemPedido>>(
      stream: context.read<PedidoService>().itensDoPedido(pedido.id),
      builder: (context, itensSnap) {
        final itens = itensSnap.data ?? const <ItemPedido>[];
        final faltam = itens.where((i) => !i.completo).length;
        return Semantics(
          button: true,
          label:
              'Pedido ${pedido.titulo}, ${rotuloStatusPedido(pedido.status)}, '
              '${faltam == 0 ? 'todos os itens completos' : 'faltam $faltam itens'}. '
              'Toque para ver as doações.',
          excludeSemantics: true,
          child: Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => DoacoesPedidoScreen(pedido: pedido),
              )),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pedido.titulo,
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        SeloStatusPedido(status: pedido.status),
                        if (itensSnap.hasData &&
                            pedido.status == StatusPedido.aberto)
                          SeloStatus(faltam: faltam),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

String rotuloStatusPedido(StatusPedido status) => switch (status) {
      StatusPedido.aberto => 'Aberto',
      StatusPedido.atendido => 'Atendido',
      StatusPedido.encerrado => 'Encerrado',
    };

/// Status do pedido por texto, ícone e cor (RNF04).
class SeloStatusPedido extends StatelessWidget {
  const SeloStatusPedido({super.key, required this.status});

  final StatusPedido status;

  @override
  Widget build(BuildContext context) {
    final (icone, cor, fundo) = switch (status) {
      StatusPedido.aberto => (Icons.campaign, Cores.verde, Cores.verdeClaro),
      StatusPedido.atendido => (Icons.task_alt, Cores.verde, Cores.verdeClaro),
      StatusPedido.encerrado => (
          Icons.lock_outline,
          Cores.textoSecundario,
          const Color(0xFFE8E8E8)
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
          Text(rotuloStatusPedido(status),
              style: TextStyle(fontWeight: FontWeight.bold, color: cor)),
        ],
      ),
    );
  }
}

class _Mensagem extends StatelessWidget {
  const _Mensagem(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(texto,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16)),
        ),
      );
}
