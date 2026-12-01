# Solidariedade Conectada

Aplicativo que mostra, para doadores do bairro, **quanto ainda falta de cada item** nos pedidos das
instituições comunitárias. Cada doação registrada atualiza o saldo automaticamente, evitando excesso
de alguns produtos e falta de outros.

Projeto de extensão — CST em Análise e Desenvolvimento de Sistemas (Cruzeiro do Sul EAD).
ODS 2 – Fome Zero, meta 2.1.

## Arquitetura

Monólito em camadas, em um único app Flutter com Cloud Firestore:

```
lib/
├── screens/        Apresentação: telas, sem acesso direto ao banco
│   └── instituicao/  Área restrita: login, cadastro, painel, novo pedido, doações
├── widgets/        Componentes visuais reutilizáveis
├── services/       Regras de negócio (PedidoService, DoacaoService, InstituicaoService)
├── repositories/   Interfaces de acesso a dados
│   └── firestore/  Implementação com Firebase (única parte que conhece o banco)
├── models/         Entidades: Instituicao, Pedido, ItemPedido, Doacao
└── core/           Exceções, validações e tema
```

## Requisitos implementados

| Requisito | Situação |
|---|---|
| RF01 Cadastro e login da instituição | Telas de login, cadastro e recuperação de senha + testes |
| RF02 Publicar pedido | Painel da instituição e tela "Novo pedido" + testes |
| RF03 Lista de pedidos abertos com saldo | Tela 1 |
| RF04 Registrar doação com baixa de saldo | Tela 2 e 3 + testes |
| RF05 Confirmar recebimento / cancelar | Tela "Doações do pedido" (recebida, cancelar, encerrar pedido) + testes |
| RF06 Filtro por categoria (desejável) | Filtro na Tela 1 (Todas, Alimento, Roupa, Higiene, Outros) + testes |

## Como rodar

Pré-requisitos: Flutter 3.x estável, Firebase CLI e FlutterFire CLI
(`dart pub global activate flutterfire_cli`).

O projeto já está ligado ao Firebase `solidariedade-conectada-ks` (`.firebaserc` e
`lib/firebase_options.dart`). Para usar outro projeto Firebase, rode `flutterfire configure`.

```bash
git clone https://github.com/KevinCapocecera/Kevin-Capocecera-Pereira-RGM-45888817.git
cd Kevin-Capocecera-Pereira-RGM-45888817
flutter pub get
firebase deploy --only firestore:rules,firestore:indexes
flutter run -d chrome          # ou: flutter run (Android)
```

Após publicar `firestore.indexes.json`, o Firestore leva alguns minutos para construir o
índice; enquanto isso a lista de pedidos mostra erro de carregamento.

No Windows, se `flutter`, `dart` ou `firebase` não forem reconhecidos logo após a instalação,
abra um terminal novo (ou reinicie o editor). No PowerShell, use `firebase.cmd` caso a
execução de scripts `.ps1` esteja bloqueada.

Testes e análise:

```bash
flutter test
flutter analyze
```

Testar as regras de segurança localmente: `firebase emulators:start`.

Gerar versões de distribuição:

```bash
flutter build apk --release --split-per-abi
flutter build web && firebase deploy --only hosting
```

## Fluxo de trabalho

A branch `main` é protegida: toda mudança entra por Pull Request, com o CI passando.

Branches: `feature/<assunto>`, `fix/<assunto>`, `test/<assunto>`, `docs/<assunto>`, `chore/<assunto>`.

Commits seguem [Conventional Commits](https://www.conventionalcommits.org/pt-br/):

| Tipo | Uso | Exemplo |
|---|---|---|
| `feat` | nova funcionalidade | `feat(doacao): registra doação com baixa de saldo` |
| `fix` | correção | `fix(pedido): impede quantidade zero no item` |
| `test` | testes | `test(doacao): cobre doação acima do saldo` |
| `refactor` | reorganização sem mudar comportamento | `refactor(ui): extrai SeloStatus` |
| `docs` | documentação | `docs: adiciona passos de implantação` |
| `chore` | configuração e dependências | `chore(ci): adiciona workflow do GitHub Actions` |
| `style` | formatação | `style: aplica dart format` |

Antes de cada commit: `dart format lib test`.

Se o projeto estiver dentro do OneDrive, desative a limpeza automática do Git neste
repositório (`git config gc.auto 0`): o OneDrive trava arquivos de `.git/objects` e o
`git gc` fica pedindo confirmação para apagá-los.

## Segurança e privacidade

- Senhas ficam somente no Firebase Authentication (hash scrypt); não existe campo de senha no Firestore.
- Regras em `firestore.rules` negam por padrão e limitam o que o doador pode alterar.
- Do doador são coletados apenas nome e telefone (LGPD, princípio da necessidade).
- Credenciais administrativas e chaves de assinatura estão no `.gitignore`.
