import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_config.dart';
import 'contatos.dart';
import 'push.dart';

/// Mostra o login ou as conversas, conforme a conta.
class Entrada extends StatelessWidget {
  const Entrada({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, s) =>
            s.data == null ? const Login() : const Contatos(),
      );
}

class Login extends StatefulWidget {
  const Login({super.key});

  @override
  State<Login> createState() => _LoginState();
}

class _LoginState extends State<Login> {
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _criando = false;
  bool _ocupado = false;

  @override
  void dispose() {
    _nome.dispose();
    _email.dispose();
    _senha.dispose();
    super.dispose();
  }

  Future<void> _entrar() async {
    final email = _email.text.trim().toLowerCase();
    final nome = _nome.text.trim();
    final avisos = ScaffoldMessenger.of(context);
    if (_criando && nome.isEmpty) {
      avisos.showSnackBar(const SnackBar(content: Text('Informe seu nome')));
      return;
    }
    setState(() => _ocupado = true);
    try {
      final auth = FirebaseAuth.instance;
      final conta = _criando
          ? await auth.createUserWithEmailAndPassword(
              email: email, password: _senha.text)
          : await auth.signInWithEmailAndPassword(
              email: email, password: _senha.text);
      final user = conta.user!;
      if (_criando) await user.updateDisplayName(nome);
      // Cadastro que permite ser encontrado pelo e-mail exato.
      await FirebaseFirestore.instance.doc('emails/$email').set({
        'uid': user.uid,
        'nome': _criando ? nome : (user.displayName ?? email),
      });
      // Ficha do perfil do usuário (nome e recado são
      // editáveis depois, na tela Meu Perfil). Ao entrar de
      // novo, NÃO sobrescreve o que a pessoa já editou.
      // No cadastro, a ficha nasce com a DATA DE CRIAÇÃO e
      // o contador de dias de uso zerado: é deles que sai o
      // SELO DE FIDELIDADE (6 meses de conta + 30 dias de
      // uso viram a conta verificada, sozinho).
      await FirebaseFirestore.instance.doc('users/${user.uid}').set(
        _criando
            ? {
                'nome': nome,
                'email': email,
                'recado': 'Olá! Estou usando o BatePapo.',
                'criadoEm': FieldValue.serverTimestamp(),
                'diasUso': 0,
                'ultimoDiaUso': FieldValue.serverTimestamp(),
              }
            : {'email': email},
        SetOptions(merge: true),
      );
      // Liga o push desta pessoa (salva o endereço de
      // aviso do aparelho na ficha). Se falhar, o login
      // continua do mesmo jeito.
      try {
        await registrarPushDoUsuario(user.uid);
      } catch (_) {
        // Push não pode atrapalhar a entrada.
      }
    } on FirebaseException catch (e) {
      avisos.showSnackBar(
          SnackBar(content: Text('Não deu certo (${e.code})')));
    }
    if (mounted) setState(() => _ocupado = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text(AppConfig.nomeApp)),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (_criando)
              TextField(
                controller: _nome,
                decoration: const InputDecoration(labelText: 'Seu nome'),
              ),
            TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'E-mail'),
            ),
            TextField(
              controller: _senha,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Senha (mínimo 6 caracteres)'),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _ocupado ? null : _entrar,
              child: Text(_criando ? 'Criar conta' : 'Entrar'),
            ),
            TextButton(
              onPressed: () => setState(() => _criando = !_criando),
              child: Text(_criando ? 'Já tenho conta' : 'Criar uma conta'),
            ),
          ],
        ),
      );
}
