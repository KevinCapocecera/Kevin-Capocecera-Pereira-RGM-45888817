import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/excecoes.dart';
import '../../models/doacao.dart';
import '../../models/enums.dart';
import '../doacao_repository.dart';
import 'conversores.dart';

class FirestoreDoacaoRepository implements DoacaoRepository {
  FirestoreDoacaoRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _doacoes =>
      _db.collection('doacoes');

  DocumentReference<Map<String, dynamic>> _pedidoRef(String idPedido) =>
      _db.collection('pedidos').doc(idPedido);

  DocumentReference<Map<String, dynamic>> _itemRef(
          String idPedido, String idItem) =>
      _pedidoRef(idPedido).collection('itens').doc(idItem);

  @override
  Future<Doacao> registrar(Doacao doacao) async {
    final itemRef = _itemRef(doacao.idPedido, doacao.idItem);
    final doacaoRef = _doacoes.doc();

    await _db.runTransaction((tx) async {
      final itemSnap = await tx.get(itemRef);
      final dados = itemSnap.data();
      if (dados == null) {
        throw const RegraNegocioException(
            'Este item não está mais disponível.');
      }
      final restante = (dados['quantidade_restante'] as num).toInt();
      // Revalida dentro da transação: outra pessoa pode ter doado no meio tempo.
      if (doacao.quantidade > restante) {
        throw RegraNegocioException(
          mensagemQuantidadeExcedente(restante),
          campo: CampoFormulario.quantidade,
        );
      }
      tx.update(itemRef, {'quantidade_restante': restante - doacao.quantidade});
      tx.set(doacaoRef,
          doacao.toMap()..['data_registro'] = FieldValue.serverTimestamp());
    });

    return doacao.copyWith(id: doacaoRef.id);
  }

  @override
  Future<void> marcarRecebida(String idDoacao) =>
      _doacoes.doc(idDoacao).update({'status': StatusDoacao.recebida.name});

  @override
  Future<void> cancelar(Doacao doacao) async {
    final doacaoRef = _doacoes.doc(doacao.id);
    final itemRef = _itemRef(doacao.idPedido, doacao.idItem);
    final pedidoRef = _pedidoRef(doacao.idPedido);

    await _db.runTransaction((tx) async {
      final doacaoSnap = await tx.get(doacaoRef);
      final itemSnap = await tx.get(itemRef);
      final pedidoSnap = await tx.get(pedidoRef);

      if (doacaoSnap.data()?['status'] != StatusDoacao.prometida.name) {
        throw const RegraNegocioException(
            'Só é possível cancelar doações prometidas.');
      }
      final restante = (itemSnap.data()!['quantidade_restante'] as num).toInt();

      tx.update(doacaoRef, {'status': StatusDoacao.cancelada.name});
      tx.update(itemRef, {'quantidade_restante': restante + doacao.quantidade});
      if (pedidoSnap.data()?['status'] == StatusPedido.atendido.name) {
        tx.update(pedidoRef, {'status': StatusPedido.aberto.name});
      }
    });
  }

  @override
  Stream<List<Doacao>> observarPorPedido(String idPedido) =>
      _doacoes.where('id_pedido', isEqualTo: idPedido).snapshots().map((s) {
        final lista = s.docs
            .map((d) => Doacao.fromMap(d.id, converterDatas(d.data())))
            .toList();
        lista.sort((a, b) => (b.dataRegistro ?? DateTime(0))
            .compareTo(a.dataRegistro ?? DateTime(0)));
        return lista;
      });
}
