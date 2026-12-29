import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../telas/tela_chamada.dart';
import '../tema.dart';
import 'chamada.dart';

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
  late final String _chatId;
  late final CollectionReference<Map<String, dynamic>> _mensagens;
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _fluxo;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _assinatura;

  @override
  void initState() {
    super.initState();
    final ids = [_eu, widget.outroUid]..sort();
    _chatId = ids.join('_');
    _mensagens = FirebaseFirestore.instance
        .collection('chats/$_chatId/mensagens');
    _fluxo = _mensagens
        .orderBy('em', descending: true)
        .limit(100)
        .snapshots();
    _zerarNaoLidas();
    // Com a conversa ABERTA, toda mensagem DELA que chega
    // (ou já estava) é marcada como LIDA — é isso que
    // acende os tiques azuis no celular dela.
    _assinatura = _fluxo.listen((snap) {
      final pendentes = snap.docs.where((d) =>
          d['de'] == widget.outroUid && (d['status'] ?? '') != 'lida');
      if (pendentes.isEmpty) return;
      final batch = FirebaseFirestore.instance.batch();
      for (final d in pendentes) {
        batch.update(d.reference, {'status': 'lida'});
      }
      batch.commit().catchError((_) => null);
    });
  }

  @override
  void dispose() {
    _assinatura?.cancel();
    _texto.dispose();
    super.dispose();
  }

  /// Ao abrir a conversa, zera o MEU contador de não lidas
  /// no resumo da minha caixa de entrada.
  Future<void> _zerarNaoLidas() async {
    try {
      final ref = FirebaseFirestore.instance
          .doc('users/$_eu/conversas/$_chatId');
      final snap = await ref.get();
      if (snap.exists) await ref.update({'naoLidas': 0});
    } catch (_) {
      // Sem resumo ainda: nada a zerar.
    }
  }

  /// Envia a mensagem e atualiza TUDO de uma vez (pacote
  /// único): a mensagem, o documento da conversa e o resumo
  /// na caixa de entrada dos dois — ideia aproveitada da
  /// Fundação V1.
  Future<void> _enviar() async {
    final t = _texto.text.trim();
    if (t.isEmpty) return;
    _texto.clear();
    final avisos = ScaffoldMessenger.of(context);
    final db = FirebaseFirestore.instance;
    final eu = FirebaseAuth.instance.currentUser!;
    final agora = FieldValue.serverTimestamp();
    try {
      final batch = db.batch();
      batch.set(_mensagens.doc(), {
        'de': _eu,
        'texto': t,
        'em': agora,
        'status': 'enviada',
      });
      batch.set(
        db.doc('chats/$_chatId'),
        {
          'participantes': [_eu, widget.outroUid],
          'ultimaMensagem': t,
          'ultimaHora': agora,
        },
        SetOptions(merge: true),
      );
      batch.set(
        db.doc('users/$_eu/conversas/$_chatId'),
        {
          'comUid': widget.outroUid,
          'comNome': widget.nome,
          'ultimaMensagem': t,
          'hora': agora,
          'naoLidas': 0,
        },
        SetOptions(merge: true),
      );
      batch.set(
        db.doc('users/${widget.outroUid}/conversas/$_chatId'),
        {
          'comUid': _eu,
          'comNome': eu.displayName ?? 'Contato',
          'ultimaMensagem': t,
          'hora': agora,
          'naoLidas': FieldValue.increment(1),
        },
        SetOptions(merge: true),
      );
      await batch.commit();
    } on FirebaseException catch (e) {
      avisos.showSnackBar(
          SnackBar(content: Text('Não enviada (${e.code})')));
    }
  }

  /// Abre a tela de CHAMADA online (voz ou vídeo): a
  /// sinalização vai pelo Firestore e o áudio/vídeo vai
  /// direto de aparelho pra aparelho (WebRTC).
  void _abrirChamada(TipoChamada tipo) {
    final eu = FirebaseAuth.instance.currentUser!;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TelaChamada(
          nomeContato: widget.nome,
          tipo: tipo,
          servico: ServicoChamada(
            meuUid: _eu,
            meuNome: eu.displayName ?? 'Contato',
          ),
          outroUid: widget.outroUid,
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          actions: [
            IconButton(
              tooltip: 'Ligar',
              icon: const Icon(Icons.call),
              onPressed: () => _abrirChamada(TipoChamada.voz),
            ),
            IconButton(
              tooltip: 'Chamada de vídeo',
              icon: const Icon(Icons.videocam),
              onPressed: () => _abrirChamada(TipoChamada.video),
            ),
          ],
          // Nome e, embaixo, o RECADO do perfil da outra
          // pessoa (vem da ficha dela no servidor).
          title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .doc('users/${widget.outroUid}')
                .snapshots(),
            builder: (context, s) {
              final dados = s.data?.data();
              final recado = dados?['recado'] as String?;
              final verificado = dados?['verificado'] == true;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(widget.nome)),
                      if (verificado) ...[
                        const SizedBox(width: 5),
                        const SeloVerificado(tamanho: 16),
                      ],
                    ],
                  ),
                  if (recado != null && recado.isNotEmpty)
                    Text(
                      recado,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.normal,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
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
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: d['de'] == _eu
                                ? CrossAxisAlignment.end
                                : CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(top: 3),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                constraints:
                                    const BoxConstraints(maxWidth: 280),
                                decoration: BoxDecoration(
                                  color: d['de'] == _eu
                                      ? Cores.balaoMeu
                                      : Cores.balaoOutro,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${d['texto']}',
                                  style: TextStyle(
                                    color: d['de'] == _eu
                                        ? Colors.white
                                        : Cores.textoBarra,
                                  ),
                                ),
                              ),
                              // Nas MINHAS mensagens, o status
                              // ESCRITO embaixo do balão, estilo
                              // iPhone (Entregue / Lida).
                              if (d['de'] == _eu)
                                Padding(
                                  padding: const EdgeInsets.only(
                                      right: 4, bottom: 3),
                                  child: StatusMensagem(
                                    status: '${d['status'] ?? 'enviada'}',
                                  ),
                                ),
                            ],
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
