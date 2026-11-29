import 'package:flutter_test/flutter_test.dart';
import 'package:provafacil_fans/config.dart';
import 'package:provafacil_fans/regras_upload.dart';

/// Testes unitários das regras do envio de documentos (lib/regras_upload.dart).
void main() {
  const umMb = 1024 * 1024;

  group('validarArquivoParaUpload', () {
    test('aceita PDF de 1 MB', () {
      final resultado =
          validarArquivoParaUpload(nome: 'prova.pdf', tamanhoBytes: umMb);
      expect(resultado, isNull);
    });

    test('limite: aceita arquivo com exatamente o tamanho máximo', () {
      final resultado = validarArquivoParaUpload(
        nome: 'prova.pdf',
        tamanhoBytes: limiteUploadBytes,
      );
      expect(resultado, isNull);
    });

    test('limite: recusa arquivo 1 byte acima do máximo', () {
      final resultado = validarArquivoParaUpload(
        nome: 'prova.pdf',
        tamanhoBytes: limiteUploadBytes + 1,
      );
      expect(resultado, isNotNull);
      expect(resultado, contains('limite'));
    });

    test('aceita extensão em maiúsculas (FOTO.JPG)', () {
      expect(
        validarArquivoParaUpload(nome: 'FOTO.JPG', tamanhoBytes: 500),
        isNull,
      );
    });

    test('recusa formato não aceito (.docx)', () {
      final resultado =
          validarArquivoParaUpload(nome: 'prova.docx', tamanhoBytes: 500);
      expect(resultado, contains('Formato não aceito'));
    });

    test('recusa nome sem extensão', () {
      expect(
        validarArquivoParaUpload(nome: 'prova', tamanhoBytes: 500),
        isNotNull,
      );
    });

    test('recusa arquivo vazio (0 bytes)', () {
      final resultado =
          validarArquivoParaUpload(nome: 'prova.pdf', tamanhoBytes: 0);
      expect(resultado, contains('vazio'));
    });

    test('usa o limite informado no lugar do padrão', () {
      expect(
        validarArquivoParaUpload(
            nome: 'a.png', tamanhoBytes: 2000, limiteBytes: 2000),
        isNull,
      );
      expect(
        validarArquivoParaUpload(
            nome: 'a.png', tamanhoBytes: 2001, limiteBytes: 2000),
        isNotNull,
      );
    });
  });

  group('formatarTamanho', () {
    test('0 bytes', () {
      expect(formatarTamanho(0), '0 B');
    });

    test('limite: 1023 bytes ainda aparece em B', () {
      expect(formatarTamanho(1023), '1023 B');
    });

    test('limite: 1024 bytes vira 1,0 KB', () {
      expect(formatarTamanho(1024), '1,0 KB');
    });

    test('1536 bytes vira 1,5 KB (vírgula decimal)', () {
      expect(formatarTamanho(1536), '1,5 KB');
    });

    test('limite: 1 MB exato vira 1,00 MB', () {
      expect(formatarTamanho(umMb), '1,00 MB');
    });

    test('o limite de 4 MB aparece como 4,00 MB', () {
      expect(formatarTamanho(limiteUploadBytes), '4,00 MB');
    });
  });

  group('mensagemParaStatusHttp', () {
    test('200 informa sucesso', () {
      expect(mensagemParaStatusHttp(200), 'Documento enviado com sucesso.');
    });

    test('401 pede novo login', () {
      expect(mensagemParaStatusHttp(401), contains('401'));
      expect(mensagemParaStatusHttp(401), contains('Entre novamente'));
    });

    test('403 informa falta de permissão e inclui o texto da API', () {
      final resultado = mensagemParaStatusHttp(
        403,
        mensagemServidor: 'Repografia não tem acesso ao banco de questões.',
      );
      expect(resultado, contains('não tem permissão'));
      expect(resultado, contains('Repografia não tem acesso'));
    });

    test('403 sem texto da API não deixa espaço sobrando', () {
      expect(
        mensagemParaStatusHttp(403),
        'Seu perfil não tem permissão para enviar documentos (403).',
      );
    });

    test('413 informa arquivo grande demais', () {
      expect(mensagemParaStatusHttp(413), contains('grande demais'));
    });

    test('outro código usa o texto da API', () {
      expect(
        mensagemParaStatusHttp(400, mensagemServidor: 'Envie um arquivo.'),
        'Envie um arquivo.',
      );
    });

    test('outro código sem texto da API mostra o número do erro', () {
      expect(mensagemParaStatusHttp(500), 'Erro 500 ao falar com o servidor.');
    });

    test('sem código (falha de rede) usa mensagem genérica', () {
      expect(
        mensagemParaStatusHttp(null),
        'Não foi possível falar com o servidor.',
      );
    });
  });

  group('extensaoDoArquivo e tipoMimeDaExtensao', () {
    test('extrai a extensão em minúsculas', () {
      expect(extensaoDoArquivo('Prova Final.PDF'), 'pdf');
    });

    test('usa só o último ponto do nome', () {
      expect(extensaoDoArquivo('foto.final.png'), 'png');
    });

    test('nome sem ponto devolve texto vazio', () {
      expect(extensaoDoArquivo('semextensao'), '');
    });

    test('tipos MIME corretos para pdf, png e jpg', () {
      expect(tipoMimeDaExtensao('pdf'), 'application/pdf');
      expect(tipoMimeDaExtensao('png'), 'image/png');
      expect(tipoMimeDaExtensao('jpg'), 'image/jpeg');
    });
  });
}
