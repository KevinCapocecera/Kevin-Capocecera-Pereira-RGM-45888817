import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/excecoes.dart';
import '../../services/instituicao_service.dart';
import '../../widgets/aviso_erro.dart';
import 'cadastro_instituicao_screen.dart';
import 'painel_instituicao_screen.dart';

/// Login da instituição (RF01 / RNF01).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _enviando = false;
  bool _senhaVisivel = false;
  String? _erro;
  String? _aviso;

  @override
  void dispose() {
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    setState(() {
      _enviando = true;
      _erro = null;
      _aviso = null;
    });
    try {
      await context.read<InstituicaoService>().entrar(_email.text, _senha.text);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const PainelInstituicaoScreen()),
      );
    } on RegraNegocioException catch (e) {
      setState(() => _erro = e.mensagem);
    } catch (_) {
      setState(() => _erro =
          'Não foi possível entrar. Verifique sua internet e tente novamente.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Future<void> _esqueciSenha() async {
    setState(() {
      _erro = null;
      _aviso = null;
    });
    try {
      await context.read<InstituicaoService>().redefinirSenha(_email.text);
      if (!mounted) return;
      setState(() => _aviso =
          'Se este e-mail estiver cadastrado, você receberá um link para criar uma nova senha.');
    } on RegraNegocioException catch (e) {
      if (!mounted) return;
      setState(() => _erro = e.campo == CampoFormulario.email
          ? 'Digite seu e-mail no campo acima e toque de novo em "Esqueci minha senha".'
          : e.mensagem);
    } catch (_) {
      if (!mounted) return;
      setState(
          () => _erro = 'Não foi possível enviar o link. Tente novamente.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Área da instituição')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Entrar', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          const Text(
              'Use o e-mail e a senha cadastrados pela sua instituição.'),
          const SizedBox(height: 24),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'E-mail'),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _senha,
            obscureText: !_senhaVisivel,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _enviando ? null : _entrar(),
            decoration: InputDecoration(
              labelText: 'Senha',
              suffixIcon: IconButton(
                tooltip: _senhaVisivel ? 'Ocultar senha' : 'Mostrar senha',
                icon: Icon(
                    _senhaVisivel ? Icons.visibility_off : Icons.visibility),
                onPressed: () => setState(() => _senhaVisivel = !_senhaVisivel),
              ),
            ),
          ),
          if (_erro != null) ...[
            const SizedBox(height: 16),
            AvisoErro(mensagem: _erro!),
          ],
          if (_aviso != null) ...[
            const SizedBox(height: 16),
            Semantics(liveRegion: true, child: Text(_aviso!)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _enviando ? null : _entrar,
            child: Text(_enviando ? 'Entrando...' : 'Entrar'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _enviando ? null : _esqueciSenha,
            child: const Text('Esqueci minha senha'),
          ),
          const Divider(height: 32),
          const Text('Sua instituição ainda não tem conta?',
              textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: _enviando
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const CadastroInstituicaoScreen(),
                    )),
            child: const Text('Cadastrar instituição'),
          ),
        ],
      ),
    );
  }
}
