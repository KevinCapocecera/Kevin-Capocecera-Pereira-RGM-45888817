import '../models/doacao.dart';

abstract class DoacaoRepository {
  /// Em uma única transação: grava a doação e reduz o saldo do item.
  /// Lança RegraNegocioException se o saldo mudou e ficou menor que a quantidade.
  Future<Doacao> registrar(Doacao doacao);

  Future<void> marcarRecebida(String idDoacao);

  /// Em uma única transação: marca como cancelada, devolve a quantidade ao saldo
  /// e reabre o pedido se ele estava "atendido".
  Future<void> cancelar(Doacao doacao);

  Stream<List<Doacao>> observarPorPedido(String idPedido);
}
