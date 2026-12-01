import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/tema.dart';
import '../models/instituicao.dart';
import '../models/item_pedido.dart';
import '../models/pedido.dart';
import '../services/instituicao_service.dart';
import '../services/pedido_service.dart';
import '../widgets/selo_status.dart';
import 'detalhe_pedido_screen.dart';
import 'instituicao/login_screen.dart';
import 'instituicao/painel_instituicao_screen.dart';

/// Tela 1 – Lista de pedidos abertos (RF03, sem login).
class ListaPedidosScreen extends StatefulWidget {
  const ListaPedidosScreen({super.key});

  @override
  State<ListaPedidosScreen> createState() => _ListaPedidosScreenState();
}

class _ListaPedidosScreenState extends State<ListaPedidosScreen> {
  static const _tamanhoPagina = 10;
  int _limite = _tamanhoPagina;
  late Stream<List<Pedido>> _pedidos;

  @override
  void initState() {
    super.initState();
    _pedidos = context.read<PedidoService>().pedidosAbertos(limite: _limite);
  }

  void _carregarMais() {
    setState(() {
      _limite += _tamanhoPagina;
      _pedidos = context.read<PedidoService>().pedidosAbertos(limite: _limite);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Solidariedade Conectada'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white),
              ),
              // Já logada: vai direto ao painel. Senão, abre o login (RNF01).
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) =>
                    context.read<InstituicaoService>().uidLogado == null
                        ? const LoginScreen()
                        : const PainelInstituicaoScreen(),
              )),
              child: const Text('Sou instituição'),
            ),
          ),
        ],
      ),
      body: StreamBuilder<List<Pedido>>(
        stream: _pedidos,
        builder: (context, snap) {
          if (snap.hasError) {
            return const _Mensagem('Não foi possível carregar os pedidos. '
                'Verifique sua internet e tente novamente.');
          }
          if (!snap.hasData) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Carregando pedidos...'),
                ],
              ),
            );
          }
          final pedidos = snap.data!;
          if (pedidos.isEmpty) {
            return const _Mensagem('Nenhum pedido aberto no momento.');
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Veja o que falta e doe para quem precisa no seu bairro.',
                  style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 16),
              Text('Pedidos abertos',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              for (final p in pedidos) _CartaoPedido(pedido: p),
              if (pedidos.length >= _limite)
                OutlinedButton(
                  onPressed: _carregarMais,
                  child: const Text('Carregar mais pedidos'),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CartaoPedido extends StatelessWidget {
  const _CartaoPedido({required this.pedido});

  final Pedido pedido;

  @override
  Widget build(BuildContext context) {
    final pedidoService = context.read<PedidoService>();
    final instituicaoService = context.read<InstituicaoService>();

    return FutureBuilder<Instituicao?>(
      future: instituicaoService.buscar(pedido.idInstituicao),
      builder: (context, instSnap) {
        final nomeInstituicao = instSnap.data?.nome ?? '';
        return StreamBuilder<List<ItemPedido>>(
          stream: pedidoService.itensDoPedido(pedido.id),
          builder: (context, itensSnap) {
            final itens = itensSnap.data ?? const <ItemPedido>[];
            final faltam = itens.where((i) => !i.completo).length;
            final limite = pedido.dataLimite;
            final textoLimite = limite == null
                ? ''
                : ' · até ${limite.day.toString().padLeft(2, '0')}/${limite.month.toString().padLeft(2, '0')}';

            return Semantics(
              button: true,
              label: 'Pedido ${pedido.titulo}, $nomeInstituicao, '
                  '${faltam == 0 ? 'completo' : 'faltam $faltam itens'}',
              excludeSemantics: true,
              child: Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => DetalhePedidoScreen(pedido: pedido),
                  )),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(pedido.titulo,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text('$nomeInstituicao$textoLimite',
                            style:
                                const TextStyle(color: Cores.textoSecundario)),
                        const SizedBox(height: 10),
                        if (itensSnap.hasData) SeloStatus(faltam: faltam),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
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
