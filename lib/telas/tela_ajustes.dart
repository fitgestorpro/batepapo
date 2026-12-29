// ============================================================
// TELA: AJUSTES
// ------------------------------------------------------------
// A gaveta de configurações do app: conta (com trocar
// senha e excluir conta no online), notificações (com
// prévia), aparência (tema escuro e tamanho da fonte),
// privacidade (subpágina própria), dados (só no demo)
// e sobre.
// - No modo demonstração, é a TERCEIRA aba da barra de
//   baixo (Conversas / Status / Ajustes).
// - No modo online, abre pelo item "Ajustes" no fim da
//   tela Meu Perfil — e ganha o e-mail da conta e o
//   botão de sair.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_config.dart';
import '../notificacoes.dart';
import '../repositorio.dart';
import 'tela_perfil.dart';
import 'tela_privacidade.dart';

class TelaAjustes extends StatelessWidget {
  /// true = modo online: mostra o e-mail da conta e o
  /// "Sair da conta", e esconde os dados da demonstração.
  final bool online;

  const TelaAjustes({super.key, this.online = false});

  /// E-mail de quem está logado (só no online). Se algo
  /// falhar, devolve null e a tela avisa que não deu
  /// pra identificar.
  String? get _emailLogado {
    try {
      return FirebaseAuth.instance.currentUser?.email;
    } catch (_) {
      return null;
    }
  }

  /// Id de quem está logado (só no online), pra abrir o
  /// Meu Perfil no modo certo.
  String? get _uidLogado {
    try {
      return FirebaseAuth.instance.currentUser?.uid;
    } catch (_) {
      return null;
    }
  }

