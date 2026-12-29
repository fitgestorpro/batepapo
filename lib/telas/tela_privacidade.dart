// ============================================================
// TELA: PRIVACIDADE (subpágina dos Ajustes)
// ------------------------------------------------------------
// Os controles "estilo WhatsApp" de quem vê o quê:
// - quem pode ver meu RECADO e minha FOTO de perfil
//   (todos os usuários logados ou ninguém) — salvo no
//   aparelho e, no modo online, também na ficha do
//   servidor (users/{uid}), pros outros aparelhos
//   respeitarem;
// - confirmações de leitura ("Lida") liga/desliga;
// - bloqueio do app por PIN de 4 dígitos.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../repositorio.dart';

class TelaPrivacidade extends StatelessWidget {
  /// true = modo online (grava também no servidor).
  final bool online;

  /// Id do usuário logado (só no online).
  final String? meuUid;

  const TelaPrivacidade({super.key, this.online = false, this.meuUid});

  /// Grava uma visibilidade no servidor (best-effort:
  /// sem rede, fica salva no aparelho e vale aqui).
  Future<void> _gravarOnline(String campo, String valor) async {
    if (!online || meuUid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(meuUid)
          .set({campo: valor}, SetOptions(merge: true));
    } catch (_) {
      // Silêncio: a cópia do aparelho já foi salva.
    }
  }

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

