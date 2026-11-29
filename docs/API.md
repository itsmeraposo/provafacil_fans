# Documentação da API — ProvaFácil FANS

API REST (Node/Express + Cloud Firestore) usada pelo aplicativo Flutter.
Código da API: https://github.com/joaopcordeirons/ProvaFacilFANS

**Endereço base:** `https://prova-facil-fans.vercel.app` (definido em `lib/config.dart`,
constante `apiBaseUrl`, sem barra no final).

Neste documento não há tokens nem senhas: `<token>` indica o valor devolvido pelo login.

## 1. Formato geral

- Corpo das requisições e respostas em **JSON** (`Content-Type: application/json`),
  exceto no upload de arquivos (`multipart/form-data`) e na geração de PDF e DOCX.
- Erros vêm como `{ "erro": "mensagem" }`. Em falhas de leitura de documento, a API
  também envia `detalhe` com o motivo técnico.
- Cursos válidos e períodos (1 a 10) estão em `GET /api/constantes`.

## 2. Autenticação e autorização

1. O app envia e-mail, senha e perfil em `POST /api/auth/login`.
2. A API responde com `{ "usuario": {...}, "token": "<token>" }`. O token é um **JWT**,
   válido por **12 horas** (30 dias se a opção "manter conectado" for enviada, o que o
   app não usa).
3. O app guarda o token em armazenamento seguro e o envia em todas as chamadas protegidas:

```http
Authorization: Bearer <token>
```

4. Sem token a API responde **401** ("Sessão não encontrada. Faça login novamente.");
   com token inválido ou vencido, **401** ("Sessão expirada. Faça login novamente.").

### Permissões por perfil

| Perfil | Acesso |
| --- | --- |
| **Professor** | Banco de questões e provas **dos cursos em que está cadastrado**. Não revisa provas. |
| **Direção** | Todos os cursos. Vê as provas enviadas (não vê rascunhos) e é a única que pode revisar (aprovar, reprovar, deixar em análise). |
| **Repografia** | **Nada** em `/api/questoes` (responde 403). Em `/api/provas`, só lista as aprovadas, baixa o PDF (`GET /api/provas/:id/previa-pdf`) e marca a impressão (`PATCH /api/provas/:id/impressao`). |

## 3. Códigos de status e como o app trata

| Código | Quando acontece | Tratamento no app |
| --- | --- | --- |
| **200 / 201** | Sucesso (201 quando cria um registro) | Mostra o resultado; no upload, exibe o texto lido, o aviso de sucesso e dispara a notificação local |
| **400** | Dados inválidos ou arquivo recusado (formato, tamanho acima do limite da API) | Mostra a mensagem da API (`erro`) |
| **401** | Sem sessão, token vencido ou, no login, e-mail ou senha incorretos | Se a mensagem começa com "Sessão", o app apaga o token e volta ao login. No login, mostra a mensagem |
| **403** | Sem permissão para a ação (perfil, curso), perfil escolhido diferente do da conta ou e-mail ainda não confirmado | Mostra a mensagem da API. No envio de documento, mostra "Seu perfil não tem permissão para enviar documentos (403)" |
| **404** | Registro não encontrado | Mostra a mensagem da API |
| **413** | Corpo da requisição acima do limite da hospedagem (cerca de 4,5 MB na Vercel) | "O arquivo é grande demais para o servidor." (o app já bloqueia acima de 4 MB antes de enviar) |
| **5xx** | Falha no servidor | Mostra a mensagem da API ou "Erro N ao falar com o servidor." |
| Sem resposta | Sem internet ou servidor fora do ar | "Sem conexão com o servidor...", com faixa vermelha no app |

## 4. Endpoints usados pelo aplicativo

Marcação: 🔓 não exige token · 🔒 exige token.

### 4.1 Autenticação e conta

| Método e caminho | Acesso | Descrição |
| --- | --- | --- |
| `POST /api/auth/login` | 🔓 | Entrar |
| `POST /api/auth/registrar` | 🔓 | Criar conta |
| `POST /api/auth/reenviar-verificacao` | 🔓 | Reenviar o e-mail de confirmação |
| `POST /api/auth/esqueci-senha` | 🔓 | Pedir a recuperação de senha |
| `GET /api/auth/me` | 🔒 | Dados do usuário logado (usado para restaurar a sessão) |
| `POST /api/auth/logout` | 🔓 | Encerrar a sessão (o app também apaga o token guardado) |
| `PUT /api/auth/perfil` | 🔒 | Atualizar dados do perfil |
| `POST /api/auth/alterar-senha` | 🔒 | Alterar a senha |
| `DELETE /api/auth/conta` | 🔒 | Excluir a conta |
| `GET /api/constantes` | 🔓 | Lista de cursos e períodos válidos |
| `POST /api/auth/entrada-direta` | 🔓 | Só no modo sem login (`loginAtivo = false`); a API só aceita com `SEM_LOGIN=true` e a chave configurada, e responde 404 fora disso |

#### `POST /api/auth/login`

Corpo:

```json
{ "email": "professor@exemplo.com", "senha": "********", "perfil": "professor" }
```

`perfil` é `professor`, `direcao` ou `repografia`.

Resposta **200**:

