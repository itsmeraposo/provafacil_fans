import 'package:flutter/material.dart';

import '../app_state.dart';
import '../api.dart';
import '../config.dart';
import '../models.dart';
import '../theme.dart';
import '../validators.dart';
import '../widgets/common.dart';
import 'cadastro_screen.dart';
import 'direcao/painel_direcao_screen.dart';
import 'professor/painel_professor_screen.dart';
import 'recuperar_senha_screen.dart';
import 'repografia/painel_repografia_screen.dart';

/// Tela inicial da aplicação: login.
///
/// Autentica no servidor (`POST /api/auth/login`). O campo "Entrar como"
/// precisa bater com o perfil da conta; em seguida o app abre o painel
/// do perfil (professor, direção ou repografia).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  Perfil _perfilSelecionado = Perfil.professor;
  bool _carregando = false;
  String? _erro;
  bool _emailNaoVerificado = false;

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _carregando = true;
      _erro = null;
      _emailNaoVerificado = false;
    });

    try {
      await AppState.instancia.entrar(
        email: _emailController.text,
        senha: _senhaController.text,
        perfil: _perfilSelecionado,
      );
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = erro.mensagem;
        _emailNaoVerificado = erro.dados?['emailNaoVerificado'] == true;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível entrar. Tente novamente.';
      });
      return;
    }

    if (!mounted) return;
    setState(() => _carregando = false);
    _abrirPainel();
  }

  /// Abre o painel do perfil da sessão atual.
  void _abrirPainel() {
    final destino = switch (AppState.instancia.usuarioAtual!.perfil) {
      Perfil.professor => const PainelProfessorScreen(),
      Perfil.direcao => const PainelDirecaoScreen(),
      Perfil.repografia => const PainelRepografiaScreen(),
    };

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => destino),
      (rota) => false,
    );
  }

  /// MODO SEM LOGIN (`loginAtivo = false`): entra direto no perfil escolhido.
  Future<void> _entrarDireto(Perfil perfil) async {
    if (_carregando) return;
    setState(() {
      _carregando = true;
      _erro = null;
    });
    try {
      await AppState.instancia.entrarSemLogin(perfil);
    } on ApiException catch (erro) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = erro.mensagem;
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregando = false;
        _erro = 'Não foi possível entrar. Tente novamente.';
      });
      return;
    }
    if (!mounted) return;
    setState(() => _carregando = false);
    _abrirPainel();
  }

  Widget _telaAcessoDireto() {
    return Scaffold(
      appBar: Navigator.of(context).canPop()
          ? AppBar(
              backgroundColor: AppColors.paper,
              scrolledUnderElevation: 0,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Acesso direto',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'O login está desligado nesta etapa. Escolha o perfil '
                    'para entrar, sem e-mail nem senha.',
                    style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
                  ),
                  const SizedBox(height: 20),
                  if (_erro != null) ...[
                    Text(_erro!,
                        style: const TextStyle(
                            color: AppColors.claret, fontSize: 12.5)),
                    const SizedBox(height: 10),
                  ],
                  if (_carregando)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: LinearProgressIndicator(),
                    ),
                  for (final perfil in Perfil.values)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => _entrarDireto(perfil),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: corDoPerfil(perfil.chave), width: 1.2),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Entrar como ${perfil.rotulo}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 14,
                                        color: corDoPerfil(perfil.chave),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      perfil.descricao,
                                      style: const TextStyle(
                                          color: AppColors.inkMuted,
                                          fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right,
                                  color: AppColors.inkFaint),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _reenviarVerificacao() async {
    try {
      final mensagem = await AppState.instancia
          .reenviarVerificacao(_emailController.text);
      if (mounted) mostrarMensagem(context, mensagem);
    } catch (erro) {
      if (mounted) mostrarMensagem(context, textoDoErro(erro));
    }
  }

  Future<void> _abrirCadastro() async {
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const CadastroScreen()),
    );
    if (email != null && mounted) {
      setState(() => _emailController.text = email);
    }
  }

  void _abrirRecuperarSenha() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            RecuperarSenhaScreen(emailInicial: _emailController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!loginAtivo) return _telaAcessoDireto();
    return Scaffold(
      // Mostra a seta de voltar (para a tela de boas-vindas) só quando há
      // uma tela anterior; após "Sair" o login abre sem ela.
      appBar: Navigator.of(context).canPop()
          ? AppBar(
              backgroundColor: AppColors.paper,
              scrolledUnderElevation: 0,
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.ink,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: const Text(
                            'PF',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Text(
                          'ProvaFácil',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'FANS — Faculdade de Nova Serrana',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.inkMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 32),
                    const Text(
                      'Entrar',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      key: const Key('campo-email'),
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: 'E-mail'),
                      keyboardType: TextInputType.emailAddress,
                      validator: validarEmail,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('campo-senha'),
                      controller: _senhaController,
                      decoration: const InputDecoration(labelText: 'Senha'),
                      obscureText: true,
                      validator: (valor) => (valor == null || valor.isEmpty)
                          ? 'Informe sua senha'
                          : null,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Entrar como',
                      style: TextStyle(
                        color: AppColors.inkMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...Perfil.values.map(_opcaoPerfil),
                    if (_erro != null) ...[
                      const SizedBox(height: 4),
                      Text(_erro!,
                          key: const Key('erro-login'),
                          style: const TextStyle(
                              color: AppColors.claret, fontSize: 12.5)),
                      if (_emailNaoVerificado)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: _reenviarVerificacao,
                            child: const Text('Reenviar e-mail de confirmação'),
                          ),
                        ),
                    ],
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _abrirRecuperarSenha,
                      child: const Text('Esqueci minha senha'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton(
                      key: const Key('botao-entrar'),
                      onPressed: _carregando ? null : _entrar,
                      child: _carregando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Entrar'),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: TextButton(
                        onPressed: _abrirCadastro,
                        child: const Text('Ainda não tem conta? Cadastre-se'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _opcaoPerfil(Perfil perfil) {
    final selecionado = perfil == _perfilSelecionado;
    final cor = corDoPerfil(perfil.chave);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => setState(() => _perfilSelecionado = perfil),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selecionado ? cor.withOpacity(0.08) : AppColors.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: selecionado ? cor : AppColors.rule,
              width: selecionado ? 1.4 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selecionado
                    ? Icons.radio_button_checked
                    : Icons.radio_button_off,
                size: 18,
                color: selecionado ? cor : AppColors.inkFaint,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      perfil.rotulo,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: selecionado ? cor : AppColors.ink,
                      ),
                    ),
                    Text(
                      perfil.descricao,
                      style: const TextStyle(
                        color: AppColors.inkMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
