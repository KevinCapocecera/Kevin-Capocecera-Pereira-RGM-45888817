import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/excecoes.dart';
import '../../services/instituicao_service.dart';
import '../../widgets/aviso_erro.dart';
import 'painel_instituicao_screen.dart';

/// Cadastro da instituição (RF01). A senha vai direto ao Firebase Authentication
/// e nunca é gravada no Firestore (RNF01).
class CadastroInstituicaoScreen extends StatefulWidget {
  const CadastroInstituicaoScreen({super.key});

  @override
  State<CadastroInstituicaoScreen> createState() =>
      _CadastroInstituicaoScreenState();
}

class _CadastroInstituicaoScreenState extends State<CadastroInstituicaoScreen> {
  final _nome = TextEditingController();
  final _responsavel = TextEditingController();
  final _telefone = TextEditingController();
  final _endereco = TextEditingController();
  final _horario = TextEditingController();
  final _descricao = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();

  bool _enviando = false;
  RegraNegocioException? _erroCampo;
  String? _erroGeral;

  @override
  void dispose() {
    for (final c in [
      _nome,
      _responsavel,
      _telefone,
      _endereco,
      _horario,
      _descricao,
      _email,
      _senha
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _erroDe(CampoFormulario campo) =>
      _erroCampo?.campo == campo ? _erroCampo!.mensagem : null;

  Future<void> _cadastrar() async {
    setState(() {
      _enviando = true;
      _erroCampo = null;
      _erroGeral = null;
    });
    try {
      await context.read<InstituicaoService>().cadastrar(
            email: _email.text,
            senha: _senha.text,
            nome: _nome.text,
            responsavel: _responsavel.text,
            telefone: _telefone.text,
            enderecoEntrega: _endereco.text,
            horarioEntrega: _horario.text,
            descricao: _descricao.text.trim().isEmpty ? null : _descricao.text,
          );
      if (!mounted) return;
      // Volta à lista e abre o painel, sem deixar login/cadastro na pilha.
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const PainelInstituicaoScreen()),
        (rota) => rota.isFirst,
      );
    } on RegraNegocioException catch (e) {
      setState(() {
        if (e.campo == CampoFormulario.geral) {
          _erroGeral = e.mensagem;
        } else {
          _erroCampo = e;
        }
      });
    } catch (_) {
      setState(() => _erroGeral =
          'Não foi possível concluir o cadastro. Verifique sua internet e tente novamente.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  Widget _campo(
    TextEditingController controller,
    String rotulo, {
    TextInputType? teclado,
    String? ajuda,
    String? erro,
    bool obrigatorio = true,
    int maxLength = 80,
    int linhas = 1,
    bool oculto = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        keyboardType: teclado,
        obscureText: oculto,
        maxLength: maxLength,
        minLines: linhas,
        maxLines: oculto ? 1 : linhas,
        textInputAction:
            linhas > 1 ? TextInputAction.newline : TextInputAction.next,
        decoration: InputDecoration(
          labelText: obrigatorio ? '$rotulo *' : rotulo,
          helperText: ajuda,
          errorText: erro,
          counterText: '',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Cadastrar instituição')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
              'Campos com * são obrigatórios. Endereço e horário serão mostrados aos '
              'doadores para que saibam onde entregar.'),
          const SizedBox(height: 20),
          Text('Dados da instituição',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _campo(_nome, 'Nome da instituição'),
          _campo(_responsavel, 'Nome do responsável'),
          _campo(_telefone, 'Telefone',
              teclado: TextInputType.phone, ajuda: 'Com DDD', maxLength: 20),
          _campo(_endereco, 'Endereço de entrega',
              ajuda: 'Ex.: Rua das Flores, 120', maxLength: 120),
          _campo(_horario, 'Horário de entrega',
              ajuda: 'Ex.: Segunda a sexta, das 9h às 17h'),
          _campo(_descricao, 'Descrição',
              obrigatorio: false, maxLength: 300, linhas: 3),
          const SizedBox(height: 8),
          Text('Acesso', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _campo(_email, 'E-mail',
              teclado: TextInputType.emailAddress,
              erro: _erroDe(CampoFormulario.email),
              maxLength: 120),
          _campo(_senha, 'Senha',
              oculto: true,
              ajuda: 'Mínimo de 8 caracteres, com letras e números',
              erro: _erroDe(CampoFormulario.senha),
              maxLength: 128),
          if (_erroGeral != null) ...[
            AvisoErro(mensagem: _erroGeral!),
            const SizedBox(height: 16),
          ],
          FilledButton(
            onPressed: _enviando ? null : _cadastrar,
            child: Text(_enviando ? 'Cadastrando...' : 'Cadastrar'),
          ),
        ],
      ),
    );
  }
}
