import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:solidariedade_conectada/core/excecoes.dart';
import 'package:solidariedade_conectada/models/enums.dart';
import 'package:solidariedade_conectada/models/instituicao.dart';
import 'package:solidariedade_conectada/models/item_pedido.dart';
import 'package:solidariedade_conectada/models/pedido.dart';
import 'package:solidariedade_conectada/repositories/auth_repository.dart';
import 'package:solidariedade_conectada/repositories/instituicao_repository.dart';
import 'package:solidariedade_conectada/repositories/pedido_repository.dart';
import 'package:solidariedade_conectada/services/pedido_service.dart';

class MockPedidoRepository extends Mock implements PedidoRepository {}

class MockInstituicaoRepository extends Mock implements InstituicaoRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

class FakePedido extends Fake implements Pedido {}

const instituicaoAtiva = Instituicao(
  id: 'uid1',
  nome: 'Associação Vila Esperança',
  responsavel: 'Miguel',
  email: 'contato@vila.org',
  telefone: '11900000000',
  enderecoEntrega: 'Rua das Flores, 120',
  horarioEntrega: 'Segunda a sexta, das 9h às 17h',
);

const cobertores = NovoItem(
  nome: 'Cobertor',
  categoria: CategoriaItem.roupa,
  unidade: 'unidades',
  quantidade: 12,
);

