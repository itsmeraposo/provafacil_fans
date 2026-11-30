# Documentação de testes — ProvaFácil FANS

Trabalho Final de Flutter · Desenvolvimento de Aplicações Móveis e Distribuídas

**Projeto:** ProvaFácil FANS (app Flutter + API Node/Express)
**Autores:** Pedro Afonso Dias Raposo e João Pedro Cordeiro de Oliveira
**Data dos testes manuais já feitos:** 29/11/2026

> Este documento descreve os testes do projeto. As colunas **Obtido** e **Status**
> registram o resultado real de cada execução, com as evidências na seção 4.

---

## 1. Estratégia de testes

O projeto usa três tipos de verificação, cada um para o que faz melhor:

| Tipo | O que cobre | Por quê |
| --- | --- | --- |
| **Unitário** (`flutter test`, pasta `test/`) | Regras de negócio que não dependem de tela: validação do arquivo (formato e tamanho), formatação do tamanho, tradução dos códigos HTTP em mensagens, extensão e tipo MIME, validação de e-mail e de senha. | São funções puras: rodam em milissegundos, não precisam de rede nem de emulador e têm resultado previsível. Os cenários de limite (por exemplo, 4 MB exatos) são fáceis de provar aqui. |
| **Integração** (`integration_test/`) | Fluxo do usuário no app rodando de verdade: login, área restrita e envio de um arquivo, usando a API real. | Mostra que tela, estado, cliente HTTP e servidor funcionam juntos. Nenhum teste unitário prova isso. |
| **Manual** (com prints em `docs/evidencias/`) | O que não dá para automatizar: o seletor de arquivos nativo, a exibição da notificação do sistema e do navegador, e o 401 por expiração do token. | Dependem do sistema operacional ou do tempo. Cada item tem a forma de verificação descrita na seção 6. |

### Como as regras foram deixadas testáveis

As regras do envio de documentos estavam dentro da tela. Foram movidas para
`lib/regras_upload.dart`, em funções puras:

- `validarArquivoParaUpload` (formato, arquivo vazio, limite de tamanho);
- `formatarTamanho` (B, KB e MB);
- `mensagemParaStatusHttp` (200, 401, 403, 413 e outros);
- `extensaoDoArquivo` e `tipoMimeDaExtensao`.

A tela `lib/screens/enviar_documento_screen.dart` apenas chama essas funções.

### Solução para o seletor de arquivos nativo

O seletor nativo (`file_picker`) não pode ser controlado por um teste. Ele foi
isolado em `lib/seletor_arquivo.dart`:

- `SeletorArquivo` é uma interface com um único método, `escolher()`.
- `SeletorArquivoPadrao` é a implementação real, que usa o `file_picker`.
- A variável `seletorArquivo` guarda o seletor em uso. O teste de integração a
  troca por um seletor falso que devolve um arquivo com conteúdo conhecido.

Assim o teste exercita o restante do fluxo (validação, envio multipart, progresso,
resposta da API) sem abrir a janela nativa.

Os componentes principais têm `Key` para o teste encontrá-los de forma estável:
`campo-email`, `campo-senha`, `botao-entrar`, `erro-login`, `botao-comecar`,
`painel-saudacao`, `botao-selecionar-arquivo`, `botao-enviar-documento`,
`cartao-arquivo`, `resultado-envio`, `erro-arquivo`, `erro-envio` e os itens do
menu (`menu-<nome do item>`).

---

## 2. Ambiente

