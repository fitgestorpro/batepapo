// ============================================================
// push.dart — o PUSH do modo online (FCM).
// ------------------------------------------------------------
// "Push" é o aviso que chega no celular mesmo com o
// app FECHADO, igual ao WhatsApp apitando.
//
// O que este arquivo faz (quando o Firebase estiver
// ligado de verdade):
// 1) Pega o "endereço de push" deste aparelho (o token
//    do FCM) e salva na ficha da pessoa (users/{uid},
//    campo fcmToken) — é pra esse endereço que o
//    servidor manda o aviso quando chega mensagem.
// 2) Escuta as mensagens de push que chegarem com o
//    app ABERTO e mostra a notificação na tela.
//
// ATENÇÃO — o que este arquivo NÃO faz sozinho:
// com o app fechado, quem acorda o celular é o
// servidor do Firebase, e alguém precisa MANDAR o
// aviso (uma Cloud Function ou um servidor nosso).
// Sem Firebase ligado e sem esse disparador, nada
// apita. Veja a seção NOTIFICAÇÕES no PROJETO.md.
//
// Enquanto os dados do Firebase estiverem vazios em
// firebase_config.dart, TUDO aqui fica inerte: as
// funções voltam sem fazer nada (modo demonstração
// intocado). E tudo roda em try/catch silencioso.
// ============================================================

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../firebase_config.dart';
import '../notificacoes.dart';

/// Handler das mensagens de push que chegam com o app
/// em segundo plano/fechado. Ele roda NUM PROCESSO
/// SEPARADO do app, por isso precisa ser uma função
/// solta (top-level) e ligar o Firebase de novo lá
/// dentro, com as mesmas opções manuais.
@pragma('vm:entry-point')
Future<void> _pushEmSegundoPlano(RemoteMessage mensagem) async {
  // Sem os dados do Firebase, não há o que fazer.
  if (firebaseOpcoes.projectId.isEmpty) return;
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp(options: firebaseOpcoes);
    // Com o app fechado, a notificação de "aviso" é
    // mostrada pelo próprio sistema a partir dos dados
    // que o servidor mandar. Aqui só garantimos que o
    // Firebase acordou ligado.
  } catch (_) {
    // Silêncio: push em segundo plano não pode travar.
  }
}

/// Liga o push da pessoa que acabou de entrar (login ou
/// cadastro). Guardar o token na ficha e escutar as
/// mensagens com o app aberto. Inerte e silencioso se
/// o Firebase não estiver configurado.
Future<void> registrarPushDoUsuario(String uid) async {
  // Modo demonstração (sem Firebase): nada a fazer.
  if (firebaseOpcoes.projectId.isEmpty) return;
  try {
    final mensagens = FirebaseMessaging.instance;

    // Registra quem cuida do push com o app fechado.
    FirebaseMessaging.onBackgroundMessage(_pushEmSegundoPlano);

    // O endereço de push deste aparelho, salvo na
    // ficha da pessoa pro servidor poder mandar aviso.
    final token = await mensagens.getToken();
    if (token != null) {
      await FirebaseFirestore.instance
          .doc('users/$uid')
          .set({'fcmToken': token}, SetOptions(merge: true));
    }

    // Se o endereço mudar (o sistema troca de tempos
    // em tempos), atualiza a ficha automaticamente.
    mensagens.onTokenRefresh.listen((novoToken) async {
      try {
        await FirebaseFirestore.instance
            .doc('users/$uid')
            .set({'fcmToken': novoToken}, SetOptions(merge: true));
      } catch (_) {
        // Sem rede ou sem permissão: tenta de novo no
        // próximo login.
      }
    });

    // Mensagem de push com o app ABERTO: o sistema não
    // mostra nada sozinho, então a gente mostra a
    // notificação local com o título e o texto dela.
    FirebaseMessaging.onMessage.listen((mensagem) {
      final aviso = mensagem.notification;
      if (aviso == null) return;
      Notificacoes.mostrar(
        aviso.title ?? 'Nova mensagem',
        aviso.body ?? '',
      );
    });
  } catch (_) {
    // Push é enfeite importante, mas enfeite: se algo
    // falhar, o login e o app seguem normalmente.
  }
}
