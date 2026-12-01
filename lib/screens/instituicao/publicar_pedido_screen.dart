import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/excecoes.dart';
import '../../core/tema.dart';
import '../../models/enums.dart';
import '../../services/pedido_service.dart';
import '../../widgets/aviso_erro.dart';

/// Publicação de um pedido com sua lista de itens (RF02).
class PublicarPedidoScreen extends StatefulWidget {
  const PublicarPedidoScreen({super.key});

  @override
  State<PublicarPedidoScreen> createState() => _PublicarPedidoScreenState();
}

/// Campos editáveis de um item enquanto o formulário está aberto.
class _ItemFormulario {
  final nome = TextEditingController();
  final unidade = TextEditingController(text: 'unidades');
  final quantidade = TextEditingController();
  CategoriaItem categoria = CategoriaItem.alimento;

  void dispose() {
    nome.dispose();
    unidade.dispose();
    quantidade.dispose();
  }

  NovoItem paraNovoItem() => NovoItem(
        nome: nome.text,
        categoria: categoria,
        unidade: unidade.text,
        quantidade: int.tryParse(quantidade.text.trim()) ?? 0,
      );
}

String rotuloCategoria(CategoriaItem c) => switch (c) {
      CategoriaItem.alimento => 'Alimento',
      CategoriaItem.roupa => 'Roupa',
      CategoriaItem.higiene => 'Higiene',
      CategoriaItem.outros => 'Outros',
    };

class _PublicarPedidoScreenState extends State<PublicarPedidoScreen> {
  final _titulo = TextEditingController();
  final _descricao = TextEditingController();
  final List<_ItemFormulario> _itens = [_ItemFormulario()];
  DateTime? _dataLimite;

  bool _enviando = false;
  RegraNegocioException? _erroCampo;
  String? _erroGeral;

  @override
  void dispose() {
    _titulo.dispose();
    _descricao.dispose();
    for (final i in _itens) {
      i.dispose();
    }
    super.dispose();
  }

  String? _erroDe(CampoFormulario campo) =>
      _erroCampo?.campo == campo ? _erroCampo!.mensagem : null;

  Future<void> _escolherDataLimite() async {
    final hoje = DateTime.now();
    final data = await showDatePicker(
      context: context,
      initialDate: _dataLimite ?? hoje.add(const Duration(days: 30)),
      firstDate: hoje,
      lastDate: DateTime(hoje.year + 1, hoje.month, hoje.day),
      helpText: 'Data limite do pedido',
    );
    if (data != null) setState(() => _dataLimite = data);
  }

  void _removerItem(int indice) {
    final removido = _itens[indice];
    setState(() => _itens.removeAt(indice));
    // Libera os controladores só depois que os campos saírem da tela.
    WidgetsBinding.instance.addPostFrameCallback((_) => removido.dispose());
  }

  Future<void> _publicar() async {
    setState(() {
      _enviando = true;
      _erroCampo = null;
      _erroGeral = null;
    });
    try {
      await context.read<PedidoService>().publicar(
            titulo: _titulo.text,
            descricao: _descricao.text.trim().isEmpty ? null : _descricao.text,
            dataLimite: _dataLimite,
            itens: _itens.map((i) => i.paraNovoItem()).toList(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Pedido publicado! Ele já aparece para os doadores.')),
      );
      Navigator.of(context).pop();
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
          'Não foi possível publicar o pedido. Verifique sua internet e tente novamente.');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final limite = _dataLimite;
    final erroItens = _erroDe(CampoFormulario.itens);
    return Scaffold(
      appBar: AppBar(title: const Text('Novo pedido')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _titulo,
            maxLength: 80,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'Título do pedido *',
              helperText: 'Ex.: Cestas para o inverno',
              errorText: _erroDe(CampoFormulario.titulo),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _descricao,
            maxLength: 300,
            minLines: 2,
            maxLines: 4,
            decoration:
                const InputDecoration(labelText: 'Descrição (opcional)'),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _escolherDataLimite,
            icon: const Icon(Icons.event),
            label: Text(limite == null
                ? 'Definir data limite (opcional)'
                : 'Data limite: ${limite.day.toString().padLeft(2, '0')}/'
                    '${limite.month.toString().padLeft(2, '0')}/${limite.year}'),
          ),
          if (limite != null)
            TextButton(
              onPressed: () => setState(() => _dataLimite = null),
              child: const Text('Remover data limite'),
            ),
          const SizedBox(height: 20),
          Text('Itens necessários',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 4),
          const Text(
              'Informe cada produto e a quantidade total que a instituição precisa.'),
          const SizedBox(height: 12),
          for (var i = 0; i < _itens.length; i++)
            _CartaoItem(
              key: ObjectKey(_itens[i]),
              numero: i + 1,
              item: _itens[i],
              aoMudarCategoria: (c) => setState(() => _itens[i].categoria = c),
              aoRemover: _itens.length > 1 ? () => _removerItem(i) : null,
            ),
          if (erroItens != null) ...[
            AvisoErro(mensagem: erroItens),
            const SizedBox(height: 12),
          ],
          OutlinedButton.icon(
            onPressed: () => setState(() => _itens.add(_ItemFormulario())),
            icon: const Icon(Icons.add),
            label: const Text('Adicionar outro item'),
          ),
          const SizedBox(height: 24),
          if (_erroGeral != null) ...[
            AvisoErro(mensagem: _erroGeral!),
            const SizedBox(height: 16),
          ],
          FilledButton(
            onPressed: _enviando ? null : _publicar,
            child: Text(_enviando ? 'Publicando...' : 'Publicar pedido'),
          ),
        ],
      ),
    );
  }
}

class _CartaoItem extends StatelessWidget {
  const _CartaoItem({
    super.key,
    required this.numero,
    required this.item,
    required this.aoMudarCategoria,
    this.aoRemover,
  });

  final int numero;
  final _ItemFormulario item;
  final ValueChanged<CategoriaItem> aoMudarCategoria;
  final VoidCallback? aoRemover;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Item $numero',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                ),
                if (aoRemover != null)
                  TextButton.icon(
                    style:
                        TextButton.styleFrom(foregroundColor: Cores.vermelho),
                    onPressed: aoRemover,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Remover'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: item.nome,
              maxLength: 80,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nome do item *',
                helperText: 'Ex.: Arroz 5 kg, Cobertor, Sabonete',
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<CategoriaItem>(
              initialValue: item.categoria,
              decoration: const InputDecoration(labelText: 'Categoria *'),
              items: [
                for (final c in CategoriaItem.values)
                  DropdownMenuItem(value: c, child: Text(rotuloCategoria(c))),
              ],
              onChanged: (c) {
                if (c != null) aoMudarCategoria(c);
              },
            ),
            if (item.categoria == CategoriaItem.alimento)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text('O doador informará a data de validade.',
                    style: TextStyle(color: Cores.textoSecundario)),
              ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    controller: item.quantidade,
                    keyboardType: TextInputType.number,
                    decoration:
                        const InputDecoration(labelText: 'Quantidade *'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: item.unidade,
                    maxLength: 20,
                    decoration: const InputDecoration(
                      labelText: 'Unidade *',
                      helperText: 'unidades, kg, pacotes',
                      counterText: '',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