| Item | Valor |
| --- | --- |
| Flutter / Dart | Flutter 3.47.1 (canal stable, revisão 6655482ec0), Dart 3.13.1, DevTools 2.60.0 |
| Sistema (computador) | Windows (versão 10.0.26100) |
| Navegador (testes manuais) | Microsoft Edge 158.0.4370.33, com `flutter run -d edge` |
| Dispositivo Android (teste de integração e teste manual CM10) | Samsung SM A366E, Android 16 (API 36), conectado por cabo USB com depuração USB ligada (id `RQGL10538JY`) |
| API | API própria (Node/Express + Cloud Firestore) publicada na Vercel: `https://prova-facil-fans.vercel.app`. Repositório do servidor: `github.com/joaopcordeirons/ProvaFacilFANS` |
| Dados de teste | Contas fictícias criadas só para teste. As credenciais do teste de integração são passadas por `--dart-define` e não ficam no código dos testes. |

O teste de integração não usa uma API pública de terceiros: ele usa a própria API
do projeto, com uma conta de teste dedicada e um arquivo de conteúdo conhecido
(dados controlados).

---

## 3. Casos de teste

**Status:** `Aprovado`, `Reprovado` ou `A executar`. A coluna **Obtido** deve
registrar o que realmente aconteceu.

### 3.1 Testes unitários (`flutter test`)

Arquivos: `test/widget_test.dart` e `test/regras_upload_test.dart`.

| ID | Req. | Tipo | Descrição | Resultado esperado | Obtido | Status |
| --- | --- | --- | --- | --- | --- | --- |
| CT01 | 01 | Unitário | `validarEmail` com e-mail válido (`prof@fans.edu.br`) | Aceito (sem erro) | Passou | Aprovado |
| CT02 | 01 | Unitário | `validarEmail` com e-mail inválido ou vazio (`prof@`, `sem-arroba.com`, vazio) | Mensagem de erro | Passou | Aprovado |
| CT03 | — | Unitário | `validarSenhaForte` com senha forte (`Senha#Forte123`) | Aceita | Passou | Aprovado |
| CT04 | — | Unitário | `validarSenhaForte` com senha curta ou sem os requisitos | Recusada (mensagem de erro) | Passou | Aprovado |
| CT05 | 08 | Unitário | Validar arquivo PDF de 1 MB | Arquivo aceito | Passou | Aprovado |
| CT06 | 08 | Unitário | Validar arquivo exatamente no limite (4 MB) | Arquivo aceito | Passou | Aprovado |
| CT07 | 08 | Unitário | Validar arquivo 1 byte acima do limite | Envio bloqueado com mensagem de limite | Passou | Aprovado |
| CT08 | 06, 08 | Unitário | Validar `FOTO.JPG` (extensão em maiúsculas) | Arquivo aceito | Passou | Aprovado |
| CT09 | 06, 08 | Unitário | Validar `prova.docx` | Recusado: "Formato não aceito" | Passou | Aprovado |
| CT10 | 06, 08 | Unitário | Validar nome sem extensão | Recusado | Passou | Aprovado |
| CT11 | 08 | Unitário | Validar arquivo de 0 bytes | Recusado: arquivo vazio | Passou | Aprovado |
| CT12 | 08 | Unitário | Validar com limite informado (2000 e 2001 bytes, limite 2000) | 2000 aceito, 2001 recusado | Passou | Aprovado |
| CT13 | 07 | Unitário | Formatar 0 bytes | `0 B` | Passou | Aprovado |
| CT14 | 07 | Unitário | Formatar 1023 bytes (limite entre B e KB) | `1023 B` | Passou | Aprovado |
| CT15 | 07 | Unitário | Formatar 1024 bytes | `1,0 KB` | Passou | Aprovado |
| CT16 | 07 | Unitário | Formatar 1536 bytes | `1,5 KB` | Passou | Aprovado |
| CT17 | 07 | Unitário | Formatar 1 MB exato | `1,00 MB` | Passou | Aprovado |
| CT18 | 07 | Unitário | Formatar o limite de 4 MB | `4,00 MB` | Passou | Aprovado |
| CT19 | 11 | Unitário | Mensagem para o código 200 | "Documento enviado com sucesso." | Passou | Aprovado |
| CT20 | 11 | Unitário | Mensagem para o código 401 | Cita o 401 e pede novo login | Passou | Aprovado |
| CT21 | 11 | Unitário | Mensagem para o código 403 com texto da API | Informa falta de permissão e inclui o texto da API | Passou | Aprovado |
| CT22 | 11 | Unitário | Mensagem para o código 403 sem texto da API | Texto exato, sem espaço sobrando | Passou | Aprovado |
| CT23 | 11 | Unitário | Mensagem para o código 413 | Informa arquivo grande demais | Passou | Aprovado |
| CT24 | 11 | Unitário | Mensagem para o código 400 com texto da API | Usa o texto da API | Passou | Aprovado |
| CT25 | 11 | Unitário | Mensagem para o código 500 sem texto da API | "Erro 500 ao falar com o servidor." | Passou | Aprovado |
| CT26 | 11 | Unitário | Mensagem sem código (falha de rede) | "Não foi possível falar com o servidor." | Passou | Aprovado |
| CT27 | 06 | Unitário | Extensão de `Prova Final.PDF` | `pdf` | Passou | Aprovado |
| CT28 | 06 | Unitário | Extensão de `foto.final.png` (vários pontos) | `png` | Passou | Aprovado |
| CT29 | 06 | Unitário | Extensão de nome sem ponto | Texto vazio | Passou | Aprovado |
| CT30 | 06, 09 | Unitário | Tipo MIME de pdf, png e jpg | `application/pdf`, `image/png`, `image/jpeg` | Passou | Aprovado |

