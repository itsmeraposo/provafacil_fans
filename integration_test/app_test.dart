import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:provafacil_fans/api.dart';
import 'package:provafacil_fans/app_state.dart';
import 'package:provafacil_fans/armazenamento_token.dart';
import 'package:provafacil_fans/main.dart' as app;
import 'package:provafacil_fans/notificacoes.dart';
import 'package:provafacil_fans/seletor_arquivo.dart';

/// Teste de integração do fluxo principal: login, área restrita e envio de um
/// documento para a API real.
///
/// Credenciais de uma conta de teste (perfil Professor) entram na execução, e
/// não ficam no código:
///
///     flutter test integration_test/app_test.dart -d <dispositivo> \
///       --dart-define=TESTE_EMAIL=<e-mail> --dart-define=TESTE_SENHA=<senha>
const String _email = String.fromEnvironment('TESTE_EMAIL');
const String _senha = String.fromEnvironment('TESTE_SENHA');

/// PDF pequeno, com texto conhecido, usado no envio (conteúdo controlado).
final Uint8List _pdfDeTeste = base64Decode(
    'JVBERi0xLjMKJZOMi54gUmVwb3J0TGFiIEdlbmVyYXRlZCBQREYgZG9jdW1lbnQgKG9wZW5zb3Vy'
    'Y2UpCjEgMCBvYmoKPDwKL0YxIDIgMCBSCj4+CmVuZG9iagoyIDAgb2JqCjw8Ci9CYXNlRm9udCAv'
    'SGVsdmV0aWNhIC9FbmNvZGluZyAvV2luQW5zaUVuY29kaW5nIC9OYW1lIC9GMSAvU3VidHlwZSAv'
    'VHlwZTEgL1R5cGUgL0ZvbnQKPj4KZW5kb2JqCjMgMCBvYmoKPDwKL0NvbnRlbnRzIDcgMCBSIC9N'
    'ZWRpYUJveCBbIDAgMCA1OTUuMjc1NiA4NDEuODg5OCBdIC9QYXJlbnQgNiAwIFIgL1Jlc291cmNl'
    'cyA8PAovRm9udCAxIDAgUiAvUHJvY1NldCBbIC9QREYgL1RleHQgL0ltYWdlQiAvSW1hZ2VDIC9J'
    'bWFnZUkgXQo+PiAvUm90YXRlIDAgL1RyYW5zIDw8Cgo+PiAKICAvVHlwZSAvUGFnZQo+PgplbmRv'
    'YmoKNCAwIG9iago8PAovUGFnZU1vZGUgL1VzZU5vbmUgL1BhZ2VzIDYgMCBSIC9UeXBlIC9DYXRh'
    'bG9nCj4+CmVuZG9iago1IDAgb2JqCjw8Ci9BdXRob3IgKGFub255bW91cykgL0NyZWF0aW9uRGF0'
    'ZSAoRDoyMDI2MTEyOTE4MTkxNyswMCcwMCcpIC9DcmVhdG9yIChhbm9ueW1vdXMpIC9LZXl3b3Jk'
    'cyAoKSAvTW9kRGF0ZSAoRDoyMDI2MTEyOTE4MTkxNyswMCcwMCcpIC9Qcm9kdWNlciAoUmVwb3J0'
    'TGFiIFBERiBMaWJyYXJ5IC0gXChvcGVuc291cmNlXCkpIAogIC9TdWJqZWN0ICh1bnNwZWNpZmll'
    'ZCkgL1RpdGxlICh1bnRpdGxlZCkgL1RyYXBwZWQgL0ZhbHNlCj4+CmVuZG9iago2IDAgb2JqCjw8'
    'Ci9Db3VudCAxIC9LaWRzIFsgMyAwIFIgXSAvVHlwZSAvUGFnZXMKPj4KZW5kb2JqCjcgMCBvYmoK'
    'PDwKL0ZpbHRlciBbIC9BU0NJSTg1RGVjb2RlIC9GbGF0ZURlY29kZSBdIC9MZW5ndGggMTgyCj4+'
    'CnN0cmVhbQpHYXMzK10qY0Q/J1NQSCVWdGVHJzchIlolXmRdIzMtKSxZLDFlVigiUCU2O1ZrO1Q+'
    'bkt1aCVEIjdsaUgoalU3MV8sYV43SmYrLTtgOkZpJVpkWyRnPnM6WWM4PHNpayZaQkosYTJMcCpT'
    'XCRhO1wiNyppI0ZqR1stcVFAUUYsOF0ja21vImYpbEotUWBoMD5Xb1g9ME0lUlhmYyg6LD1xIyRe'
    'cC5SNzE5UkFNSkgzTnMuQHR+PmVuZHN0cmVhbQplbmRvYmoKeHJlZgowIDgKMDAwMDAwMDAwMCA2'
    'NTUzNSBmIAowMDAwMDAwMDYxIDAwMDAwIG4gCjAwMDAwMDAwOTIgMDAwMDAgbiAKMDAwMDAwMDE5'
    'OSAwMDAwMCBuIAowMDAwMDAwNDAyIDAwMDAwIG4gCjAwMDAwMDA0NzAgMDAwMDAgbiAKMDAwMDAw'
    'MDczMSAwMDAwMCBuIAowMDAwMDAwNzkwIDAwMDAwIG4gCnRyYWlsZXIKPDwKL0lEIApbPDA5MjM5'
    'NzRjYmM1YTcxMGZkYWIzMjUxYjkxNzk1ZjE1PjwwOTIzOTc0Y2JjNWE3MTBmZGFiMzI1MWI5MTc5'
    'NWYxNT5dCiUgUmVwb3J0TGFiIGdlbmVyYXRlZCBQREYgZG9jdW1lbnQgLS0gZGlnZXN0IChvcGVu'
    'c291cmNlKQoKL0luZm8gNSAwIFIKL1Jvb3QgNCAwIFIKL1NpemUgOAo+PgpzdGFydHhyZWYKMTA2'
    'MgolJUVPRgo=');

