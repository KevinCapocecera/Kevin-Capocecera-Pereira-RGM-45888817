import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/instituicao.dart';
import '../instituicao_repository.dart';

class FirestoreInstituicaoRepository implements InstituicaoRepository {
  FirestoreInstituicaoRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _colecao =>
      _db.collection('instituicoes');

  @override
  Future<Instituicao?> buscar(String id) async {
    final doc = await _colecao.doc(id).get();
    final dados = doc.data();
    return dados == null ? null : Instituicao.fromMap(doc.id, dados);
  }

  @override
  Future<void> salvar(Instituicao instituicao) =>
      _colecao.doc(instituicao.id).set(
            instituicao.toMap()
              ..['data_cadastro'] = FieldValue.serverTimestamp(),
            SetOptions(merge: true),
          );
}
