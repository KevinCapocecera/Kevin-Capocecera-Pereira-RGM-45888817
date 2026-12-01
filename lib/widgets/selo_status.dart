import 'package:flutter/material.dart';

import '../core/tema.dart';

/// Status comunicado por texto, ícone e cor ao mesmo tempo (RNF04).
class SeloStatus extends StatelessWidget {
  const SeloStatus({super.key, required this.faltam, this.sufixo = 'itens'});

  final int faltam;
  final String sufixo;

  @override
  Widget build(BuildContext context) {
    final completo = faltam <= 0;
    final texto = completo ? 'Completo' : 'Faltam $faltam $sufixo';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: completo ? Cores.verdeClaro : Cores.laranjaClaro,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            completo ? Icons.check_circle : Icons.warning_amber_rounded,
            size: 18,
            color: completo ? Cores.verde : Cores.laranjaTexto,
            semanticLabel: completo ? 'Completo' : 'Atenção',
          ),
          const SizedBox(width: 6),
          Text(
            texto,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: completo ? Cores.verde : Cores.laranjaTexto,
            ),
          ),
        ],
      ),
    );
  }
}