/// Seletor falso: devolve sempre o mesmo PDF, sem abrir o seletor nativo (que
/// um teste automatizado não consegue controlar).
class _SeletorFalso implements SeletorArquivo {
  @override
  Future<ArquivoEscolhido?> escolher() async => ArquivoEscolhido(
        nome: 'documento-teste.pdf',
        tamanho: _pdfDeTeste.length,
        bytes: _pdfDeTeste,
      );
}

/// Espera, com limite de tempo, até o componente aparecer. Não usa
/// `pumpAndSettle` porque as animações de carregamento nunca "assentam".
///
/// Depois que o componente aparece, espera mais um pouco: a tela ainda pode
/// estar em transição (animação de troca de página) e, nesse momento, um toque
/// não acerta o botão.
Future<void> _esperar(
  WidgetTester tester,
  Finder alvo, {
  Duration limite = const Duration(seconds: 45),
}) async {
  final fim = DateTime.now().add(limite);
  while (DateTime.now().isBefore(fim)) {
    await tester.pump(const Duration(milliseconds: 250));
    if (alvo.evaluate().isNotEmpty) {
      await tester.pump(const Duration(milliseconds: 900));
      return;
    }
  }
  fail('O componente não apareceu em ${limite.inSeconds} s: $alvo');
}

/// Toca no componente depois de garantir que ele está visível na tela (o
/// botão pode ficar abaixo da dobra, dentro de uma rolagem).
Future<void> _tocar(WidgetTester tester, Finder alvo) async {
  await tester.ensureVisible(alvo);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(alvo);
  await tester.pump(const Duration(milliseconds: 300));
}

/// Abre o app sem nenhuma sessão guardada (começa sempre na tela de boas-vindas).
Future<void> _abrirAppDeslogado(WidgetTester tester) async {
  ApiClient.instancia.limparSessao();
  AppState.instancia.sessaoExpirada();
  await ArmazenamentoToken.apagar();
  await app.main();
  await _esperar(tester, find.byKey(const Key('botao-comecar')));
}