  /// Pergunta e, se a pessoa confirmar, sai da conta e
  /// volta pra raiz — o portão de entrada (que escuta o
  /// estado da conta) mostra a tela de login sozinho.
  Future<void> _confirmarSair(BuildContext context) async {
    final nav = Navigator.of(context);
    final sair = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Sair da conta?'),
        content: const Text(
            'Você vai precisar entrar de novo pra usar o app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Sair'),
          ),
        ],
      ),
    );
    if (sair != true) return;
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {
      // Sem rede: mesmo assim volta pra tela de entrada.
    }
    nav.popUntil((route) => route.isFirst);
  }

  /// TROCAR SENHA (só online): pede a senha nova e
  /// chama o Firebase Auth. Erros viram mensagens
  /// amigáveis — o caso clássico é o "entre de novo",
  /// que o Google exige quando o login é antigo.
  Future<void> _trocarSenha(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final controle = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Trocar senha'),
        content: TextField(
          controller: controle,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Nova senha',
            hintText: 'Pelo menos 6 caracteres',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Trocar'),
          ),
        ],
      ),
    );
    final nova = controle.text;
    controle.dispose();
    if (ok != true) return;
    try {
      await FirebaseAuth.instance.currentUser?.updatePassword(nova);
      messenger.showSnackBar(
        const SnackBar(content: Text('Senha trocada!')),
      );
    } on FirebaseAuthException catch (e) {
      final mensagem = switch (e.code) {
        'weak-password' => 'Senha muito fraca: use 6 ou mais caracteres.',
        'requires-recent-login' =>
          'Por segurança, saia da conta, entre de novo e tente outra vez.',
        _ => 'Não deu pra trocar a senha agora. Tente de novo.',
      };
      messenger.showSnackBar(SnackBar(content: Text(mensagem)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(
            content: Text('Não deu pra trocar a senha agora.')),
      );
    }
  }

  /// EXCLUIR MINHA CONTA (só online): confirmação
  /// forte. Apaga a conta do Auth e a ficha do
  /// servidor (users/{uid}) e sai. Se o Google exigir
  /// login recente, avisa e NÃO apaga nada.
  Future<void> _excluirConta(BuildContext context) async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Excluir minha conta?'),
        content: const Text(
            'Isso apaga sua conta e sua ficha de perfil do '
            'servidor, pra sempre. Não tem como desfazer.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text(
              'Excluir pra sempre',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final usuario = FirebaseAuth.instance.currentUser;
    if (usuario == null) return;
    try {
      // Primeiro a conta do Auth: se o Google barrar
      // (login antigo), nada foi apagado ainda.
      await usuario.delete();
    } on FirebaseAuthException catch (e) {
      final mensagem = e.code == 'requires-recent-login'
          ? 'Por segurança, saia da conta, entre de novo e tente excluir outra vez.'
          : 'Não deu pra excluir a conta agora. Tente de novo.';
      messenger.showSnackBar(SnackBar(content: Text(mensagem)));
      return;
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Não deu pra excluir agora.')),
      );
      return;
    }
    // Depois a ficha do servidor (best-effort) e a saída.
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(usuario.uid)
          .delete();
    } catch (_) {
      // A conta já foi; a ficha órfã é limpa pela
      // administração (ver pendência no PROJETO).
    }
    try {
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
    nav.popUntil((route) => route.isFirst);
  }


  /// APAGAR TODAS AS CONVERSAS (demo): confirma, esvazia
  /// as mensagens de todas as conversas (os contatos
  /// ficam na lista) e avisa.
  Future<void> _confirmarApagarConversas(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Apagar todas as conversas?'),
        content: const Text(
            'Esvazia as mensagens de todas as conversas. '
            'Os contatos continuam na lista.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text(
              'Apagar',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    repositorio.apagarTodasConversas();
    messenger.showSnackBar(
      const SnackBar(content: Text('Conversas apagadas.')),
    );
  }

  /// TAMANHO DA FONTE: escolhe Pequena/Média/Grande
  /// numa cartelinha de opções.
  Future<void> _escolherFonte(BuildContext context) async {
    String rotulo(String v) => switch (v) {
          'pequena' => 'Pequena',
          'grande' => 'Grande',
          _ => 'Média',
        };
    final escolha = await showDialog<String>(
      context: context,
      builder: (dialogo) => SimpleDialog(
        title: const Text('Tamanho da fonte'),
        children: [
          for (final v in const ['pequena', 'media', 'grande'])
            RadioListTile<String>(
              value: v,
              groupValue: repositorio.tamanhoFonte,
              title: Text(rotulo(v)),
              onChanged: (valor) => Navigator.pop(dialogo, valor),
            ),
        ],
      ),
    );
    if (escolha != null) repositorio.definirTamanhoFonte(escolha);
  }

  /// Pergunta e, se a pessoa confirmar, apaga o que foi
  /// salvo na demonstração e volta pra lista de conversas.
  Future<void> _confirmarRedefinir(BuildContext context) async {
    final nav = Navigator.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: const Text('Redefinir demonstração?'),
        content: const Text(
            'Apaga as conversas, os status e o perfil salvos '
            'neste aparelho e volta pros dados de exemplo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogo, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogo, true),
            child: const Text('Redefinir'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    repositorio.redefinirDemo();
    nav.popUntil((route) => route.isFirst);
  }

  /// O título de uma seção, no estilo iPhone: letrinha
  /// cinza acima do cartão branco.
  Widget _tituloSecao(String texto) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Text(
        texto,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: Colors.grey.shade600,
        ),
      ),
    );
  }

  /// O cartão branco arredondado que segura os itens
  /// de uma seção.
  Widget _cartao(List<Widget> filhos) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: filhos),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ajustes')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ---------- CONTA ----------
          _tituloSecao('Conta'),
          _cartao([
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Meu perfil'),
              subtitle: const Text('Nome, recado e foto'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TelaPerfil(meuUid: online ? _uidLogado : null),
                ),
              ),
            ),
            if (online) ...[
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.email_outlined),
                title: const Text('E-mail da conta'),
                subtitle: Text(_emailLogado ?? 'Não identificado'),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: const Text('Trocar senha'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _trocarSenha(context),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.logout, color: Colors.red),
                title: const Text(
                  'Sair da conta',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () => _confirmarSair(context),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading:
                    const Icon(Icons.delete_forever_outlined, color: Colors.red),
                title: const Text(
                  'Excluir minha conta',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text('Apaga a conta pra sempre'),
                onTap: () => _excluirConta(context),
              ),
            ],
          ]),

          // ---------- NOTIFICAÇÕES ----------
          _tituloSecao('Notificações'),
          _cartao([
            ListenableBuilder(
              listenable: repositorio,
              builder: (context, _) => Column(
                children: [
                  SwitchListTile(
                    title: const Text('Avisos de mensagens novas'),
                    subtitle: const Text('Apitar quando chegar mensagem'),
                    value: repositorio.notificacoesAtivas,
                    onChanged: (valor) {
                      // Salva o ajuste no aparelho...
                      repositorio.definirNotificacoesAtivas(valor);
                      // ...e sincroniza o serviço de notificações.
                      Notificacoes.ativas = valor;
                    },
                  ),
                  const Divider(height: 1, indent: 16),
                  SwitchListTile(
                    title: const Text('Mostrar prévia da mensagem'),
                    subtitle: const Text(
                        'Desligado, o aviso mostra só "Nova mensagem"'),
                    value: repositorio.mostrarPrevia,
                    onChanged: (valor) {
                      repositorio.definirMostrarPrevia(valor);
                      Notificacoes.mostrarPrevia = valor;
                    },
                  ),
                ],
              ),
            ),
          ]),

          // ---------- APARÊNCIA ----------
          _tituloSecao('Aparência'),
          _cartao([
            ListenableBuilder(
              listenable: repositorio,
              builder: (context, _) => Column(
                children: [
                  SwitchListTile(
                    title: const Text('Tema escuro'),
                    subtitle: const Text('Paleta escura do app'),
                    value: repositorio.temaEscuro,
                    onChanged: repositorio.definirTemaEscuro,
                  ),
                  const Divider(height: 1, indent: 16),
                  ListTile(
                    leading: const Icon(Icons.format_size),
                    title: const Text('Tamanho da fonte'),
                    subtitle: Text(switch (repositorio.tamanhoFonte) {
                      'pequena' => 'Pequena',
                      'grande' => 'Grande',
                      _ => 'Média',
                    }),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _escolherFonte(context),
                  ),
                ],
              ),
            ),
          ]),

          // ---------- PRIVACIDADE ----------
          _tituloSecao('Privacidade'),
          _cartao([
            ListTile(
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacidade'),
              subtitle: const Text(
                  'Recado, foto, confirmação de leitura e PIN'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TelaPrivacidade(
                    online: online,
                    meuUid: online ? _uidLogado : null,
                  ),
                ),
              ),
            ),
          ]),

          // ---------- DADOS (só na demonstração) ----------
          if (!online) ...[
            _tituloSecao('Dados'),
            _cartao([
              ListTile(
                leading:
                    const Icon(Icons.delete_sweep_outlined, color: Colors.red),
                title: const Text(
                  'Apagar todas as conversas',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text(
                    'Esvazia as mensagens; os contatos ficam'),
                onTap: () => _confirmarApagarConversas(context),
              ),
              const Divider(height: 1, indent: 16),
              ListTile(
                leading: const Icon(Icons.restart_alt, color: Colors.red),
                title: const Text(
                  'Redefinir demonstração',
                  style: TextStyle(color: Colors.red),
                ),
                subtitle: const Text(
                    'Apaga o que foi salvo e volta pros exemplos'),
                onTap: () => _confirmarRedefinir(context),
              ),
            ]),
          ],

          // ---------- SOBRE ----------
          _tituloSecao('Sobre'),
          _cartao(const [
            ListTile(
              leading: Icon(Icons.info_outline),
              title: Text(AppConfig.nomeApp),
              subtitle: Text('Versão 1.0'),
            ),
            Divider(height: 1, indent: 16),
            Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Um app de mensagens feito para pequenos '
                'negócios e autônomos.',
              ),
            ),
          ]),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
