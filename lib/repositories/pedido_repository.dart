import '../models/enums.dart';
import '../models/item_pedido.dart';
import '../models/pedido.dart';

abstract class PedidoRepository {
  Stream<List<Pedido>> observarAbertos({int limite = 10});

  /// Todos os pedidos da instituição, em qualquer status, do mais recente ao mais antigo.
  Stream<List<Pedido>> observarDaInstituicao(String idInstituicao);
  Stream<List<ItemPedido>> observarItens(String idPedido);
  Future<ItemPedido?> buscarItem(String idPedido, String idItem);
  Future<List<ItemPedido>> listarItens(String idPedido);

  /// Grava o pedido e seus itens juntos. Retorna o id do pedido criado.
  Future<String> criar(Pedido pedido, List<ItemPedido> itens);
  Future<void> atualizarStatus(String idPedido, StatusPedido status);
}