void main() {
  late MockPedidoRepository pedidos;
  late MockInstituicaoRepository instituicoes;
  late MockAuthRepository auth;
  late PedidoService service;

  setUpAll(() {
    registerFallbackValue(FakePedido());
    registerFallbackValue(<ItemPedido>[]);
    registerFallbackValue(StatusPedido.aberto);
  });

  setUp(() {
    pedidos = MockPedidoRepository();
    instituicoes = MockInstituicaoRepository();
    auth = MockAuthRepository();
    service = PedidoService(pedidos, instituicoes, auth);

    when(() => auth.uidAtual).thenReturn('uid1');
    when(() => instituicoes.buscar('uid1'))
        .thenAnswer((_) async => instituicaoAtiva);
    when(() => pedidos.criar(any(), any())).thenAnswer((_) async => 'p1');
  });

  group('publicar pedido (RF02)', () {
    test('publica pedido com saldo inicial igual à quantidade necessária',
        () async {
      final id = await service
          .publicar(titulo: 'Cestas para o inverno', itens: [cobertores]);

      expect(id, 'p1');
      final capturado =
          verify(() => pedidos.criar(captureAny(), captureAny())).captured;
      final pedido = capturado[0] as Pedido;
      final itens = capturado[1] as List<ItemPedido>;
      expect(pedido.status, StatusPedido.aberto);
      expect(pedido.idInstituicao, 'uid1');
      expect(itens.single.quantidadeRestante, 12);
      expect(itens.single.quantidadeNecessaria, 12);
    });

    test('bloqueia publicação sem login', () async {
      when(() => auth.uidAtual).thenReturn(null);

      await expectLater(
        service.publicar(titulo: 'Cestas', itens: [cobertores]),
        throwsA(isA<RegraNegocioException>()),
      );
      verifyNever(() => pedidos.criar(any(), any()));
    });

    test('bloqueia instituição inativa', () async {
      when(() => instituicoes.buscar('uid1'))
          .thenAnswer((_) async => const Instituicao(
                id: 'uid1',
                nome: 'X',
                responsavel: 'Y',
                email: 'x@y.org',
                telefone: '11900000000',
                enderecoEntrega: 'Rua A',
                horarioEntrega: '9h',
                ativa: false,
              ));

      await expectLater(
        service.publicar(titulo: 'Cestas', itens: [cobertores]),
        throwsA(isA<RegraNegocioException>()),
      );
    });

    test('bloqueia pedido sem itens', () async {
      await expectLater(
        service.publicar(titulo: 'Cestas', itens: []),
        throwsA(isA<RegraNegocioException>()
            .having((e) => e.campo, 'campo', CampoFormulario.itens)),
      );
    });

    test('bloqueia item com quantidade zero', () async {
      const zerado = NovoItem(
        nome: 'Arroz',
        categoria: CategoriaItem.alimento,
        unidade: 'pacotes',
        quantidade: 0,
      );
      await expectLater(
        service.publicar(titulo: 'Cestas', itens: [zerado]),
        throwsA(isA<RegraNegocioException>()),
      );
    });

    test('bloqueia título vazio', () async {
      await expectLater(
        service.publicar(titulo: '  ', itens: [cobertores]),
        throwsA(isA<RegraNegocioException>()
            .having((e) => e.campo, 'campo', CampoFormulario.titulo)),
      );
    });
  });

  group('painel da instituição', () {
    const pedidoAberto =
        Pedido(id: 'p1', idInstituicao: 'uid1', titulo: 'Cestas');

    test('meusPedidos consulta apenas os pedidos da instituição logada',
        () async {
      when(() => pedidos.observarDaInstituicao('uid1'))
          .thenAnswer((_) => Stream.value([pedidoAberto]));

      expect(await service.meusPedidos().first, [pedidoAberto]);
      verify(() => pedidos.observarDaInstituicao('uid1')).called(1);
    });

    test('meusPedidos sem login retorna erro', () async {
      when(() => auth.uidAtual).thenReturn(null);

      await expectLater(
          service.meusPedidos(), emitsError(isA<RegraNegocioException>()));
      verifyNever(() => pedidos.observarDaInstituicao(any()));
    });

    test('encerra pedido da própria instituição', () async {
      when(() => pedidos.atualizarStatus(any(), any()))
          .thenAnswer((_) async {});

      await service.encerrar(pedidoAberto);

      verify(() => pedidos.atualizarStatus('p1', StatusPedido.encerrado))
          .called(1);
    });

    test('não encerra pedido de outra instituição', () async {
      when(() => auth.uidAtual).thenReturn('outra');

      await expectLater(service.encerrar(pedidoAberto),
          throwsA(isA<RegraNegocioException>()));
      verifyNever(() => pedidos.atualizarStatus(any(), any()));
    });

    test('não encerra pedido já encerrado', () async {
      const encerrado = Pedido(
        id: 'p1',
        idInstituicao: 'uid1',
        titulo: 'Cestas',
        status: StatusPedido.encerrado,
      );

      await expectLater(
          service.encerrar(encerrado), throwsA(isA<RegraNegocioException>()));
      verifyNever(() => pedidos.atualizarStatus(any(), any()));
    });
  });

  group('filtro por categoria (RF06)', () {
    ItemPedido item(CategoriaItem categoria, int restante) => ItemPedido(
          id: 'i',
          idPedido: 'p1',
          nomeItem: 'Item',
          categoria: categoria,
          unidade: 'unidades',
          quantidadeNecessaria: 10,
          quantidadeRestante: restante,
        );

    test('sem categoria escolhida mostra todos os pedidos', () {
      expect(PedidoService.atendeFiltro([item(CategoriaItem.roupa, 0)], null),
          isTrue);
    });

    test('mostra pedido com item da categoria ainda em falta', () {
      final itens = [
        item(CategoriaItem.alimento, 0),
        item(CategoriaItem.roupa, 3),
      ];
      expect(PedidoService.atendeFiltro(itens, CategoriaItem.roupa), isTrue);
    });

    test('esconde pedido cujo item da categoria já está completo', () {
      final itens = [
        item(CategoriaItem.roupa, 0),
        item(CategoriaItem.alimento, 5),
      ];
      expect(PedidoService.atendeFiltro(itens, CategoriaItem.roupa), isFalse);
    });

    test('esconde pedido sem itens da categoria', () {
      expect(
        PedidoService.atendeFiltro(
            [item(CategoriaItem.higiene, 4)], CategoriaItem.alimento),
        isFalse,
      );
    });
  });
}
