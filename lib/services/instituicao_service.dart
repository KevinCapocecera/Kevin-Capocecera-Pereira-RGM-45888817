import '../core/excecoes.dart';
import '../core/validacao.dart';
import '../models/instituicao.dart';
import '../repositories/auth_repository.dart';
import '../repositories/instituicao_repository.dart';

/// Cadastro, login e dados das instituições (RF01).
class InstituicaoService {
  InstituicaoService(this._instituicoes, this._auth);

  final InstituicaoRepository _instituicoes;
  final AuthRepository _auth;

  String? get uidLogado => _auth.uidAtual;

  Future<Instituicao?> buscar(String id) => _instituicoes.buscar(id);

  Future<Instituicao> cadastrar({
    required String email,
    required String senha,
    required String nome,
    required String responsavel,
    required String telefone,
    required String enderecoEntrega,
    required String horarioEntrega,
    String? descricao,
  }) async {
    if (!emailValido(email)) {
      throw const RegraNegocioException('Informe um e-mail válido.',
          campo: CampoFormulario.email);
    }
    if (!senhaForte(senha)) {
      throw const RegraNegocioException(
          'A senha deve ter pelo menos 8 caracteres, com letras e números.',
          campo: CampoFormulario.senha);
    }
    final obrigatorios = [
      nome,
      responsavel,
      telefone,
      enderecoEntrega,
      horarioEntrega
    ];
    if (obrigatorios.any((c) => c.trim().isEmpty)) {
      throw const RegraNegocioException(
          'Preencha todos os campos obrigatórios.');
    }

    final uid = await _auth.cadastrar(email.trim(), senha);
    final instituicao = Instituicao(
      id: uid,
      nome: nome.trim(),
      responsavel: responsavel.trim(),
      email: email.trim(),
      telefone: somenteDigitos(telefone),
      enderecoEntrega: enderecoEntrega.trim(),
      horarioEntrega: horarioEntrega.trim(),
      descricao: descricao?.trim(),
    );
    await _instituicoes.salvar(instituicao);
    return instituicao;
  }

  Future<void> entrar(String email, String senha) async {
    if (email.trim().isEmpty || senha.isEmpty) {
      throw const RegraNegocioException('Informe e-mail e senha.');
    }
    await _auth.entrar(email.trim(), senha);
  }

  Future<void> sair() => _auth.sair();

  Future<void> redefinirSenha(String email) async {
    if (!emailValido(email)) {
      throw const RegraNegocioException('Informe um e-mail válido.',
          campo: CampoFormulario.email);
    }
    await _auth.redefinirSenha(email.trim());
  }
}
