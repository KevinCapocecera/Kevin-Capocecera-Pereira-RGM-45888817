import 'package:flutter/material.dart';

import '../core/tema.dart';
import '../models/doacao.dart';
import '../models/instituicao.dart';
import '../models/item_pedido.dart';

/// Tela 3 – Confirmação da doação (RF04 e RF05).
class ConfirmacaoDoacaoScreen extends StatelessWidget {
  const ConfirmacaoDoacaoScreen({
    super.key,
    required this.doacao,
    required this.item,
    required this.novoSaldo,
    this.instituicao,
  });

  final Doacao doacao;
  final ItemPedido item;
  final int novoSaldo;
  final Instituicao? instituicao;

  @override
  Widget build(BuildContext context) {
    final nomeInstituicao = instituicao?.nome ?? 'a instituição';
    return Scaffold(
      appBar:
          AppBar(automaticallyImplyLeading: false, title: const Text('Doação')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Icon(Icons.check_circle,
              size: 72, color: Cores.verde, semanticLabel: 'Sucesso'),
          const SizedBox(height: 12),
          Semantics(
            liveRegion: true,
            child: Text('Doação registrada!',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium),
          ),
          const SizedBox(height: 12),
          Text(
            'Você vai doar ${doacao.quantidade} ${item.unidade} de ${item.nomeItem} '
            'para $nomeInstituicao. '
            '${novoSaldo > 0 ? 'Agora faltam $novoSaldo ${item.unidade}.' : 'Este item está completo.'}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16),
          ),
          const SizedBox(height: 20),
          if (instituicao != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Cores.verdeClaro,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Entregue em: ${instituicao!.enderecoEntrega}'),
                  const SizedBox(height: 4),
                  Text('Horário: ${instituicao!.horarioEntrega}'),
                  const SizedBox(height: 8),
                  const Text(
                      'A instituição confirmará o recebimento quando os itens chegarem.'),
                ],
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () =>
                Navigator.of(context).popUntil((rota) => rota.isFirst),
            child: const Text('Voltar aos pedidos'),
          ),
        ],
      ),
    );
  }
}