  Widget _cartao(List<Widget> filhos) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(children: filhos),
    );
  }

  /// As duas opções de visibilidade ('todos'/'ninguem')
  /// pra um campo do perfil (recado ou foto).
  List<Widget> _opcoesVisibilidade({
    required String atual,
    required void Function(String) aoMudar,
  }) {
    Widget opcao(String valor, String rotulo, String detalhe) {
      return RadioListTile<String>(
        value: valor,
        groupValue: atual,
        onChanged: (v) {
          if (v != null) aoMudar(v);
        },
        title: Text(rotulo),
        subtitle: Text(detalhe),
      );
    }

    return [
      opcao('todos', 'Todos os usuários logados',
          'Qualquer pessoa com conta no app vê'),
      const Divider(height: 1, indent: 16),
      opcao('ninguem', 'Ninguém', 'Fica escondido de todo mundo'),
    ];
  }

  // --------------------------------------------------------
  // PIN: diálogos de criar, alterar e desligar.
  // --------------------------------------------------------

  /// Campo de PIN: 4 dígitos, teclado numérico, escondido.
  Widget _campoPin(TextEditingController controle, String rotulo) {
    return TextField(
      controller: controle,
      keyboardType: TextInputType.number,
      obscureText: true,
      maxLength: 4,
      decoration: InputDecoration(labelText: rotulo),
    );
  }

  bool _pinValido(String pin) =>
      pin.length == 4 && int.tryParse(pin) != null;

  /// CRIAR o PIN: digitar duas vezes, iguais.
  Future<void> _criarPin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    var erro = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Criar PIN de bloqueio'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _campoPin(c1, 'Digite o PIN (4 dígitos)'),
              _campoPin(c2, 'Repita o PIN'),
              if (erro.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(erro,
                      style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogo, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!_pinValido(c1.text)) {
                  setLocal(() => erro = 'O PIN precisa de 4 dígitos.');
                } else if (c1.text != c2.text) {
                  setLocal(() => erro = 'Os dois PINs não são iguais.');
                } else {
                  Navigator.pop(dialogo, true);
                }
              },
              child: const Text('Criar'),
            ),
          ],
        ),
      ),
    );
    final pin = c1.text;
    c1.dispose();
    c2.dispose();
    if (ok != true) return;
    repositorio.definirPin(pin);
    messenger.showSnackBar(
      const SnackBar(
          content: Text('Bloqueio por PIN ligado. '
              'Ele será pedido na próxima abertura do app.')),
    );
  }


  /// ALTERAR o PIN: pede o atual e o novo (duas vezes).
  Future<void> _alterarPin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final cAtual = TextEditingController();
    final c1 = TextEditingController();
    final c2 = TextEditingController();
    var erro = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Alterar PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _campoPin(cAtual, 'PIN atual'),
              _campoPin(c1, 'PIN novo (4 dígitos)'),
              _campoPin(c2, 'Repita o PIN novo'),
              if (erro.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(erro,
                      style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogo, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!repositorio.pinConfere(cAtual.text)) {
                  setLocal(() => erro = 'O PIN atual está errado.');
                } else if (!_pinValido(c1.text)) {
                  setLocal(
                      () => erro = 'O PIN novo precisa de 4 dígitos.');
                } else if (c1.text != c2.text) {
                  setLocal(() => erro = 'Os dois PINs não são iguais.');
                } else {
                  Navigator.pop(dialogo, true);
                }
              },
              child: const Text('Alterar'),
            ),
          ],
        ),
      ),
    );
    final pin = c1.text;
    cAtual.dispose();
    c1.dispose();
    c2.dispose();
    if (ok != true) return;
    repositorio.definirPin(pin);
    messenger.showSnackBar(
      const SnackBar(content: Text('PIN alterado!')),
    );
  }

  /// DESLIGAR o bloqueio: só com o PIN atual.
  Future<void> _desligarPin(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final cAtual = TextEditingController();
    var erro = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogo) => StatefulBuilder(
        builder: (context, setLocal) => AlertDialog(
          title: const Text('Desligar o bloqueio?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Digite o PIN atual pra confirmar.'),
              _campoPin(cAtual, 'PIN atual'),
              if (erro.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(erro,
                      style: const TextStyle(color: Colors.red)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogo, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                if (!repositorio.pinConfere(cAtual.text)) {
                  setLocal(() => erro = 'PIN incorreto.');
                } else {
                  Navigator.pop(dialogo, true);
                }
              },
              child: const Text('Desligar'),
            ),
          ],
        ),
      ),
    );
    cAtual.dispose();
    if (ok != true) return;
    repositorio.removerPin();
    messenger.showSnackBar(
      const SnackBar(content: Text('Bloqueio por PIN desligado.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Privacidade')),
      body: ListenableBuilder(
        listenable: repositorio,
        builder: (context, _) {
          final perfil = repositorio.perfil;
          return ListView(
            padding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            children: [
              // ---------- RECADO ----------
              _tituloSecao('Quem pode ver meu recado'),
              _cartao(_opcoesVisibilidade(
                atual: perfil.visibilidadeRecado,
                aoMudar: (v) {
                  repositorio.atualizarPerfil(visibilidadeRecado: v);
                  _gravarOnline('visibilidadeRecado', v);
                },
              )),

              // ---------- FOTO ----------
              _tituloSecao('Quem pode ver minha foto de perfil'),
              _cartao(_opcoesVisibilidade(
                atual: perfil.visibilidadeFoto,
                aoMudar: (v) {
                  repositorio.atualizarPerfil(visibilidadeFoto: v);
                  _gravarOnline('visibilidadeFoto', v);
                },
              )),

              // ---------- CONFIRMAÇÕES DE LEITURA ----------
              _tituloSecao('Confirmações de leitura'),
              _cartao([
                SwitchListTile(
                  title: const Text('Mostrar "Lida"'),
                  subtitle: const Text(
                      'Desligado, suas mensagens param no '
                      '"Entregue" — igual ao WhatsApp'),
                  value: repositorio.confirmacoesLeitura,
                  onChanged: repositorio.definirConfirmacoesLeitura,
                ),
              ]),

              // ---------- BLOQUEIO POR PIN ----------
              _tituloSecao('Segurança'),
              _cartao([
                if (!repositorio.pinAtivo)
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Bloqueio por PIN'),
                    subtitle: const Text(
                        'Pedir um PIN de 4 dígitos ao abrir o app'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _criarPin(context),
                  )
                else ...[
                  ListTile(
                    leading: const Icon(Icons.pin_outlined),
                    title: const Text('Alterar PIN'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _alterarPin(context),
                  ),
                  const Divider(height: 1, indent: 16),
                  ListTile(
                    leading: const Icon(Icons.lock_open_outlined,
                        color: Colors.red),
                    title: const Text(
                      'Desligar o bloqueio',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () => _desligarPin(context),
                  ),
                ],
              ]),

              // ---------- TEXTO FIXO ----------
              _tituloSecao('Como funciona'),
              _cartao(const [
                Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Suas conversas só podem ser lidas por você e '
                    'pela outra pessoa. Seu nome aparece pros '
                    'usuários logados; o recado e a foto seguem as '
                    'escolhas acima. Nada é público na internet.',
                  ),
                ),
              ]),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }
}
