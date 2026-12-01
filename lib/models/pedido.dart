import 'enums.dart';

class Pedido {
  const Pedido({
    required this.id,
    required this.idInstituicao,
    required this.titulo,
    this.descricao,
    this.dataCriacao,
    this.dataLimite,
    this.status = StatusPedido.aberto,
  });

  final String id;
  final String idInstituicao;
  final String titulo;
  final String? descricao;
  final DateTime? dataCriacao;
  final DateTime? dataLimite;
  final StatusPedido status;

  factory Pedido.fromMap(String id, Map<String, dynamic> m) => Pedido(
        id: id,
        idInstituicao: m['id_instituicao'] as String,
        titulo: m['titulo'] as String,
        descricao: m['descricao'] as String?,
        dataCriacao: m['data_criacao'] as DateTime?,
        dataLimite: m['data_limite'] as DateTime?,
        status: StatusPedido.values.byName(m['status'] as String),
      );

  Map<String, dynamic> toMap() => {
        'id_instituicao': idInstituicao,
        'titulo': titulo,
        'descricao': descricao,
        'data_criacao': dataCriacao,
        'data_limite': dataLimite,
        'status': status.name,
      };
}
