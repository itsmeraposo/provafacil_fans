# ProvaFácil FANS

Trabalho Final de Conclusão — Desenvolvimento de Aplicações Móveis e Distribuídas (Flutter)

**Autores:** Pedro Afonso Dias Raposo e João Pedro Cordeiro de Oliveira

Aplicativo em **Flutter/Dart** para montar, revisar e imprimir provas da Faculdade
de Nova Serrana (FANS). Funciona no **Android** e no **navegador (web)** e conversa
por **HTTP** com uma API Node/Express, que grava em um banco real (**Cloud Firestore**).

- **API publicada:** https://prova-facil-fans.vercel.app
- **Repositório da API:** https://github.com/joaopcordeirons/ProvaFacilFANS

## Tema e objetivo

O ProvaFácil organiza o caminho de uma prova dentro da faculdade, entre três perfis:

| Perfil | O que faz |
| --- | --- |
| **Professor** | Cadastra questões no banco de questões, monta a prova e a envia para revisão |
| **Direção** | Revisa as provas enviadas e as aprova, reprova ou deixa em análise |
| **Repografia** | Baixa as provas aprovadas e marca quando já foram impressas |

O objetivo é trocar o vai e vem de arquivos soltos por um fluxo único, em que cada
prova tem um status (rascunho, em revisão, aprovada, reprovada) e cada perfil só vê
e faz o que lhe cabe.

### O que o arquivo enviado representa

O professor costuma ter as questões em documentos prontos: uma prova antiga em PDF, ou
uma foto ou digitalização de uma folha. Na tela **Enviar documento**, ele escolhe um
**PDF, PNG ou JPG** (até 4 MB) e envia para a API. O servidor lê o PDF, ou faz o
reconhecimento de texto (OCR) da imagem, e **devolve o texto encontrado**, que aparece
na tela e pode ser copiado para o cadastro de questões. Ou seja, o arquivo enviado
representa o material de origem das questões do banco.

## Funcionalidades

- **Login** com e-mail, senha e perfil; a API devolve um token de acesso (JWT).
- **Cadastro** de conta (Direção e Repografia exigem um código de convite) com
  confirmação por e-mail, e **recuperação de senha**.
- **Perfil**: editar dados, alterar a senha e excluir a conta.
- **Banco de questões**: consultar, cadastrar, editar e excluir.
- **Montagem de prova** em dois passos (escolher questões e revisar o cabeçalho), com
  rascunho, envio para a Direção e geração de **PDF** e **DOCX**.
- **Revisão pela Direção** (aprovar, reprovar ou deixar em análise, com comentário).
- **Impressão pela Repografia** (abrir o PDF e marcar como impressa).
- **Envio de documento** (PDF, PNG ou JPG) com validação, barra de progresso e
  notificação local ao concluir.
- **Uso com a conexão instável**: faixa de aviso, cópia local das listas, questões
  cadastradas sem internet que são enviadas depois, e rascunho de prova guardado no
  aparelho.
- Opção de **texto grande**.

## Requisitos do trabalho × onde estão

| Nº | Requisito | Onde está |
| --- | --- | --- |
| 01 | Tela de login | `lib/screens/login_screen.dart` |
| 02 | Autenticação por token | `entrar()` em `lib/app_state.dart`; `POST /api/auth/login` |
| 03 | Armazenamento do token | `lib/armazenamento_token.dart` (`flutter_secure_storage`) |
| 04 | Requisições autenticadas | `lib/api.dart` (`Authorization: Bearer <token>`) |
| 05 | Controle de acesso | `lib/widgets/app_drawer.dart` (menu por perfil) e regras de perfil na API |
| 06 | Seleção de arquivos | `lib/seletor_arquivo.dart` (`file_picker`: PDF, PNG e JPG) |
| 07 | Informações do arquivo | `lib/screens/enviar_documento_screen.dart` |
| 08 | Validação | `lib/regras_upload.dart` (formato, arquivo vazio e limite de 4 MB) |
| 09 | Upload para a API | `enviarArquivo()` em `lib/api.dart` (`POST multipart/form-data`, Dio) |
| 10 | Progresso do upload | `onSendProgress` em `lib/api.dart` e barra na tela de envio |
| 11 | Tratamento de respostas | `_erroDeDados()` em `lib/api.dart` e `mensagemParaStatusHttp()` em `lib/regras_upload.dart` (200, 401, 403 e outros) |
| 12 | Notificação local | `lib/notificacoes.dart` (+ `_io` e `_web`) |
| 13 | Logout | `sair()` em `lib/app_state.dart` |

## Tecnologias e versões

| Item | Versão |
| --- | --- |
| Flutter | 3.47.1 (canal stable) |
| Dart | 3.13.1 |

Pacotes do app (`pubspec.yaml`; as versões exatas ficam no `pubspec.lock`):

| Pacote | Uso | Restrição | Versão usada |
| --- | --- | --- | --- |
| `http` | Requisições HTTP em geral | ^1.2.2 | ver `pubspec.lock` |
| `dio` | Upload multipart com progresso | ^5.8.0 | 5.11.1 |
| `file_picker` | Seletor de arquivos | ^10.0.0 | 10.3.10 |
| `flutter_secure_storage` | Token em armazenamento seguro | ^9.2.0 | 9.2.4 |
| `flutter_local_notifications` | Notificação local (Android) | ^19.0.0 | 19.5.0 |
| `shared_preferences` | Preferências e cópias locais | ^2.3.0 | ver `pubspec.lock` |
| `printing` | Visualizar PDF | ^5.13.4 | 5.14.3 |
| `share_plus` | Compartilhar PDF e DOCX no Android | ^10.1.4 | 10.1.4 |
| `path_provider` | Pastas do aparelho | ^2.1.5 | ver `pubspec.lock` |
| `web` | Notificação e download no navegador | ^1.1.1 | 1.1.1 |
| `flutter_localizations` | Textos do Flutter em português | SDK | SDK |
| `archive` (override) | Fixado em 4.5.2 por conflito com o `xml` | 4.5.2 | 4.5.2 |
| `flutter_test`, `integration_test` | Testes | SDK | SDK |

