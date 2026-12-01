enum StatusPedido { aberto, atendido, encerrado }

enum StatusDoacao { prometida, recebida, cancelada }

enum CategoriaItem {
  alimento('Alimento'),
  roupa('Roupa'),
  higiene('Higiene'),
  outros('Outros');

  const CategoriaItem(this.rotulo);

  /// Texto exibido ao usuário (formulário de pedido e filtro da lista).
  final String rotulo;
}
