import 'config.dart';

/// Regras de negócio do envio de documentos (itens 06 a 08 e 11 do trabalho).
/// Ficam fora da tela para poderem ser testadas sem interface gráfica.

/// Extensões aceitas pelo seletor e pelo servidor (sempre em minúsculas).
const List<String> extensoesPermitidas = ['pdf', 'png', 'jpg', 'jpeg'];

/// Extensão do arquivo em minúsculas, sem o ponto ("Prova.PDF" → "pdf").
/// Devolve texto vazio se o nome não tem extensão.
String extensaoDoArquivo(String nome) {
  final ponto = nome.lastIndexOf('.');
  return ponto < 0 ? '' : nome.substring(ponto + 1).toLowerCase();
}

/// Tipo MIME enviado no multipart. O servidor confere esse tipo, então ele
/// precisa bater com o formato (PDF, PNG ou JPG).
String tipoMimeDaExtensao(String extensao) {
  switch (extensao) {
    case 'pdf':
      return 'application/pdf';
    case 'png':
      return 'image/png';
    default:
      return 'image/jpeg';
  }
}

/// Tamanho para exibição: até 1023 bytes em B, abaixo de 1 MB em KB (uma
/// casa) e a partir de 1 MB em MB (duas casas), com vírgula decimal.
String formatarTamanho(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) {
    return '${(bytes / 1024).toStringAsFixed(1).replaceAll('.', ',')} KB';
  }
  final mb = (bytes / (1024 * 1024)).toStringAsFixed(2).replaceAll('.', ',');
  return '$mb MB';
}

/// Valida o arquivo escolhido antes do envio. Devolve `null` se pode enviar,
/// ou a mensagem para o usuário.
///
/// Um arquivo com exatamente [limiteBytes] é aceito; só o que ultrapassa o
/// limite é recusado.
String? validarArquivoParaUpload({
  required String nome,
  required int tamanhoBytes,
  int limiteBytes = limiteUploadBytes,
}) {
  if (!extensoesPermitidas.contains(extensaoDoArquivo(nome))) {
    return 'Formato não aceito. Escolha um arquivo PDF, PNG ou JPG.';
  }
  if (tamanhoBytes <= 0) {
    return 'O arquivo está vazio. Escolha outro arquivo.';
  }
  if (tamanhoBytes > limiteBytes) {
    return 'O arquivo (${formatarTamanho(tamanhoBytes)}) ultrapassa o limite de '
        '${formatarTamanho(limiteBytes)}. Escolha um arquivo menor.';
  }
  return null;
}

/// Converte o código HTTP da API em mensagem para o usuário (item 11).
/// [mensagemServidor] é o texto de erro que a API devolveu, quando há.
String mensagemParaStatusHttp(int? status, {String? mensagemServidor}) {
  final detalhe = (mensagemServidor ?? '').trim();
  switch (status) {
    case 200:
      return 'Documento enviado com sucesso.';
    case 401:
      return 'Sessão inválida ou expirada (401). Entre novamente.';
    case 403:
      return 'Seu perfil não tem permissão para enviar documentos (403).'
          '${detalhe.isEmpty ? '' : ' $detalhe'}';
    case 413:
      return 'O arquivo é grande demais para o servidor (413).';
    case null:
      return detalhe.isEmpty
          ? 'Não foi possível falar com o servidor.'
          : detalhe;
    default:
      return detalhe.isEmpty
          ? 'Erro $status ao falar com o servidor.'
          : detalhe;
  }
}
