import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:solidariedade_conectada/core/excecoes.dart';
import 'package:solidariedade_conectada/models/doacao.dart';
import 'package:solidariedade_conectada/models/enums.dart';
import 'package:solidariedade_conectada/models/item_pedido.dart';
import 'package:solidariedade_conectada/repositories/doacao_repository.dart';
import 'package:solidariedade_conectada/repositories/pedido_repository.dart';
import 'package:solidariedade_conectada/services/doacao_service.dart';

class MockDoacaoRepository extends Mock implements DoacaoRepository {}

class MockPedidoRepository extends Mock implements PedidoRepository {}

class FakeDoacao extends Fake implements Doacao {}

ItemPedido criarItem(
        {int restante = 12, CategoriaItem categoria = CategoriaItem.roupa}) =>
    ItemPedido(
      id: 'i1',
      idPedido: 'p1',
      nomeItem: 'Cobertor',
      categoria: categoria,
      unidade: 'unidades',
      quantidadeNecessaria: 12,
      quantidadeRestante: restante,
    );

Matcher erroNoCampo(CampoFormulario campo, [String? mensagem]) {
  var m = isA<RegraNegocioException>().having((e) => e.campo, 'campo', campo);
  if (mensagem != null) m = m.having((e) => e.mensagem, 'mensagem', mensagem);
  return throwsA(m);
}

void main() {
  late MockDoacaoRepository doacoes;
  late MockPedidoRepository pedidos;
  late DoacaoService service;
  final hoje = DateTime(2026, 12, 1);

  setUpAll(() {
    registerFallbackValue(FakeDoacao());
    registerFallbackValue(StatusPedido.aberto);
  });

  setUp(() {
    doacoes = MockDoacaoRepository();
    pedidos = MockPedidoRepository();
    service = DoacaoService(doacoes, pedidos, relogio: () => hoje);

    when(() => pedidos.buscarItem('p1', 'i1'))
        .thenAnswer((_) async => criarItem());
    when(() => doacoes.registrar(any())).thenAnswer((inv) async =>
        (inv.positionalArguments.first as Doacao).copyWith(id: 'd1'));
    when(() => pedidos.listarItens('p1'))
        .thenAnswer((_) async => [criarItem(restante: 9)]);
    when(() => pedidos.atualizarStatus(any(), any())).thenAnswer((_) async {});
  });

  Future<Doacao> registrar({
    int quantidade = 3,
    String nome = 'Ana Souza',
    String telefone = '(11) 90000-0000',
    DateTime? validade,
  }) =>
      service.registrar(
        idPedido: 'p1',
        idItem: 'i1',
        quantidade: quantidade,
        nomeDoador: nome,
        telefoneDoador: telefone,
        dataValidade: validade,
      );

  group('registrar doação (RF04)', () {
    test('registra doação válida com status "prometida"', () async {
      final doacao = await registrar();

      expect(doacao.id, 'd1');
      expect(doacao.status, StatusDoacao.prometida);
      expect(doacao.quantidade, 3);
      expect(doacao.telefoneDoador, '11900000000');
      verify(() => doacoes.registrar(any())).called(1);
      verifyNever(() => pedidos.atualizarStatus(any(), any()));
    });

    test('recusa quantidade maior que o saldo restante', () async {
      await expectLater(
        registrar(quantidade: 13),
        erroNoCampo(CampoFormulario.quantidade,
            'Quantidade maior que o necessário. Informe até 12 unidades.'),
      );
      verifyNever(() => doacoes.registrar(any()));
    });

    test('recusa quantidade zero', () async {
      await expectLater(
          registrar(quantidade: 0), erroNoCampo(CampoFormulario.quantidade));
    });

    test('recusa quantidade negativa', () async {
      await expectLater(
          registrar(quantidade: -2), erroNoCampo(CampoFormulario.quantidade));
    });

    test('recusa nome vazio', () async {
      await expectLater(
          registrar(nome: '   '), erroNoCampo(CampoFormulario.nome));
    });

    test('recusa telefone sem DDD', () async {
      await expectLater(registrar(telefone: '90000-0000'),
          erroNoCampo(CampoFormulario.telefone));
    });

    test('exige validade quando o item é alimento', () async {
      when(() => pedidos.buscarItem('p1', 'i1')).thenAnswer(
          (_) async => criarItem(categoria: CategoriaItem.alimento));

      await expectLater(registrar(), erroNoCampo(CampoFormulario.validade));
    });

    test('recusa validade que não é futura', () async {
      when(() => pedidos.buscarItem('p1', 'i1')).thenAnswer(
          (_) async => criarItem(categoria: CategoriaItem.alimento));

      await expectLater(
          registrar(validade: hoje), erroNoCampo(CampoFormulario.validade));
    });

    test('aceita alimento com validade futura', () async {
      when(() => pedidos.buscarItem('p1', 'i1')).thenAnswer(
          (_) async => criarItem(categoria: CategoriaItem.alimento));

      final doacao = await registrar(validade: DateTime(2027, 3, 1));
      expect(doacao.dataValidade, DateTime(2027, 3, 1));
    });

    test('muda o pedido para "atendido" quando todos os itens zeram', () async {
      when(() => pedidos.buscarItem('p1', 'i1'))
          .thenAnswer((_) async => criarItem(restante: 3));
      when(() => pedidos.listarItens('p1'))
          .thenAnswer((_) async => [criarItem(restante: 0)]);

      await registrar(quantidade: 3);

      verify(() => pedidos.atualizarStatus('p1', StatusPedido.atendido))
          .called(1);
    });
  });

  group('alterar status da doação (RF05)', () {
    const prometida = Doacao(
      id: 'd1',
      idPedido: 'p1',
      idItem: 'i1',
      nomeDoador: 'Ana',
      telefoneDoador: '11900000000',
      quantidade: 3,
    );

    test('cancela doação prometida', () async {
      when(() => doacoes.cancelar(any())).thenAnswer((_) async {});

      await service.cancelar(prometida);

      verify(() => doacoes.cancelar(prometida)).called(1);
    });

    test('não permite cancelar doação já recebida', () async {
      final recebida = prometida.copyWith(status: StatusDoacao.recebida);

      await expectLater(
          service.cancelar(recebida), throwsA(isA<RegraNegocioException>()));
      verifyNever(() => doacoes.cancelar(any()));
    });
  });

  group('pedidoFoiAtendido', () {
    test('falso quando algum item ainda tem saldo', () {
      expect(
        DoacaoService.pedidoFoiAtendido(
            [criarItem(restante: 0), criarItem(restante: 1)]),
        isFalse,
      );
    });

    test('falso para lista vazia', () {
      expect(DoacaoService.pedidoFoiAtendido([]), isFalse);
    });
  });
}
