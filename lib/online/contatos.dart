import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_config.dart';
import '../telas/tela_perfil.dart';
import '../tema.dart';
import 'chat.dart';

/// A caixa de entrada: uma linha por conversa, com última
/// mensagem, horário e contador de não lidas — alimentada
/// pelos resumos em users/{uid}/conversas (modelo
/// aproveitado da Fundação V1).
class Contatos extends StatelessWidget {
  const Contatos({super.key});

  Future<void> _adicionar(BuildContext context) async {
    final avisos = ScaffoldMessenger.of(context);
    var digitado = '';
    final email = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Nova conversa'),
        content: TextField(
          autofocus: true,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(labelText: 'E-mail da pessoa'),
          onChanged: (t) => digitado = t,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, digitado.trim().toLowerCase()),
            child: const Text('Adicionar'),
          ),
        ],
      ),
    );
    if (email == null || email.isEmpty || email.contains('/')) return;
    final db = FirebaseFirestore.instance;
    final eu = FirebaseAuth.instance.currentUser!;
    try {
      final achado = await db.doc('emails/$email').get();
      if (!achado.exists || achado['uid'] == eu.uid) {
        avisos.showSnackBar(
            const SnackBar(content: Text('Pessoa não encontrada')));
        return;
      }
      final outroUid = achado['uid'] as String;
      final ids = [eu.uid, outroUid]..sort();
      final chatId = ids.join('_');
      final agora = FieldValue.serverTimestamp();
      // Cria o resumo da conversa nas DUAS caixas de entrada:
      // ela já aparece pros dois lados.
      await db.doc('users/${eu.uid}/conversas/$chatId').set({
        'comUid': outroUid,
        'comNome': achado['nome'],
        'ultimaMensagem': '',
        'hora': agora,
        'naoLidas': 0,
      }, SetOptions(merge: true));
      await db.doc('users/$outroUid/conversas/$chatId').set({
        'comUid': eu.uid,
        'comNome': eu.displayName ?? eu.email,
        'ultimaMensagem': '',
        'hora': agora,
        'naoLidas': 0,
      }, SetOptions(merge: true));
    } on FirebaseException catch (e) {
      avisos.showSnackBar(
          SnackBar(content: Text('Não deu certo (${e.code})')));
    }
  }

  /// Iniciais do avatar ("Maria Silva" vira "MS").
  String _iniciais(String nome) {
    final partes = nome.trim().split(RegExp(r'\s+'));
    if (partes.isEmpty || partes.first.isEmpty) return '?';
    String letra(String p) => String.fromCharCode(p.runes.first).toUpperCase();
    if (partes.length == 1) return letra(partes.first);
    return letra(partes.first) + letra(partes.last);
  }

  /// Formata o horário do resumo: hora de hoje, ou a data.
  String _hora(dynamic valor) {
    if (valor is! Timestamp) return '';
    final d = valor.toDate();
    final hoje = DateTime.now();
    final dois = (int n) => n.toString().padLeft(2, '0');
    if (d.year == hoje.year && d.month == hoje.month && d.day == hoje.day) {
      return '${dois(d.hour)}:${dois(d.minute)}';
    }
    return '${dois(d.day)}/${dois(d.month)}';
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.nomeApp),
        actions: [
          IconButton(
            tooltip: 'Meu perfil',
            icon: const Icon(Icons.account_circle),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TelaPerfil(meuUid: uid),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: FirebaseAuth.instance.signOut,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Nova conversa',
        onPressed: () => _adicionar(context),
        child: const Icon(Icons.person_add),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users/$uid/conversas')
            .orderBy('hora', descending: true)
            .snapshots(),
        builder: (context, s) {
          final docs = s.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
                child: Text('Toque no botão para começar uma conversa'));
          }
          return ListView(
            children: [
              for (final d in docs)
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Cores.coral,
                    child: Text(
                      _iniciais('${d['comNome'] ?? ''}'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  title: Text(
                    '${d['comNome'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    '${d['ultimaMensagem'] ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _hora(d['hora']),
                        style: TextStyle(
                          fontSize: 12,
                          color: (d['naoLidas'] ?? 0) > 0
                              ? Cores.coral
                              : Colors.grey,
                          fontWeight: (d['naoLidas'] ?? 0) > 0
                              ? FontWeight.bold
                              : FontWeight.normal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if ((d['naoLidas'] ?? 0) > 0)
                        CircleAvatar(
                          radius: 10,
                          backgroundColor: Cores.coral,
                          child: Text(
                            '${d['naoLidas']}',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatOnline(
                        outroUid: '${d['comUid']}',
                        nome: '${d['comNome'] ?? ''}',
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
