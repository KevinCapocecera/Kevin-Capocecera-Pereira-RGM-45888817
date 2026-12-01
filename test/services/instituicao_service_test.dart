import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:solidariedade_conectada/core/excecoes.dart';
import 'package:solidariedade_conectada/models/instituicao.dart';
import 'package:solidariedade_conectada/repositories/auth_repository.dart';
import 'package:solidariedade_conectada/repositories/instituicao_repository.dart';
import 'package:solidariedade_conectada/services/instituicao_service.dart';

class MockInstituicaoRepository extends Mock implements InstituicaoRepository {}

class MockAuthRepository extends Mock implements AuthRepository {}

class FakeInstituicao extends Fake implements Instituicao {}

void main() {
  late MockInstituicaoRepository instituicoes;
  late MockAuthRepository auth;
  late InstituicaoService service;

  setUpAll(() => registerFallbackValue(FakeInstituicao()));

  setUp(() {
    instituicoes = MockInstituicaoRepository();
    auth = MockAuthRepository();
    service = InstituicaoService(instituicoes, auth);
    when(() => auth.cadastrar(any(), any())).thenAnswer((_) async => 'uid1');
    when(() => instituicoes.salvar(any())).thenAnswer((_) async {});
  });

  Future<Instituicao> cadastrar(
          {String email = 'contato@vila.org', String senha = 'vila2026'}) =>
      service.cadastrar(
        email: email,
        senha: senha,
        nome: 'Associação Vila Esperança',
        responsavel: 'Miguel',
        telefone: '(11) 90000-0000',
        enderecoEntrega: 'Rua das Flores, 120',
        horarioEntrega: 'Segunda a sexta, das 9h às 17h',
      );

  group('cadastro de instituição (RF01 / RNF01)', () {
    test('cadastra e grava documento com o mesmo UID da conta', () async {
      final inst = await cadastrar();

      expect(inst.id, 'uid1');
      expect(inst.ativa, isTrue);
      verify(() => instituicoes.salvar(any())).called(1);
    });

    for (final senhaFraca in ['curta1', 'somenteletras', '12345678']) {
      test('recusa senha fraca: "$senhaFraca"', () async {
        await expectLater(
          cadastrar(senha: senhaFraca),
          throwsA(isA<RegraNegocioException>()
              .having((e) => e.campo, 'campo', CampoFormulario.senha)),
        );
        verifyNever(() => auth.cadastrar(any(), any()));
      });
    }

    test('recusa e-mail inválido', () async {
      await expectLater(
        cadastrar(email: 'semarroba.org'),
        throwsA(isA<RegraNegocioException>()
            .having((e) => e.campo, 'campo', CampoFormulario.email)),
      );
    });
  });

  group('redefinir senha (RNF01)', () {
    test('envia link para e-mail válido', () async {
      when(() => auth.redefinirSenha(any())).thenAnswer((_) async {});

      await service.redefinirSenha('  contato@vila.org ');

      verify(() => auth.redefinirSenha('contato@vila.org')).called(1);
    });

    test('recusa e-mail inválido sem chamar o Firebase', () async {
      await expectLater(
        service.redefinirSenha('semarroba'),
        throwsA(isA<RegraNegocioException>()
            .having((e) => e.campo, 'campo', CampoFormulario.email)),
      );
      verifyNever(() => auth.redefinirSenha(any()));
    });
  });
}
