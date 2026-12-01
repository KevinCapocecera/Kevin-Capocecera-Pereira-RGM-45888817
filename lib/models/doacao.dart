import 'enums.dart';

class Doacao {
  const Doacao({
    required this.id,
    required this.idPedido,
    required this.idItem,
    required this.nomeDoador,
    required this.telefoneDoador,
    required this.quantidade,
    this.dataValidade,
    this.dataRegistro,
    this.status = StatusDoacao.prometida,
  });

  final String id;
  final String idPedido;
  final String idItem;
  final String nomeDoador;
  final String telefoneDoador;
  final int quantidade;
  final DateTime? dataValidade;
  final DateTime? dataRegistro;
  final StatusDoacao status;

  Doacao copyWith({String? id, StatusDoacao? status}) => Doacao(
        id: id ?? this.id,
        idPedido: idPedido,
        idItem: idItem,
        nomeDoador: nomeDoador,
        telefoneDoador: telefoneDoador,
        quantidade: quantidade,
        dataValidade: dataValidade,
        dataRegistro: dataRegistro,
        status: status ?? this.status,
      );

  factory Doacao.fromMap(String id, Map<String, dynamic> m) => Doacao(
        id: id,
        idPedido: m['id_pedido'] as String,
        idItem: m['id_item'] as String,
        nomeDoador: m['nome_doador'] as String,
        telefoneDoador: m['telefone_doador'] as String,
        quantidade: (m['quantidade'] as num).toInt(),
        dataValidade: m['data_validade'] as DateTime?,
        dataRegistro: m['data_registro'] as DateTime?,
        status: StatusDoacao.values.byName(m['status'] as String),
      );

  /// Coleta apenas nome e telefone do doador (minimização de dados / LGPD).
  Map<String, dynamic> toMap() => {
        'id_pedido': idPedido,
        'id_item': idItem,
        'nome_doador': nomeDoador,
        'telefone_doador': telefoneDoador,
        'quantidade': quantidade,
        'data_validade': dataValidade,
        'status': status.name,
      };
}
