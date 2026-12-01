class Instituicao {
  const Instituicao({
    required this.id,
    required this.nome,
    required this.responsavel,
    required this.email,
    required this.telefone,
    required this.enderecoEntrega,
    required this.horarioEntrega,
    this.descricao,
    this.ativa = true,
  });

  /// Igual ao UID do Firebase Authentication.
  final String id;
  final String nome;
  final String responsavel;
  final String email;
  final String telefone;
  final String enderecoEntrega;
  final String horarioEntrega;
  final String? descricao;
  final bool ativa;

  factory Instituicao.fromMap(String id, Map<String, dynamic> m) => Instituicao(
        id: id,
        nome: m['nome'] as String,
        responsavel: m['responsavel'] as String,
        email: m['email'] as String,
        telefone: m['telefone'] as String,
        enderecoEntrega: m['endereco_entrega'] as String,
        horarioEntrega: m['horario_entrega'] as String,
        descricao: m['descricao'] as String?,
        ativa: (m['status'] ?? 'ativa') == 'ativa',
      );

  /// Não há campo de senha: as credenciais ficam no Firebase Authentication.
  Map<String, dynamic> toMap() => {
        'nome': nome,
        'responsavel': responsavel,
        'email': email,
        'telefone': telefone,
        'endereco_entrega': enderecoEntrega,
        'horario_entrega': horarioEntrega,
        'descricao': descricao,
        'status': ativa ? 'ativa' : 'inativa',
      };
}
