import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'regras_upload.dart';

/// Arquivo escolhido pelo usuário (nome, tamanho em bytes e conteúdo).
class ArquivoEscolhido {
  const ArquivoEscolhido({
    required this.nome,
    required this.tamanho,
    required this.bytes,
  });

  final String nome;
  final int tamanho;
  final Uint8List? bytes;
}

/// Quem escolhe o arquivo. O seletor nativo do aparelho não pode ser
/// controlado por teste automatizado; por isso a tela usa esta interface e o
/// teste de integração troca [seletorArquivo] por um seletor falso.
abstract class SeletorArquivo {
  /// Devolve o arquivo escolhido, ou `null` se o usuário cancelou.
  Future<ArquivoEscolhido?> escolher();
}

/// Seletor real: abre o seletor de arquivos do aparelho (`file_picker`).
class SeletorArquivoPadrao implements SeletorArquivo {
  @override
  Future<ArquivoEscolhido?> escolher() async {
    final resultado = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: extensoesPermitidas,
      withData: true,
    );
    if (resultado == null || resultado.files.isEmpty) return null;
    final arquivo = resultado.files.single;
    return ArquivoEscolhido(
      nome: arquivo.name,
      tamanho: arquivo.size,
      bytes: arquivo.bytes,
    );
  }
}

/// Seletor usado pela tela de envio. Os testes podem substituí-lo.
SeletorArquivo seletorArquivo = SeletorArquivoPadrao();
