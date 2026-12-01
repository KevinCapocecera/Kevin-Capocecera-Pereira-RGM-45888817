import 'enums.dart';

class ItemPedido {
  const ItemPedido({
    required this.id,
    required this.idPedido,
    required this.nomeItem,
    required this.categoria,
    required this.unidade,
    required this.quantidadeNecessaria,
    required this.quantidadeRestante,
  });

  final String id;
  final String idPedido;
  final String nomeItem;
  final CategoriaItem categoria;
  final String unidade;
  final int quantidadeNecessaria;
  final int quantidadeRestante;

  bool get exigeValidade => categoria == CategoriaItem.alimento;
  bool get completo => quantidadeRestante <= 0;

  factory ItemPedido.fromMap(String id, Map<String, dynamic> m) => ItemPedido(
        id: id,
        idPedido: m['id_pedido'] as String,
        nomeItem: m['nome_item'] as String,
        categoria: CategoriaItem.values.byName(m['categoria'] as String),
        unidade: m['unidade'] as String,
        quantidadeNecessaria: (m['quantidade_necessaria'] as num).toInt(),
        quantidadeRestante: (m['quantidade_restante'] as num).toInt(),
      );

  Map<String, dynamic> toMap() => {
        'id_pedido': idPedido,
        'nome_item': nomeItem,
        'categoria': categoria.name,
        'unidade': unidade,
        'quantidade_necessaria': quantidadeNecessaria,
        'quantidade_restante': quantidadeRestante,
        'exige_validade': exigeValidade,
      };
}