### 3.2 Testes de integração (`integration_test/app_test.dart`)

Arquivo: `integration_test/app_test.dart`. Executado no Samsung SM A366E, com a
API real publicada e uma conta de teste de perfil Professor.

| ID | Req. | Tipo | Descrição | Resultado esperado | Obtido | Status |
| --- | --- | --- | --- | --- | --- | --- |
| CI01 | 01, 02, 04, 05 | Integração | Abrir o app, tocar em Começar, entrar com a conta de teste válida | Área restrita exibida (saudação "Olá, ..." no painel) | Passou | Aprovado |
| CI02 | 01, 02, 11 | Integração | Entrar com senha incorreta | Mensagem de erro no login; área restrita não é exibida | Passou | Aprovado |
| CI03 | 06 a 11 | Integração | Logado, abrir Enviar documento, escolher o arquivo (seletor falso) e enviar | Nome e tamanho exibidos; resposta 200; resultado de sucesso na tela | Passou | Aprovado |

### 3.3 Testes manuais

| ID | Req. | Tipo | Descrição | Resultado esperado | Obtido | Status |
| --- | --- | --- | --- | --- | --- | --- |
| CM01 | 06, 07 | Manual | No Edge, escolher um PDF em Enviar documento | Nome, tamanho e formato exibidos antes do envio | Exibiu `Trabalho_Final_Flutter.docx (1).pdf`, 161,4 KB, PDF (evidência 1) | Aprovado |
| CM02 | 09, 10 | Manual | Enviar o PDF | Barra de progresso e texto de espera pelo servidor | Barra exibida e "Enviado. Aguardando o servidor ler o documento..." (evidência 2) | Aprovado |
| CM03 | 09, 11 | Manual | Receber a resposta 200 | Texto lido do PDF, número de páginas e aviso de sucesso | "Documento enviado com sucesso (5 página(s))", texto lido e aviso na parte de baixo (evidência 3) | Aprovado |
| CM04 | 12 | Manual | Permitir as notificações do navegador e enviar de novo | Notificação "Documento enviado" com o nome do arquivo | Notificação exibida no canto da tela logo após o envio (evidência 4) | Aprovado |
| CM05 | 08 | Manual | Tocar em Enviar sem arquivo | "Selecione um arquivo antes de enviar." | No Android, ao tocar em Enviar documento sem escolher arquivo, o app exibiu "Selecione um arquivo antes de enviar." e não enviou nada (evidência 9) | Aprovado |
| CM06 | 08 | Manual | Escolher arquivo maior que 4 MB | Mensagem de limite exibida | Ao escolher um PDF de 4,21 MB, o app exibiu "O arquivo (4,21 MB) ultrapassa o limite de 4,00 MB. Escolha um arquivo menor." (evidência 6) | Aprovado |
| CM07 | 03 | Manual | Logado, fechar e abrir o app | Abre direto no painel, sem pedir login | Ao reabrir o app no Android, apareceu a tela de carregamento (evidência 11) e, em seguida, o Painel do professor, sem pedir e-mail e senha (evidência 12) | Aprovado |
| CM08 | 05, 11 | Manual | Entrar com a conta de Repografia e tentar enviar | Resposta 403 e mensagem de falta de permissão | No Android, com a conta de Repografia, o envio foi recusado: "Seu perfil não tem permissão para enviar documentos (403). Repografia não tem acesso ao banco de questões." (evidência 10) | Aprovado |
| CM09 | 13 | Manual | Sair pelo menu e, depois, fechar e abrir o app de novo | Ao sair, volta ao login; ao reabrir, o painel não abre sozinho (token apagado) | Ao tocar em Sair, o app voltou à tela de login (evidência 13). Depois de fechar e abrir o app, ele mostrou as boas-vindas, que levam ao login, e não o painel (evidência 14) | Aprovado |
| CM10 | 12 | Manual | Repetir o envio no Android (permissão de notificações e notificação) | Permissão pedida e notificação exibida | Durante o envio de um PDF de 521,3 KB, o Android perguntou "Permitir que o app Prova Fácil envie notificações?" (evidência 7); ao permitir, a notificação "Documento enviado" apareceu no topo da tela, junto com o resultado de sucesso (5 páginas) (evidência 8) | Aprovado |
| CM11 | 08, 09 | Manual | Enviar um PDF de 3,94 MB (perto do limite de 4 MB) | Resposta 200, sem erro 413 da hospedagem | Enviado com sucesso: "Documento enviado com sucesso (9 página(s))" e texto lido (evidência 5) | Aprovado |

