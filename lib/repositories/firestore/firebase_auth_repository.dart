import 'package:firebase_auth/firebase_auth.dart';

import '../../core/excecoes.dart';
import '../auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  String? get uidAtual => _auth.currentUser?.uid;

  @override
  Future<String> cadastrar(String email, String senha) => _executar(() async {
        final cred = await _auth.createUserWithEmailAndPassword(
            email: email, password: senha);
        return cred.user!.uid;
      });

  @override
  Future<String> entrar(String email, String senha) => _executar(() async {
        final cred = await _auth.signInWithEmailAndPassword(
            email: email, password: senha);
        return cred.user!.uid;
      });

  @override
  Future<void> sair() => _auth.signOut();

  @override
  Future<void> redefinirSenha(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'network-request-failed') {
        throw const RegraNegocioException(
            'Sem conexão. Verifique sua internet e tente novamente.');
      }
      // Demais erros (ex.: e-mail não cadastrado) são ignorados para não revelar
      // quais e-mails existem no sistema (OWASP A07).
    }
  }

  /// Traduz erros técnicos do Firebase em mensagens amigáveis (RNF01/RNF02).
  Future<T> _executar<T>(Future<T> Function() acao) async {
    try {
      return await acao();
    } on FirebaseAuthException catch (e) {
      switch (e.code) {
        case 'email-already-in-use':
          throw const RegraNegocioException('E-mail já cadastrado.',
              campo: CampoFormulario.email);
        case 'too-many-requests':
          throw const RegraNegocioException(
              'Muitas tentativas seguidas. Aguarde alguns minutos e tente novamente.');
        case 'network-request-failed':
          throw const RegraNegocioException(
              'Sem conexão. Verifique sua internet e tente novamente.');
        default:
          // Mensagem genérica: não revela se o erro foi no e-mail ou na senha.
          throw const RegraNegocioException('E-mail ou senha inválidos.');
      }
    }
  }
}
