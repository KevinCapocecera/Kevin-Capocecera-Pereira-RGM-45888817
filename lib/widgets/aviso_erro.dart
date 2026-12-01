import 'package:flutter/material.dart';

import '../core/tema.dart';

class AvisoErro extends StatelessWidget {
  const AvisoErro({super.key, required this.mensagem});

  final String mensagem;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: const BoxDecoration(
          color: Cores.vermelhoClaro,
          border: Border(left: BorderSide(color: Cores.vermelho, width: 4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline,
                color: Cores.vermelho, semanticLabel: 'Erro'),
            const SizedBox(width: 8),
            Expanded(
                child: Text(mensagem,
                    style: const TextStyle(color: Cores.vermelho))),
          ],
        ),
      ),
    );
  }
}