/// Boas-vindas → login com e-mail e senha → toque em Entrar.
Future<void> _preencherLoginEEntrar(
  WidgetTester tester, {
  required String senha,
}) async {
  await _tocar(tester, find.byKey(const Key('botao-comecar')));
  await _esperar(tester, find.byKey(const Key('campo-email')));
  await tester.enterText(find.byKey(const Key('campo-email')), _email);
  await tester.enterText(find.byKey(const Key('campo-senha')), senha);
  // Fecha o teclado do aparelho: aberto, ele encolhe a tela e o botão Entrar
  // fica fora da área em que o toque é aceito.
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(seconds: 1));
  await _tocar(tester, find.byKey(const Key('botao-entrar')));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    expect(
      _email.isNotEmpty && _senha.isNotEmpty,
      isTrue,
      reason: 'Passe --dart-define=TESTE_EMAIL=... e --dart-define=TESTE_SENHA=... '
          'com uma conta de teste (perfil Professor).',
    );
    // A permissão e a notificação são do sistema e o teste não as controla:
    // desligadas aqui para não abrir a caixa de permissão do Android.
    Notificacoes.habilitadas = false;
  });

  tearDown(() {
    seletorArquivo = SeletorArquivoPadrao();
  });

  group('Fluxo principal', () {
    testWidgets('CI01: login com credenciais válidas mostra a área restrita',
        (tester) async {
      await _abrirAppDeslogado(tester);

      await _preencherLoginEEntrar(tester, senha: _senha);
      await _esperar(tester, find.byKey(const Key('painel-saudacao')));

      expect(find.byKey(const Key('painel-saudacao')), findsOneWidget);
      expect(find.byKey(const Key('erro-login')), findsNothing);
    });

    testWidgets('CI02: senha incorreta mostra erro e não abre a área restrita',
        (tester) async {
      await _abrirAppDeslogado(tester);

      await _preencherLoginEEntrar(tester, senha: 'SenhaErrada#999');
      await _esperar(tester, find.byKey(const Key('erro-login')));

      expect(find.byKey(const Key('erro-login')), findsOneWidget);
      expect(find.byKey(const Key('painel-saudacao')), findsNothing);
    });

    testWidgets('CI03: envia um documento e mostra o resultado de sucesso',
        (tester) async {
      seletorArquivo = _SeletorFalso();
      await _abrirAppDeslogado(tester);
      await _preencherLoginEEntrar(tester, senha: _senha);
      await _esperar(tester, find.byKey(const Key('painel-saudacao')));

      // Menu lateral → Enviar documento
      await _tocar(tester, find.byType(DrawerButton));
      await _esperar(tester, find.byKey(const Key('menu-Enviar documento')));
      await _tocar(tester, find.byKey(const Key('menu-Enviar documento')));
      await _esperar(tester, find.byKey(const Key('botao-selecionar-arquivo')));

      // Escolhe o arquivo (seletor falso) e confere nome e tamanho.
      await _tocar(tester, find.byKey(const Key('botao-selecionar-arquivo')));
      await _esperar(tester, find.byKey(const Key('cartao-arquivo')));
      expect(find.text('documento-teste.pdf'), findsOneWidget);
      expect(find.textContaining('Tamanho:'), findsOneWidget);

      // Envia para a API real e espera a resposta 200.
      await _tocar(tester, find.byKey(const Key('botao-enviar-documento')));
      await _esperar(
        tester,
        find.byKey(const Key('resultado-envio')),
        limite: const Duration(seconds: 90),
      );

      expect(find.byKey(const Key('resultado-envio')), findsOneWidget);
      expect(find.textContaining('Documento enviado com sucesso'),
          findsWidgets);
      expect(find.byKey(const Key('erro-envio')), findsNothing);
    });
  });
}