```json
{
  "usuario": {
    "id": "…", "nome": "…", "email": "…", "perfil": "professor",
    "instituicao": "", "cargo": "", "cursos": ["Direito"],
    "notificacoesEmail": true, "idioma": "pt-BR", "emailVerificado": true,
    "criadoEm": "2026-11-01T12:00:00.000Z"
  },
  "token": "<token>"
}
```

Erros: **401** `{"erro":"E-mail ou senha incorretos."}`; **403** com
`emailNaoVerificado: true` (conta sem confirmação por e-mail); **403** quando o perfil
escolhido não é o da conta.

#### `POST /api/auth/registrar`

Corpo: `nome`, `email`, `senha`, `perfil`, `cursos` (lista, para professor),
`instituicao` e `cargo` (opcionais) e `codigoConvite` (obrigatório para Direção e
Repografia). A senha precisa ter no mínimo 10 caracteres, com maiúscula, minúscula,
número e caractere especial. Resposta **201** com `usuario` e `mensagem`. A conta nasce
sem sessão: o login só é liberado depois de confirmar o e-mail.

#### `GET /api/auth/me`

Cabeçalho `Authorization: Bearer <token>`. Resposta **200**: `{ "usuario": {...} }`.
**401** se o token for inválido.

### 4.2 Questões (Professor e Direção; Repografia recebe 403)

| Método e caminho | Descrição |
| --- | --- |
| `GET /api/questoes?limite=50` | Lista as questões (limite de 1 a 100, padrão 50). Professor só vê os seus cursos |
| `POST /api/questoes` | Cria uma questão |
| `PUT /api/questoes/:id` | Atualiza uma questão |
| `DELETE /api/questoes/:id` | Exclui uma questão |

Corpo de criação e edição (JSON): `texto` (obrigatório), `tipo`, `assunto`, `curso`,
`periodo`, `valor`, entre outros campos. `GET` responde **200** com
`{ "questoes": [ { "id", "texto", "assunto", "curso", "periodo", "tipo", "valor", ... } ] }`;
`POST` responde **201** com a questão criada.
**403** se o professor não leciona no curso da questão.

### 4.3 Provas

| Método e caminho | Quem usa | Descrição |
| --- | --- | --- |
| `GET /api/provas?limite=20` | Todos | Lista provas (limite de 1 a 50). A Direção vê só as enviadas; a Repografia, só as aprovadas |
| `POST /api/provas/rascunho` | Professor | Salva a prova como rascunho (**201** nova, **200** atualizada) |
| `POST /api/provas/enviar` | Professor | Envia a prova para a Direção e avisa por e-mail |
| `DELETE /api/provas/:id` | Professor | Exclui uma prova |
| `PATCH /api/provas/:id/revisao` | Direção | Corpo: `status`, `comentario`, `questoesReprovadas`. **403** para outros perfis |
| `GET /api/provas/:id/previa-pdf` | Direção, Repografia | Baixa o PDF da prova |
| `PATCH /api/provas/:id/impressao` | Repografia | Corpo `{ "impressa": true }`; só vale para prova aprovada |
| `POST /api/provas/gerar-pdf` | Professor | Gera o PDF da prova montada |
| `POST /api/provas/gerar-docx` | Professor | Gera o DOCX da prova montada |

Corpo de `rascunho`, `enviar` e `gerar-*`: `titulo`, `curso`, `periodo`, `etapa`,
`data`, `valorProva`, `professor`, `instrucoes`, `linhasResposta`, `questaoIds` (de 1
a 60 itens) e, para atualizar uma prova existente, `id`.

### 4.4 Envio de documento (upload)

| Método e caminho | Formato aceito |
| --- | --- |
| `POST /api/questoes/extrair-pdf` | PDF (`application/pdf`) |
| `POST /api/questoes/extrair-imagem` | Imagem (JPG, PNG, WEBP, GIF, BMP ou TIFF) |

- **Cabeçalhos:** `Authorization: Bearer <token>` e `Content-Type: multipart/form-data`
  (com o `boundary`, montado pelo cliente HTTP).
- **Corpo:** um campo `arquivo` com o arquivo. O tipo MIME enviado precisa bater com o
  formato da rota.
- **Limites:** 10 MB na API; o app limita a **4 MB** por causa do limite de corpo da
  hospedagem (cerca de 4,5 MB na Vercel).
- O arquivo é processado em memória e **não é guardado**.

Resposta **200** do PDF:

```json
{ "nomeArquivo": "prova.pdf", "paginas": 5, "texto": "…texto extraído…" }
```

Resposta **200** da imagem (OCR):

```json
{ "nomeArquivo": "foto.jpg", "texto": "…texto reconhecido…", "confianca": 87 }
```

Erros: **400** sem arquivo ("Nenhum arquivo enviado. Use o campo \"arquivo\"."), com
formato recusado ou acima do limite da API; **401** sem sessão; **403** para a Repografia
("Repografia não tem acesso ao banco de questões."); **500** se a leitura falhar
(`erro` e `detalhe`).

## 5. Exemplo: login e envio de um PDF

```http
POST /api/auth/login
Content-Type: application/json

{ "email": "…", "senha": "…", "perfil": "professor" }
```

```http
POST /api/questoes/extrair-pdf
Authorization: Bearer <token>
Content-Type: multipart/form-data; boundary=…

(campo "arquivo" com o PDF)
```
