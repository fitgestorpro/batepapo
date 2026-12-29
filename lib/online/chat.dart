import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../tema.dart';

const respostasRapidas = [
  'Olá! Como posso ajudar?',
  'Vou preparar seu orçamento.',
  'Pedido recebido, obrigado!',
];

class ChatOnline extends StatefulWidget {
  final String outroUid;
  final String nome;

  const ChatOnline({super.key, required this.outroUid, required this.nome});

  @override
  State<ChatOnline> createState() => _ChatOnlineState();
}

class _ChatOnlineState extends State<ChatOnline> {
  final _texto = TextEditingController();
  final _eu = FirebaseAuth.instance.currentUser!.uid;
  late final CollectionReference<Map<String, dynamic>> _mensagens;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _fluxo;

  @override
  void initState() {
    super.initState();
    final ids = [_eu, widget.outroUid]..sort();
    _mensagens = FirebaseFirestore.instance
        .collection('chats/${ids.join('_')}/mensagens');
    _fluxo = _mensagens
        .orderBy('em', descending: true)
        .limit(100)
        .snapshots();
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final t = _texto.text.trim();
    if (t.isEmpty) return;
    _texto.clear();
    final avisos = ScaffoldMessenger.of(context);
    try {
      await _mensagens.add(
          {'de': _eu, 'texto': t, 'em': FieldValue.serverTimestamp()});
    } on FirebaseException catch (e) {
      avisos.showSnackBar(
          SnackBar(content: Text('Não enviada (${e.code})')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.nome)),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _fluxo,
                  builder: (context, s) => ListView(
                    reverse: true,
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (final d in s.data?.docs ?? [])
                        Align(
                          alignment: d['de'] == _eu
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 3),
                            padding: const EdgeInsets.all(10),
                            constraints: const BoxConstraints(maxWidth: 280),
                            decoration: BoxDecoration(
                              color: d['de'] == _eu
                                  ? Cores.balaoMeu
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text('${d['texto']}'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final r in respostasRapidas)
                      Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ActionChip(
                          label: Text(r),
                          onPressed: () => _texto.text = r,
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _texto,
                      decoration:
                          const InputDecoration(hintText: 'Mensagem'),
                      onSubmitted: (_) => _enviar(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Enviar',
                    icon: const Icon(Icons.send),
                    onPressed: _enviar,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}
