abstract class AuthRepository {
  String? get uidAtual;

  /// Retorna o UID da conta criada.
  Future<String> cadastrar(String email, String senha);
  Future<String> entrar(String email, String senha);
  Future<void> sair();

  /// Envia link de redefinição de senha. Não revela se o e-mail existe.
  Future<void> redefinirSenha(String email);
}
