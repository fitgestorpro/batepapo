import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../app_config.dart';
import 'chat.dart';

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
      await db
          .doc('users/${eu.uid}/contatos/${achado['uid']}')
          .set({'nome': achado['nome']});
      // Faz a conversa aparecer também para a outra pessoa.
      await db
          .doc('users/${achado['uid']}/contatos/${eu.uid}')
          .set({'nome': eu.displayName ?? eu.email});
    } on FirebaseException catch (e) {
      avisos.showSnackBar(
          SnackBar(content: Text('Não deu certo (${e.code})')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConfig.nomeApp),
        actions: [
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
            .collection('users/$uid/contatos')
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
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text('${d['nome']}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ChatOnline(outroUid: d.id, nome: '${d['nome']}'),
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
