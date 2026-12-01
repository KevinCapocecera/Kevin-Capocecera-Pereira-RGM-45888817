import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/enums.dart';
import '../../models/item_pedido.dart';
import '../../models/pedido.dart';
import '../pedido_repository.dart';
import 'conversores.dart';

class FirestorePedidoRepository implements PedidoRepository {
  FirestorePedidoRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _pedidos =>
      _db.collection('pedidos');

  CollectionReference<Map<String, dynamic>> _itens(String idPedido) =>
      _pedidos.doc(idPedido).collection('itens');

  @override
  Stream<List<Pedido>> observarAbertos({int limite = 10}) => _pedidos
      .where('status', isEqualTo: StatusPedido.aberto.name)
      .orderBy('data_criacao', descending: true)
      .limit(limite)
      .snapshots()
      .map((s) => s.docs
          .map((d) => Pedido.fromMap(d.id, converterDatas(d.data())))
          .toList());

  @override
  Stream<List<Pedido>> observarDaInstituicao(String idInstituicao) => _pedidos
          .where('id_instituicao', isEqualTo: idInstituicao)
          .snapshots()
          .map((s) {
        // Ordenação no aparelho: evita um índice composto extra no Firestore.
        final lista = s.docs
            .map((d) => Pedido.fromMap(d.id, converterDatas(d.data())))
            .toList();
        lista.sort((a, b) => (b.dataCriacao ?? DateTime(0))
            .compareTo(a.dataCriacao ?? DateTime(0)));
        return lista;
      });

  @override
  Stream<List<ItemPedido>> observarItens(String idPedido) =>
      _itens(idPedido).snapshots().map((s) =>
          s.docs.map((d) => ItemPedido.fromMap(d.id, d.data())).toList());

  @override
  Future<ItemPedido?> buscarItem(String idPedido, String idItem) async {
    final doc = await _itens(idPedido).doc(idItem).get();
    final dados = doc.data();
    return dados == null ? null : ItemPedido.fromMap(doc.id, dados);
  }

  @override
  Future<List<ItemPedido>> listarItens(String idPedido) async {
    final snap = await _itens(idPedido).get();
    return snap.docs.map((d) => ItemPedido.fromMap(d.id, d.data())).toList();
  }

  @override
  Future<String> criar(Pedido pedido, List<ItemPedido> itens) async {
    final pedidoRef = _pedidos.doc();
    final lote = _db.batch();
    lote.set(pedidoRef,
        pedido.toMap()..['data_criacao'] = FieldValue.serverTimestamp());
    for (final item in itens) {
      lote.set(_itens(pedidoRef.id).doc(),
          item.toMap()..['id_pedido'] = pedidoRef.id);
    }
    await lote.commit();
    return pedidoRef.id;
  }

  @override
  Future<void> atualizarStatus(String idPedido, StatusPedido status) =>
      _pedidos.doc(idPedido).update({'status': status.name});
}
