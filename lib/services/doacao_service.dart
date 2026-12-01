import '../core/excecoes.dart';
import '../core/validacao.dart';
import '../models/doacao.dart';
import '../models/enums.dart';
import '../models/item_pedido.dart';
import '../repositories/doacao_repository.dart';
import '../repositories/pedido_repository.dart';

/// Regras de negócio das doações (RF04 e RF05).
class DoacaoService {
  DoacaoService(this._doacoes, this._pedidos, {DateTime Function()? relogio})
      : _relogio = relogio ?? DateTime.now;

  final DoacaoRepository _doacoes;
  final PedidoRepository _pedidos;
  final DateTime Function() _relogio;

  Future<Doacao> registrar({
    required String idPedido,
    required String idItem,
    required int quantidade,
    required String nomeDoador,
    required String telefoneDoador,
    DateTime? dataValidade,
  }) async {
    final nome = nomeDoador.trim();
    if (nome.isEmpty) {
      throw const RegraNegocioException('Informe seu nome.',
          campo: CampoFormulario.nome);
    }
    if (nome.length > tamanhoMaximoTexto) {
      throw const RegraNegocioException(
          'O nome deve ter no máximo 80 caracteres.',
          campo: CampoFormulario.nome);
    }

    final telefone = somenteDigitos(telefoneDoador);
    if (telefone.length < 10 || telefone.length > 11) {
      throw const RegraNegocioException(
          'Informe o telefone com DDD, por exemplo (11) 90000-0000.',
          campo: CampoFormulario.telefone);
    }

    if (quantidade <= 0) {
      throw const RegraNegocioException('A quantidade deve ser maior que zero.',
          campo: CampoFormulario.quantidade);
    }

    final item = await _pedidos.buscarItem(idPedido, idItem);
    if (item == null) {
      throw const RegraNegocioException('Este item não está mais disponível.');
    }
    if (quantidade > item.quantidadeRestante) {
      throw RegraNegocioException(
          mensagemQuantidadeExcedente(item.quantidadeRestante),
          campo: CampoFormulario.quantidade);
    }

    if (item.exigeValidade) {
      if (dataValidade == null) {
        throw const RegraNegocioException(
            'Informe a data de validade do alimento.',
            campo: CampoFormulario.validade);
      }
      final hoje = _relogio();
      final amanha = DateTime(hoje.year, hoje.month, hoje.day + 1);
      if (dataValidade.isBefore(amanha)) {
        throw const RegraNegocioException(
            'A data de validade precisa ser futura.',
            campo: CampoFormulario.validade);
      }
    }

    final registrada = await _doacoes.registrar(Doacao(
      id: '',
      idPedido: idPedido,
      idItem: idItem,
      nomeDoador: nome,
      telefoneDoador: telefone,
      quantidade: quantidade,
      dataValidade: item.exigeValidade ? dataValidade : null,
    ));

    await _encerrarSeAtendido(idPedido);
    return registrada;
  }

  Future<void> marcarRecebida(Doacao doacao) async {
    _exigirPrometida(doacao);
    await _doacoes.marcarRecebida(doacao.id);
  }

  Future<void> cancelar(Doacao doacao) async {
    _exigirPrometida(doacao);
    await _doacoes.cancelar(doacao);
  }

  Stream<List<Doacao>> doacoesDoPedido(String idPedido) =>
      _doacoes.observarPorPedido(idPedido);

  /// Um pedido está atendido quando todos os itens chegaram a saldo zero.
  static bool pedidoFoiAtendido(List<ItemPedido> itens) =>
      itens.isNotEmpty && itens.every((i) => i.completo);

  Future<void> _encerrarSeAtendido(String idPedido) async {
    final itens = await _pedidos.listarItens(idPedido);
    if (pedidoFoiAtendido(itens)) {
      await _pedidos.atualizarStatus(idPedido, StatusPedido.atendido);
    }
  }

  void _exigirPrometida(Doacao doacao) {
    if (doacao.status != StatusDoacao.prometida) {
      throw const RegraNegocioException(
          'Só é possível alterar doações com status "prometida".');
    }
  }
}
