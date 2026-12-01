/// Campos do formulário de doação, usados para mostrar o erro junto ao campo certo.
enum CampoFormulario {
  quantidade,
  nome,
  telefone,
  validade,
  titulo,
  itens,
  email,
  senha,
  geral
}

/// Erro de regra de negócio, com mensagem pronta para ser exibida ao usuário
/// (sem detalhes técnicos, conforme RNF02).
class RegraNegocioException implements Exception {
  const RegraNegocioException(this.mensagem,
      {this.campo = CampoFormulario.geral});

  final String mensagem;
  final CampoFormulario campo;

  @override
  String toString() => mensagem;
}

String mensagemQuantidadeExcedente(int restante) =>
    'Quantidade maior que o necessário. Informe até $restante unidades.';
