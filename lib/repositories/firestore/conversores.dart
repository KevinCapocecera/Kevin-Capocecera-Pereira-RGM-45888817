import 'package:cloud_firestore/cloud_firestore.dart';

/// Converte Timestamp do Firestore em DateTime, mantendo os modelos
/// livres de dependência do banco.
Map<String, dynamic> converterDatas(Map<String, dynamic> dados) => dados.map(
      (chave, valor) =>
          MapEntry(chave, valor is Timestamp ? valor.toDate() : valor),
    );
