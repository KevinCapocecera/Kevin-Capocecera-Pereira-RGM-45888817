import '../models/instituicao.dart';

abstract class InstituicaoRepository {
  Future<Instituicao?> buscar(String id);
  Future<void> salvar(Instituicao instituicao);
}