---

## 4. Evidências

### 4.1 Testes unitários

Comando: `flutter test` (executado em 29/11/2026)

```text
PS C:\Users\LENOVO\Desktop\Nova pasta\provafacil_fans> flutter test
00:12 +30: All tests passed!
```

### 4.2 Teste de integração

Comando (a senha da conta de teste foi omitida): `flutter test integration_test/app_test.dart -d RQGL10538JY --dart-define=TESTE_EMAIL=<e-mail> --dart-define=TESTE_SENHA=<senha>`

```text
PS C:\Users\LENOVO\Desktop\Nova pasta\provafacil_fans> flutter test integration_test/app_test.dart -d RQGL10538JY --dart-define=TESTE_EMAIL=<e-mail> --dart-define=TESTE_SENHA=<senha>
(aviso sobre plugins que usam o Kotlin Gradle Plugin omitido)
√ Built build\app\outputs\flutter-apk\app-debug.apk
02:58 +0: Fluxo principal CI01: login com credenciais válidas mostra a área restrita
03:13 +1: Fluxo principal CI02: senha incorreta mostra erro e não abre a área restrita
03:20 +2: Fluxo principal CI03: envia um documento e mostra o resultado de sucesso
03:39 +3: All tests passed!
```

### 4.3 Testes manuais no navegador (Edge, 29/11/2026)

1. **Arquivo escolhido, com nome, tamanho e formato** (CM01)
   ![Arquivo selecionado](evidencias/01-arquivo-selecionado.png)
2. **Progresso do envio** (CM02)
   ![Progresso do upload](evidencias/02-progresso-upload.png)
3. **Resposta 200: texto lido e aviso de sucesso** (CM03)
   ![Envio com sucesso](evidencias/03-envio-sucesso.png)
4. **Notificação local exibida após o sucesso** (CM04)
   ![Notificação no Edge](evidencias/04-notificacao-edge.png)