A API usa Node.js, Express, Firebase Admin (Cloud Firestore), JWT (`jsonwebtoken`),
`multer` (upload), `pdf-parse` e `tesseract.js` (leitura de PDF e OCR). O detalhe
está no repositório da API.

## Instalação e execução

Requisitos: Flutter instalado (`flutter doctor` sem erros).

```bash
flutter pub get

# Navegador (porta fixa, útil para manter o login entre execuções)
flutter run -d edge --web-port=1500

# Android (emulador ou celular com depuração USB)
flutter run -d <id do dispositivo>     # veja o id com: flutter devices
```

APK de release:

```bash
flutter build apk --release
# saída: build/app/outputs/flutter-apk/app-release.apk
```

No Android 13 ou mais novo, o app pede permissão de notificações na primeira vez que
um documento é enviado.

### Configuração do endereço da API

O endereço fica em `lib/config.dart` (`apiBaseUrl`) e já aponta para a API publicada,
então **não é preciso subir nenhum servidor** para executar o app. Para usar uma API
local, o próprio arquivo traz as opções comentadas (emulador, celular por USB e
publicada).

### Executar a API localmente (opcional)

```bash
git clone https://github.com/joaopcordeirons/ProvaFacilFANS
cd ProvaFacilFANS
npm install
cp .env.example .env     # preencha os valores (não suba o .env para o Git)
npm start
```

O `.env` precisa de `JWT_SECRET`, dos códigos de convite de Direção e Repografia
(`CODIGO_CONVITE_DIRECAO` e `CODIGO_CONVITE_REPOGRAFIA`) e das credenciais do Firebase
(`FIREBASE_SERVICE_ACCOUNT_JSON`, ou `FIREBASE_PROJECT_ID`, `FIREBASE_CLIENT_EMAIL` e
`FIREBASE_PRIVATE_KEY`). `GMAIL_USER` e `GMAIL_APP_PASSWORD` são usados para enviar
e-mails; sem eles, os links aparecem só no log do servidor.

## Contas de teste (fictícias)

| Perfil | E-mail | Senha |
| --- | --- | --- |
| Professor | `testelogin@uorak.com` | `Senha@2026` |
| Direção | `testedirecao@uorak.com` | `Senha@2026` |
| Repografia | `testerepo@uorak.com` | `Senha@2026` |

Ao entrar, marque o perfil da conta. Também é possível criar uma conta de Professor
pela opção de cadastro (senha com no mínimo 10 caracteres, com maiúscula, minúscula,
número e caractere especial).

## Testes

```bash
# Testes unitários (pasta test/)
flutter test

# Teste de integração (pasta integration_test/), em emulador ou celular Android
flutter test integration_test/app_test.dart -d <id do dispositivo> \
  --dart-define=TESTE_EMAIL=<e-mail de uma conta de Professor> \
  --dart-define=TESTE_SENHA=<senha>
```

- `test/regras_upload_test.dart`: regras do envio (validação do arquivo, formatação do
  tamanho, mensagens por código HTTP, extensão e tipo MIME).
- `test/widget_test.dart`: validação de e-mail e de senha forte.
- `integration_test/app_test.dart`: login válido, senha incorreta e envio de um
  documento até o resultado de sucesso, usando a API publicada. O seletor de arquivos
  nativo é trocado por um seletor falso (`lib/seletor_arquivo.dart`).

A descrição completa dos casos, do ambiente, das evidências e das limitações está em
[`docs/TESTES.md`](docs/TESTES.md).

## Documentação

- [`docs/API.md`](docs/API.md): endpoints, parâmetros, respostas e tratamento dos códigos.
- [`docs/TESTES.md`](docs/TESTES.md): documentação de testes.

## Organização das pastas

```
lib/
  main.dart                      Ponto de entrada e tela inicial (restaura o login guardado)
  config.dart                    Endereço da API, chave do login e limite de upload
  api.dart                       Cliente HTTP (http e Dio), sessão e tratamento de erros
  app_state.dart                 Sessão e dados compartilhados entre as telas
  armazenamento_token.dart       Token em armazenamento seguro
  regras_upload.dart             Regras do envio de documentos (testáveis sem tela)
  seletor_arquivo.dart           Seletor de arquivos (substituível nos testes)
  notificacoes*.dart             Notificação local (Android e navegador)
  models.dart                    Modelos (Usuario, Questao, Prova, Perfil)
  validators.dart                Validação de e-mail e senha
  preferencias.dart              Preferências e cópias locais
  arquivos*.dart                 Abrir e compartilhar PDF e DOCX
  theme.dart                     Paleta e tema visual
  widgets/                       Menu lateral (por perfil) e componentes comuns
  screens/
    login, cadastro, recuperar_senha, perfil, boas_vindas, enviar_documento
    professor/                   Painel, banco de questões, formulário, montagem e revisão
    direcao/                     Painel e revisão de provas
    repografia/                  Painel e impressão
test/                            Testes unitários
integration_test/                Teste de integração
docs/                            API.md, TESTES.md e evidencias/ (prints)
android/  web/                   Projetos de cada plataforma
```

## Autores

- Pedro Afonso Dias Raposo
- João Pedro Cordeiro de Oliveira
