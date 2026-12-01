import '../core/excecoes.dart';
import '../core/validacao.dart';
import '../models/enums.dart';
import '../models/item_pedido.dart';
import '../models/pedido.dart';
import '../repositories/auth_repository.dart';
import '../repositories/instituicao_repository.dart';
import '../repositories/pedido_repository.dart';

/// Dados de um item informados pela instituição ao publicar um pedido.
class NovoItem {
  const NovoItem({
    required this.nome,
    required this.categoria,
    required this.unidade,
    required this.quantidade,
  });

  final String nome;
  final CategoriaItem categoria;
  final String unidade;
  final int quantidade;
}

/// Regras de negócio dos pedidos (RF02 e RF03).
class PedidoService {
  PedidoService(this._pedidos, this._instituicoes, this._auth);

  final PedidoRepository _pedidos;
  final InstituicaoRepository _instituicoes;
  final AuthRepository _auth;

  Stream<List<Pedido>> pedidosAbertos({int limite = 10}) =>
      _pedidos.observarAbertos(limite: limite);

  /// Pedidos da instituição logada, para o painel (RF02/RF05).
  Stream<List<Pedido>> meusPedidos() {
    final uid = _auth.uidAtual;
    if (uid == null) {
      return Stream.error(const RegraNegocioException(
          'Entre com a conta da instituição para ver seus pedidos.'));
    }
    return _pedidos.observarDaInstituicao(uid);
  }

  Stream<List<ItemPedido>> itensDoPedido(String idPedido) =>
      _pedidos.observarItens(idPedido);

  /// Filtro por categoria (RF06): o pedido aparece se tiver ao menos um item
  /// da categoria escolhida ainda em falta. Sem categoria, mostra todos.
  static bool atendeFiltro(
    List<ItemPedido> itens,
    CategoriaItem? categoria,
  ) =>
      categoria == null ||
      itens.any((i) => i.categoria == categoria && !i.completo);

  Future<String> publicar({
    required String titulo,
    String? descricao,
    DateTime? dataLimite,
    required List<NovoItem> itens,
  }) async {
    final uid = _auth.uidAtual;
    if (uid == null) {
      throw const RegraNegocioException(
          'Entre com a conta da instituição para publicar pedidos.');
    }
    final instituicao = await _instituicoes.buscar(uid);
    if (instituicao == null || !instituicao.ativa) {
      throw const RegraNegocioException(
          'Somente instituições ativas podem publicar pedidos.');
    }

    final tituloLimpo = titulo.trim();
    if (tituloLimpo.isEmpty || tituloLimpo.length > tamanhoMaximoTexto) {
      throw const RegraNegocioException(
          'Informe um título com até 80 caracteres.',
          campo: CampoFormulario.titulo);
    }
    if (itens.isEmpty) {
      throw const RegraNegocioException(
          'Adicione pelo menos um item ao pedido.',
          campo: CampoFormulario.itens);
    }
    for (final item in itens) {
      if (item.nome.trim().isEmpty || item.unidade.trim().isEmpty) {
        throw const RegraNegocioException(
            'Preencha o nome e a unidade de todos os itens.',
            campo: CampoFormulario.itens);
      }
      if (item.quantidade <= 0) {
        throw RegraNegocioException(
            'A quantidade de "${item.nome.trim()}" deve ser maior que zero.',
            campo: CampoFormulario.itens);
      }
    }

    final pedido = Pedido(
      id: '',
      idInstituicao: uid,
      titulo: tituloLimpo,
      descricao: descricao?.trim(),
      dataLimite: dataLimite,
    );
    final itensPedido = itens
        .map((n) => ItemPedido(
              id: '',
              idPedido: '',
              nomeItem: n.nome.trim(),
              categoria: n.categoria,
              unidade: n.unidade.trim(),
              quantidadeNecessaria: n.quantidade,
              quantidadeRestante: n.quantidade, // saldo inicial = necessário
            ))
        .toList();

    return _pedidos.criar(pedido, itensPedido);
  }

  /// Encerramento manual pela instituição. Pedidos já encerrados não mudam.
  Future<void> encerrar(Pedido pedido) async {
    if (_auth.uidAtual != pedido.idInstituicao) {
      throw const RegraNegocioException(
          'Somente a instituição dona pode encerrar este pedido.');
    }
    if (pedido.status == StatusPedido.encerrado) {
      throw const RegraNegocioException('Este pedido já está encerrado.');
    }
    await _pedidos.atualizarStatus(pedido.id, StatusPedido.encerrado);
  }
}