5. **Envio de PDF de 3,94 MB, perto do limite** (CM11)
   ![Envio de 3,94 MB](evidencias/05-envio-3-94mb-sucesso.png)
6. **Arquivo de 4,21 MB recusado pelo limite** (CM06)
   ![Arquivo acima do limite](evidencias/06-arquivo-acima-do-limite.png)

### 4.4 Teste manual no Android (Samsung SM A366E)

7. **Permissão de notificações pedida pelo Android durante o envio** (CM10)
   ![Permissão de notificações](evidencias/07-android-permissao-notificacao.png)
8. **Notificação "Documento enviado" e resultado de sucesso** (CM10)
   ![Notificação no Android](evidencias/08-android-notificacao-sucesso.png)
9. **Envio sem arquivo escolhido** (CM05)
   ![Envio sem arquivo](evidencias/09-android-enviar-sem-arquivo.png)
10. **Resposta 403 com a conta de Repografia** (CM08)
   ![Resposta 403 da Repografia](evidencias/10-android-403-repografia.png)
11. **Reabertura do app: tela de carregamento enquanto o token guardado é conferido** (CM07)
   ![Carregando ao reabrir](evidencias/11-android-reabrir-carregando.png)
12. **Reabertura do app: painel aberto direto, sem pedir login** (CM07)
   ![Painel após reabrir](evidencias/12-android-reabrir-painel.png)
13. **Logout: depois de tocar em Sair, o app volta à tela de login** (CM09)
   ![Login após sair](evidencias/13-android-sair-login.png)
14. **Depois de sair e reabrir o app: boas-vindas, sem abrir o painel** (CM09)
   ![Boas-vindas após reabrir](evidencias/14-android-reabrir-boas-vindas.png)

---

## 5. Resultados

Resultados das execuções de 29/11/2026:

- Testes unitários: 30 de 30 passaram.
- Teste de integração: 3 de 3 passaram.
- Testes manuais: 11 de 11 aprovados.
- Falhas encontradas e como foram corrigidas: nas primeiras execuções do teste de
  integração, o Flutter avisou que o toque no botão "Entrar" não acertava o botão
  (a tela ainda estava em transição de página e o teclado do aparelho, aberto,
  encolhia a área de toque). O problema estava no teste, e não no aplicativo: o
  teste passou a esperar o fim da transição, rolar até o botão e fechar o teclado
  antes de tocar. Os resultados esperados não foram alterados.

---

## 6. Limitações e como foram verificadas

| Limitação | Como foi verificada |
| --- | --- |
| O limite de corpo da hospedagem (Vercel, cerca de 4,5 MB) restringe o tamanho aceito pela API. | O app limita o envio a 4 MB. Um PDF de 3,94 MB foi enviado com sucesso (CM11) e um de 4,21 MB foi bloqueado pelo app antes do envio (CM06). |
| O seletor de arquivos nativo não pode ser controlado por teste automatizado. | Isolado atrás da interface `SeletorArquivo`; o teste de integração usa um seletor falso. A escolha real de arquivo foi verificada manualmente (CM01). |
| A exibição da notificação não pode ser conferida por teste automatizado. | Verificada manualmente no Edge (CM04) e no Android (CM10), com prints. |
| O código 401 só ocorre quando o token expira (12 horas). | O tratamento está no código (`lib/api.dart`, `_erroDeDados`) e a tradução da mensagem é coberta por teste unitário (CT20). A expiração em si não foi simulada. |
| O teste de integração depende da API publicada e de uma conta de teste existente. | Conta fictícia dedicada, dados controlados e credenciais fora do código, passadas por `--dart-define`. Se a API estiver fora do ar, o teste falha. |
| O arquivo enviado não é guardado pelo servidor: ele lê o texto e devolve. | Comportamento esperado do servidor (`extrair-pdf` e `extrair-imagem`); o teste confere a resposta, não o armazenamento. |
